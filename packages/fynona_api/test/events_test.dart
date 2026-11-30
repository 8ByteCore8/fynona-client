import 'dart:async';

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

final class _Socket implements EventSocket {
  final controller = StreamController<String>();
  var closed = false;

  @override
  Stream<String> get messages => controller.stream;

  @override
  void close() {
    closed = true;
    unawaited(controller.close());
  }
}

void main() {
  group('event stream URL', () {
    test('http becomes ws and https wss; the base path is kept', () {
      expect(
        eventStreamUri('https://api.test').toString(),
        'wss://api.test/v1/events',
      );
      expect(
        eventStreamUri('http://127.0.0.1:8080/', since: '42').toString(),
        'ws://127.0.0.1:8080/v1/events?since=42',
      );
      expect(
        eventStreamUri('https://x.test/api').toString(),
        'wss://x.test/api/v1/events',
      );
    });

    test('an empty base is the origin of the web app', () {
      expect(
        eventStreamUri(
          '',
          origin: Uri.parse('https://app.test/overview'),
        ).toString(),
        'wss://app.test/v1/events',
      );
    });

    test('the ticket is a subprotocol next to the stream protocol', () {
      expect(eventProtocols('abc'), ['fynona.events.v1', 'fynona.ticket.abc']);
    });
  });

  test('a stream takes a ticket through the transport, without an '
      'Idempotency-Key, and offers it as a subprotocol', () async {
    final adapter = FakeAdapter([
      status(
        201,
        json: {'ticket': 'tk-1', 'expires_at': '2026-11-30T10:00:30Z'},
      ),
    ]);
    final t = fakeTransport(adapter);
    final socket = _Socket();
    final opened = Completer<(Uri, List<String>)>();
    final stream = t.transport.eventStream(
      connect: (uri, protocols) async {
        opened.complete((uri, protocols));
        return socket;
      },
    );
    final events = <LiveEvent>[];
    stream.events.listen(events.add);
    stream.resume();
    final (uri, protocols) = await opened.future;
    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/v1/events/tickets');
    expect(
      adapter.requests.single.headers.containsKey('Idempotency-Key'),
      isFalse,
    );
    expect(uri.toString(), 'wss://api.test/v1/events');
    expect(uri.toString(), isNot(contains('tk-1')));
    expect(protocols, ['fynona.events.v1', 'fynona.ticket.tk-1']);

    socket.controller.add(
      '{"id":"5","type":"transaction.created","occurred_at":"2026-11-30T10:00:00Z",'
      '"data":{"kind":"transaction","id":"t1","version":1}}',
    );
    await Future<void>.delayed(Duration.zero);
    expect(events.single.type, 'transaction.created');
    expect(stream.connected, isTrue);
    await socket.controller.close();
    await Future<void>.delayed(Duration.zero);
    expect(stream.connected, isFalse);
    await stream.close();
    expect(socket.closed, isTrue);
  });
}
