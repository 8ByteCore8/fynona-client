import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart' show Navigator;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/api/live.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

/// Lets the event stream see what a fake socket did: its loop runs outside
/// the test's fake clock, so its messages and drops arrive on a real turn.
Future<void> flushSocket(WidgetTester tester) =>
    tester.runAsync(() => Future<void>.delayed(Duration.zero));

/// The app's live event stream.
EventStream liveStream(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first))
        .read(liveEventsProvider)!;

/// A socket the test writes server messages into.
final class FakeEventSocket implements EventSocket {
  final _messages = StreamController<String>();
  bool closed = false;

  @override
  Stream<String> get messages => _messages.stream;

  void add(String text) {
    if (!closed) _messages.add(text);
  }

  /// The server closes the socket.
  void drop() => close();

  @override
  void close() {
    if (closed) return;
    closed = true;
    unawaited(_messages.close());
  }
}

/// The live event route of a fake server: [stream] makes the app's event
/// stream over fake sockets, [send] pushes an event into the open one.
/// While [available] is false every connection is refused (the socket is
/// down and the app polls).
final class FakeLiveEvents {
  FakeLiveEvents({this.available = true});

  bool available;
  final sockets = <FakeEventSocket>[];

  /// The URL and subprotocols of every connection attempt.
  final attempts = <({Uri uri, List<String> protocols})>[];
  var _tickets = 0;
  var _ids = 0;

  EventStream stream() => EventStream(
    ticket: () async => 'ticket-${++_tickets}',
    uri: (since) => eventStreamUri('https://api.test', since: since),
    protocols: eventProtocols,
    connect: (uri, protocols) async {
      attempts.add((uri: uri, protocols: protocols));
      if (!available) throw StateError('event socket down');
      final socket = FakeEventSocket();
      sockets.add(socket);
      return socket;
    },
    random: Random(0),
  );

  /// The open socket, if any.
  FakeEventSocket? get open =>
      sockets.where((socket) => !socket.closed).lastOrNull;

  /// Sends a resource event of [kind] and resource [id] with [type]
  /// (`<kind>.updated` by default).
  void send(String kind, String id, {String? type, String? profileId}) =>
      open!.add(
        jsonEncode({
          'id': '${++_ids}',
          'type': type ?? '$kind.updated',
          'occurred_at': '2026-11-30T10:00:00Z',
          'profile_id': ?profileId,
          'data': {'kind': kind, 'id': id, 'version': 1},
        }),
      );

  void resync() => open!.add(
    jsonEncode({'type': 'resync', 'occurred_at': '2026-11-30T10:00:00Z'}),
  );
}
