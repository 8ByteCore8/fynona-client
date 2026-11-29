import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'retry.dart';

/// Type of the control message that asks the client to reload every visible
/// resource (API-42).
const resyncEventType = 'resync';

/// Type of the keep-alive control message.
const heartbeatEventType = 'heartbeat';

/// One resource event of a live stream, or a [resyncEventType]: only the
/// identity of what changed travels; the resource is re-read by REST
/// (SEC-32, CLI-1).
final class LiveEvent {
  const LiveEvent({
    required this.type,
    this.id,
    this.profileId,
    this.kind,
    this.resourceId,
    this.version,
  });

  /// The envelope of [text], or null when it is no envelope.
  static LiveEvent? tryParse(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?>) return null;
    final type = json['type'];
    if (type is! String || type.isEmpty) return null;
    final id = json['id'];
    final profileId = json['profile_id'];
    final data = json['data'];
    final kind = data is Map<String, Object?> ? data['kind'] : null;
    final resourceId = data is Map<String, Object?> ? data['id'] : null;
    final version = data is Map<String, Object?> ? data['version'] : null;
    return LiveEvent(
      type: type,
      id: id is String && _cursor.hasMatch(id) ? id : null,
      profileId: profileId is String ? profileId : null,
      kind: kind is String ? kind : null,
      resourceId: resourceId is String ? resourceId : null,
      version: version is int ? version : null,
    );
  }

  static final _cursor = RegExp(r'^[0-9]{1,19}$');

  /// E.g. `transaction.created`, `sync_run.succeeded` or [resyncEventType].
  final String type;

  /// The cursor of a resource event; null on control messages.
  final String? id;
  final String? profileId;

  /// The resource kind, e.g. `transaction` or `connection`.
  final String? kind;

  /// The resource id.
  final String? resourceId;

  /// The resource version after the change, where it has one.
  final int? version;

  bool get isResync => type == resyncEventType;

  @override
  String toString() => 'LiveEvent($type ${kind ?? ''} ${resourceId ?? ''})';
}

/// An open WebSocket: its text messages until it closes.
abstract interface class EventSocket {
  /// Text messages; done when the socket closes.
  Stream<String> get messages;

  /// Closes the socket.
  void close();
}

/// Opens a WebSocket at [uri] offering [protocols]; completes once it is
/// open and throws when the server refuses it.
typedef EventSocketConnector = Future<EventSocket> Function(
  Uri uri,
  List<String> protocols,
);

/// [EventSocketConnector] over `web_socket_channel`: `dart:io` on mobile and
/// desktop, the browser's WebSocket on the web.
Future<EventSocket> connectWebSocket(Uri uri, List<String> protocols) async {
  final channel = WebSocketChannel.connect(uri, protocols: protocols);
  await channel.ready;
  return _ChannelSocket(channel);
}

final class _ChannelSocket implements EventSocket {
  _ChannelSocket(this._channel);

  final WebSocketChannel _channel;

  @override
  Stream<String> get messages =>
      _channel.stream.where((m) => m is String).cast<String>();

  @override
  void close() => unawaited(_channel.sink.close());
}

/// A live event stream of one API (API-40…API-42, CLI-6), with nothing of a
/// particular API in it: the API passes how to get a one-time [ticket], the
/// [uri] of the stream after a cursor and the [protocols] that carry the
/// ticket, so no token ever travels in a URL.
///
/// It reconnects after any drop or refusal with full-jitter exponential
/// [backoff], each reconnect taking a retry from [budget] (API-61, API-62;
/// once the budget is exhausted it waits between half the longest delay and
/// the longest delay, jittered), resumes after the last event id, drops
/// repeated ids, closes a socket that stays silent for [idleTimeout] and
/// stops while [pause]d (the app in background).
final class EventStream {
  EventStream({
    required this._ticket,
    required this._uri,
    required this._protocols,
    this._connect = connectWebSocket,
    this.backoff = const RetryPolicy(
      baseDelay: Duration(seconds: 1),
      maxDelay: Duration(seconds: 30),
    ),
    RetryBudget? budget,
    this.idleTimeout = const Duration(seconds: 75),
    Random? random,
  }) : _budget = budget ?? RetryBudget(),
       _random = random ?? Random();

  /// Gets a one-time ticket.
  final Future<String> Function() _ticket;

  /// The stream URL after the event `since`.
  final Uri Function(String? since) _uri;

  /// The subprotocols that carry a ticket.
  final List<String> Function(String ticket) _protocols;
  final EventSocketConnector _connect;
  final RetryBudget _budget;
  final Random _random;

  /// Delays between reconnects; [RetryPolicy.maxRetries] is not used: the
  /// stream keeps trying while it runs.
  final RetryPolicy backoff;

  /// A socket without any message (heartbeats come every 30 s) for this long
  /// is treated as dropped.
  final Duration idleTimeout;

  final _events = StreamController<LiveEvent>.broadcast();
  final _connectedChanges = StreamController<bool>.broadcast();

  /// Bumped by every [pause], [resume] and [close]; a loop of an older
  /// generation stops.
  int _generation = 0;
  bool _running = false;
  bool _closed = false;
  bool _connected = false;
  int _failures = 0;
  String? _lastId;
  EventSocket? _socket;
  Timer? _wait;
  Completer<void>? _waiting;

  /// Resource events in order without repeats, and [resyncEventType].
  Stream<LiveEvent> get events => _events.stream;

  /// Whether a socket is open: while it is not, the app polls instead.
  bool get connected => _connected;

  /// Emits [connected] whenever it changes.
  Stream<bool> get connectedChanges => _connectedChanges.stream;

  /// The id of the last event, the `since` of the next connection.
  String? get lastId => _lastId;

  /// Whether the stream runs (not paused or closed).
  bool get running => _running;

  /// Starts or resumes the stream; a no-op while it runs.
  void resume() {
    if (_closed || _running) return;
    _running = true;
    _failures = 0;
    unawaited(_run(++_generation));
  }

  /// Closes the socket and stops reconnecting until [resume].
  void pause() {
    if (!_running) return;
    _running = false;
    _generation++;
    _stop();
  }

  /// Stops for good.
  Future<void> close() async {
    if (_closed) return;
    pause();
    _closed = true;
    await _events.close();
    await _connectedChanges.close();
  }

  void _stop() {
    _wait?.cancel();
    final waiting = _waiting;
    if (waiting != null && !waiting.isCompleted) waiting.complete();
    _socket?.close();
    _socket = null;
    _setConnected(false);
  }

  Future<void> _run(int generation) async {
    bool current() => generation == _generation;
    while (current()) {
      try {
        final ticket = await _ticket();
        if (!current()) return;
        final socket = await _connect(_uri(_lastId), _protocols(ticket));
        if (!current()) {
          socket.close();
          return;
        }
        _socket = socket;
        _setConnected(true);
        _failures = 0;
        await for (final text in socket.messages.timeout(
          idleTimeout,
          onTimeout: (sink) => sink.close(),
        )) {
          if (!current()) break;
          _handle(text);
        }
        socket.close();
      } on Object {
        // A refused ticket, a refused upgrade or a dropped socket: the loop
        // waits and tries again with a fresh ticket.
      }
      if (!current()) return;
      _socket = null;
      _setConnected(false);
      await _sleep(_delay());
    }
  }

  void _handle(String text) {
    final event = LiveEvent.tryParse(text);
    if (event == null || event.type == heartbeatEventType) return;
    if (event.isResync) {
      // Everything is reloaded; the cursors that follow start afresh.
      _lastId = null;
      _events.add(event);
      return;
    }
    final id = event.id;
    if (id == null) return;
    final last = _lastId;
    if (last != null && BigInt.parse(id) <= BigInt.parse(last)) return;
    _lastId = id;
    _events.add(event);
  }

  Duration _delay() {
    if (!_budget.tryRetry()) {
      // Out of retries: wait between half the cap and the cap, so clients
      // that ran out together do not come back in lockstep (API-61).
      final half = backoff.maxDelay.inMicroseconds ~/ 2;
      return Duration(
        microseconds: half + (_random.nextDouble() * half).floor(),
      );
    }
    final retry = _failures;
    // Past this the exponential delay is long capped; the counter stops
    // before 2^retry overflows.
    if (_failures < 30) _failures++;
    return backoff.delay(retry, _random);
  }

  Future<void> _sleep(Duration delay) {
    final waiting = _waiting = Completer<void>();
    _wait = Timer(delay, () {
      if (!waiting.isCompleted) waiting.complete();
    });
    return waiting.future;
  }

  void _setConnected(bool value) {
    if (_connected == value) return;
    _connected = value;
    if (!_connectedChanges.isClosed) _connectedChanges.add(value);
  }
}
