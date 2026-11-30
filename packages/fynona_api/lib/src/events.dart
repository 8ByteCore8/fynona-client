/// The route of the live event stream (API-40).
const eventsPath = '/v1/events';

/// The route that hands out one-time stream tickets (API-41).
const eventTicketsPath = '/v1/events/tickets';

/// The subprotocol the server selects (API-41).
const eventsProtocol = 'fynona.events.v1';

/// The subprotocol prefix that carries a ticket (API-41).
const eventTicketProtocolPrefix = 'fynona.ticket.';

/// The subprotocols that open the stream with [ticket]: the ticket travels
/// in `Sec-WebSocket-Protocol`, never in the URL.
List<String> eventProtocols(String ticket) => [
  eventsProtocol,
  '$eventTicketProtocolPrefix$ticket',
];

/// The WebSocket URL of the stream for the API at [baseUrl], after the event
/// [since]. An empty [baseUrl] is the same origin as [origin] (the web
/// app's page).
Uri eventStreamUri(String baseUrl, {String? since, Uri? origin}) {
  final base = baseUrl.isEmpty
      ? (origin ?? Uri.base).replace(path: '')
      : Uri.parse(baseUrl);
  final prefix = base.path.endsWith('/')
      ? base.path.substring(0, base.path.length - 1)
      : base.path;
  return Uri(
    scheme: base.scheme == 'https' ? 'wss' : 'ws',
    host: base.host,
    port: base.hasPort ? base.port : null,
    path: '$prefix$eventsPath',
    queryParameters: since == null ? null : {'since': since},
  );
}
