@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fynona_core/fynona_core.dart';
import 'package:test/test.dart';

const _streamProtocol = 'test.events.v1';
const _ticketPrefix = 'test.ticket.';

/// A WebSocket server like an API's event route: it takes a one-time ticket
/// in the subprotocols, refuses unknown or used ones with 401 before the
/// upgrade and replays nothing by itself; the test sends what it wants.
final class FakeEventServer {
  late final HttpServer _server;
  final _issued = <String>{};
  final _sockets = <WebSocket>[];
  final _opened = StreamController<WebSocket>.broadcast();
  var _tickets = 0;

  /// Every upgrade request: its query and the offered subprotocols.
  final requests = <({Uri uri, List<String> protocols, int status})>[];

  /// When set, the next tickets are issued but already expired.
  bool expireTickets = false;

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen(_handle);
  }

  Uri get uri => Uri.parse('ws://127.0.0.1:${_server.port}/stream');

  Future<String> ticket() async {
    final ticket = 't${++_tickets}';
    if (!expireTickets) _issued.add(ticket);
    return ticket;
  }

  Future<void> _handle(HttpRequest request) async {
    final protocols = (request.headers['sec-websocket-protocol'] ?? const [])
        .expand((h) => h.split(','))
        .map((p) => p.trim())
        .toList();
    final ticket = protocols
        .where((p) => p.startsWith(_ticketPrefix))
        .map((p) => p.substring(_ticketPrefix.length))
        .firstOrNull;
    final valid = ticket != null && _issued.remove(ticket);
    requests.add((
      uri: request.uri,
      protocols: protocols,
      status: valid ? 101 : 401,
    ));
    if (!valid) {
      request.response.statusCode = HttpStatus.unauthorized;
      await request.response.close();
      return;
    }
    final socket = await WebSocketTransformer.upgrade(
      request,
      protocolSelector: (_) => _streamProtocol,
    );
    final closed = Completer<void>();
    // Reading the socket answers the client's close frame.
    socket.listen((_) {}, onDone: closed.complete);
    _closedBy[socket] = closed.future;
    _sockets.add(socket);
    _opened.add(socket);
  }

  final _closedBy = <WebSocket, Future<void>>{};

  /// Completes when the client closed [socket].
  Future<void> closedBy(WebSocket socket) => _closedBy[socket]!;

  /// The next socket that opens.
  Future<WebSocket> nextSocket() => _opened.stream.first;

  WebSocket get last => _sockets.last;

  void send(WebSocket socket, Map<String, Object?> envelope) =>
      socket.add(jsonEncode(envelope));

  Future<void> stop() async {
    for (final s in _sockets) {
      await s.close();
    }
    await _server.close(force: true);
    await _opened.close();
  }
}

Map<String, Object?> resource(String id, String type, String kind) => {
  'id': id,
  'type': type,
  'occurred_at': '2026-11-30T10:00:00Z',
  'profile_id': 'p1',
  'data': {'kind': kind, 'id': 'r$id', 'version': 3},
};

/// A timer of a fake clock: it fires only when the test calls [fire].
final class _HeldTimer implements Timer {
  _HeldTimer(this.duration, this._callback);

  final Duration duration;
  final void Function() _callback;
  bool _active = true;

  void fire() {
    if (!_active) return;
    _active = false;
    _callback();
  }

  @override
  void cancel() => _active = false;

  @override
  bool get isActive => _active;

  @override
  int get tick => _active ? 0 : 1;
}

void main() {
  late FakeEventServer server;
  late EventStream stream;

  EventStream open({
    Duration idle = const Duration(seconds: 30),
    RetryBudget? budget,
  }) => EventStream(
    ticket: server.ticket,
    uri: (since) => server.uri.replace(queryParameters: {'since': ?since}),
    protocols: (ticket) => [_streamProtocol, '$_ticketPrefix$ticket'],
    backoff: const RetryPolicy(
      baseDelay: Duration(milliseconds: 5),
      maxDelay: Duration(milliseconds: 40),
    ),
    budget: budget ?? RetryBudget(minRetries: 1000),
    idleTimeout: idle,
    random: Random(1),
  );

  group('EventStream', () {
    setUp(() async {
      server = FakeEventServer();
      await server.start();
    });

    tearDown(() async {
      await stream.close();
      await server.stop();
    });

    test('the ticket travels as a subprotocol, never in the URL', () async {
      stream = open();
      final opened = server.nextSocket();
      stream.resume();
      await opened;
      final request = server.requests.single;
      expect(request.protocols, [_streamProtocol, '${_ticketPrefix}t1']);
      expect(request.uri.query, isEmpty);
      expect(request.uri.toString(), isNot(contains('t1')));
    });

    test(
      'events arrive in order, heartbeats and repeats are dropped',
      () async {
        stream = open();
        final opened = server.nextSocket();
        final received = <LiveEvent>[];
        stream.events.listen(received.add);
        stream.resume();
        final socket = await opened;
        server.send(
          socket,
          resource('1', 'transaction.created', 'transaction'),
        );
        server.send(socket, {
          'type': 'heartbeat',
          'occurred_at': '2026-11-30T10:00:00Z',
        });
        server.send(socket, resource('2', 'sync_run.running', 'sync_run'));
        server.send(socket, resource('2', 'sync_run.running', 'sync_run'));
        server.send(
          socket,
          resource('1', 'transaction.created', 'transaction'),
        );
        server.send(
          socket,
          resource('3', 'connection.status_changed', 'connection'),
        );
        await Future.doWhile(() async {
          await Future<void>.delayed(const Duration(milliseconds: 5));
          return received.length < 3;
        });
        expect(received.map((e) => e.id), ['1', '2', '3']);
        expect(received.first.kind, 'transaction');
        expect(received.first.resourceId, 'r1');
        expect(received.first.version, 3);
        expect(received.first.profileId, 'p1');
        expect(stream.lastId, '3');
        expect(stream.connected, isTrue);
      },
    );

    test('a dropped socket reconnects with a new ticket and since', () async {
      stream = open();
      final changes = <bool>[];
      stream.connectedChanges.listen(changes.add);
      var opened = server.nextSocket();
      stream.resume();
      final first = await opened;
      server.send(first, resource('41', 'account.updated', 'account'));
      await stream.events.first;
      opened = server.nextSocket();
      await first.close(1001);
      final second = await opened;
      expect(server.requests.last.uri.queryParameters['since'], '41');
      expect(server.requests.last.protocols.last, '${_ticketPrefix}t2');
      server.send(second, resource('42', 'account.updated', 'account'));
      final next = await stream.events.first;
      expect(next.id, '42');
      expect(changes, [true, false, true]);
    });

    // dart:io cannot send 1013 (try again later); every close code is
    // handled alike, so 1011 stands for it.
    test('server close codes 1011 and 1008 also reconnect', () async {
      stream = open();
      var opened = server.nextSocket();
      stream.resume();
      final first = await opened;
      opened = server.nextSocket();
      await first.close(1011);
      final second = await opened;
      opened = server.nextSocket();
      await second.close(1008);
      await opened;
      expect(server.requests.where((r) => r.status == 101), hasLength(3));
    });

    test('resync is passed on and resets the cursor', () async {
      stream = open();
      var opened = server.nextSocket();
      final received = <LiveEvent>[];
      stream.events.listen(received.add);
      stream.resume();
      final socket = await opened;
      server.send(socket, resource('9', 'link.created', 'link'));
      server.send(socket, {
        'type': 'resync',
        'occurred_at': '2026-11-30T10:00:00Z',
      });
      server.send(socket, resource('2', 'link.updated', 'link'));
      await Future.doWhile(() async {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return received.length < 3;
      });
      expect(received.map((e) => e.type), [
        'link.created',
        'resync',
        'link.updated',
      ]);
      expect(received[1].isResync, isTrue);
      expect(stream.lastId, '2');
      opened = server.nextSocket();
      await socket.close(1001);
      await opened;
      expect(server.requests.last.uri.queryParameters['since'], '2');
    });

    test(
      'an expired ticket is refused; the next attempt gets a new one',
      () async {
        server.expireTickets = true;
        stream = open();
        final opened = server.nextSocket();
        stream.resume();
        await Future.doWhile(() async {
          await Future<void>.delayed(const Duration(milliseconds: 5));
          return server.requests.length < 2;
        });
        expect(stream.connected, isFalse);
        final connected = stream.connectedChanges.firstWhere((c) => c);
        server.expireTickets = false;
        await opened;
        await connected;
        expect(stream.connected, isTrue);
        final refused = server.requests.where((r) => r.status == 401).toList();
        expect(refused.length, greaterThanOrEqualTo(2));
        final tickets = server.requests.map((r) => r.protocols.last).toSet();
        expect(tickets.length, server.requests.length);
      },
    );

    test('a failing ticket call is retried with backoff', () async {
      var calls = 0;
      stream = EventStream(
        ticket: () async {
          if (++calls < 3) throw StateError('offline');
          return server.ticket();
        },
        uri: (_) => server.uri,
        protocols: (ticket) => [_streamProtocol, '$_ticketPrefix$ticket'],
        backoff: const RetryPolicy(
          baseDelay: Duration(milliseconds: 5),
          maxDelay: Duration(milliseconds: 40),
        ),
        budget: RetryBudget(minRetries: 1000),
      );
      final opened = server.nextSocket();
      stream.resume();
      await opened;
      expect(calls, 3);
    });

    test('an exhausted retry budget waits half the cap to the cap', () async {
      // A fake clock: the stream's waits are held until the test fires them,
      // so nothing depends on how fast the machine is.
      final timers = StreamController<_HeldTimer>.broadcast();
      final attempts = StreamController<int>.broadcast();
      addTearDown(timers.close);
      addTearDown(attempts.close);
      var attempted = 0;
      stream = EventStream(
        ticket: () async => 'held',
        uri: (_) => server.uri,
        protocols: (ticket) => [_streamProtocol, '$_ticketPrefix$ticket'],
        connect: (uri, protocols) async {
          attempts.add(++attempted);
          throw StateError('refused');
        },
        backoff: const RetryPolicy(
          baseDelay: Duration(milliseconds: 5),
          maxDelay: Duration(milliseconds: 40),
        ),
        budget: RetryBudget(minRetries: 0, ratio: 0),
        random: Random(1),
      );
      var nextAttempt = attempts.stream.first;
      var nextWait = timers.stream.first;
      runZoned(
        stream.resume,
        zoneSpecification: ZoneSpecification(
          createTimer: (self, parent, zone, duration, callback) {
            final timer = _HeldTimer(duration, zone.bindCallback(callback));
            timers.add(timer);
            return timer;
          },
        ),
      );
      expect(await nextAttempt, 1);
      for (var attempt = 1; attempt <= 5; attempt++) {
        final wait = await nextWait;
        // No retries left: every wait is 20…40 ms (half the cap to the cap,
        // jittered), not the 5 ms of a first retry, and no attempt comes
        // before it ends.
        expect(
          wait.duration,
          greaterThanOrEqualTo(const Duration(milliseconds: 20)),
        );
        expect(wait.duration, lessThan(const Duration(milliseconds: 40)));
        expect(attempted, attempt);
        nextAttempt = attempts.stream.first;
        nextWait = timers.stream.first;
        wait.fire();
        expect(await nextAttempt, attempt + 1);
      }
    });

    test('a silent socket is dropped after the idle timeout', () async {
      stream = open(idle: const Duration(milliseconds: 60));
      var opened = server.nextSocket();
      stream.resume();
      await opened;
      opened = server.nextSocket();
      await opened;
      expect(server.requests.where((r) => r.status == 101), hasLength(2));
    });

    test('pause closes the socket and stops; resume continues after the last '
        'id', () async {
      stream = open();
      var opened = server.nextSocket();
      stream.resume();
      final socket = await opened;
      server.send(socket, resource('7', 'profile.updated', 'profile'));
      await stream.events.first;
      final closed = server.closedBy(socket);
      stream.pause();
      await closed;
      expect(stream.connected, isFalse);
      expect(stream.running, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(server.requests, hasLength(1));
      opened = server.nextSocket();
      stream.resume();
      await opened;
      expect(server.requests, hasLength(2));
      expect(server.requests.last.uri.queryParameters['since'], '7');
    });
  });

  // Outside the group: a pure test without a server or a stream to close.
  test('envelopes are parsed defensively', () {
    expect(LiveEvent.tryParse('not json'), isNull);
    expect(LiveEvent.tryParse('[]'), isNull);
    expect(LiveEvent.tryParse('{"id":"1"}'), isNull);
    final event = LiveEvent.tryParse(
      '{"id":"x1","type":"account.updated","data":{"kind":"account","id":"a",'
      '"version":null}}',
    )!;
    expect(event.id, isNull);
    expect(event.version, isNull);
    expect(event.resourceId, 'a');
  });
}
