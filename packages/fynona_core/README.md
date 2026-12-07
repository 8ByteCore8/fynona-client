# fynona_core

Pure Dart network core of the Fynona clients (no Flutter import; runs under `dart test`;
depends only on `dio` and `web_socket_channel`). It holds no API path and no generated model: each API client
(`fynona_api` for the public API, the admin client for its own) passes its routes and
rules. `test/no_api_paths_test.dart` fails on any real API path prefix in the package.

## Transport

`HttpTransport` gives a dio client with `ResilientAdapter`:

| Rule | Value |
|---|---|
| Headers | `X-Request-ID` (UUIDv7), `User-Agent: Fynona/<version> (<platform>)`, `X-Fynona-API: <declaredContractVersion>` (API-12); `Idempotency-Key` (UUIDv7) on POST/PUT/PATCH/DELETE unless `idempotencyExempt(method, uri)` says otherwise, reused on every retry |
| Retry (API-60, API-61) | GET and requests with `Idempotency-Key`; network errors, 408, 429, 502, 503, 504; `Retry-After` (seconds) wins, else full jitter base 200 ms, cap 10 s; at most 3 retries |
| Retry budget (API-62) | retries ≤ 10 % of primary requests in a 60 s window, reserve of 3 |
| Circuit breaker (API-63) | per group (first two path segments): opens above 50 % failures over ≥ 10 outcomes in 30 s; one probe after 15 s |
| Timeouts (API-64) | connect 10 s, read 30 s |

`idempotencyExempt` has no default: every consumer names the routes whose bodies carry
passwords or whose answers carry tokens. A request without the key is never retried.

`HttpTransport.call` throws typed `ApiException`s: `ApiProblemException` (a hand-written
`ProblemDetails`: `type`, `title`, `status`, `detail`, `code`, `request_id`, `errors[]`,
`update_url`, other members in `extensions`; API-30), `UpgradeRequiredException` (426),
`ApiHttpException`, `ApiNetworkException`, `CircuitOpenException`,
`ContractVersionException`. `classifyProblem` lets a consumer type its own codes (the
public client's `402 entitlement.exceeded`). `problems` emits every problem answer,
`contractRejections` every `426 api_version_unsupported`; `isOffline` and
`offlineChanges` report whether any breaker is not closed.

## Contract version (API-12)

`checkContract(readMeta, client:)` and `HttpTransport.checkContract(readMeta)` read the
API's meta route through the consumer's `readMeta` and return a `ContractCompatibility`:

| Verdict | When |
|---|---|
| `compatible` | same major, client ≥ `min_contract_version`, server minor ≥ client minor |
| `clientOutdated` | another major, client < `min_contract_version` (full SemVer), meta route 404 or 410, `426 api_version_unsupported` |
| `serverBehind` | same major, server minor < client minor (rollback or deploy in progress) |

## Live events (API-40…API-42, CLI-6)

`EventStream` keeps a WebSocket open with what the API passes: `ticket` (a one-time
ticket, fetched before every connection), `uri(since)` and `protocols(ticket)` (the
ticket travels as a subprotocol, never in the URL). The default `connectWebSocket` uses
`web_socket_channel` (`dart:io` on mobile and desktop, the browser's WebSocket on the
web); tests pass their own `EventSocketConnector`.

| Rule | Value |
|---|---|
| Reconnect | after any drop, refused ticket or refused upgrade, with a fresh ticket; full jitter base 1 s, cap 30 s; each reconnect takes a retry from the shared `RetryBudget` (`HttpTransport.retryBudget`), an exhausted budget waits the cap |
| Resume | `since=<last event id>`; repeated or older ids are dropped (ids compared as integers) |
| `resync` | passed on as a `LiveEvent` and clears the cursor |
| `heartbeat` | not passed on; a socket silent for `idleTimeout` (75 s) counts as dropped |
| Pause | `pause()` closes the socket and stops reconnecting until `resume()` |

`events` emits `LiveEvent`s (type, id, profile id, kind, resource id, version: identity
only); `connected` and `connectedChanges` say whether a socket is open, so screens poll
while it is not. `test/events_test.dart` runs it against a local `dart:io` WebSocket
server: drop and resume, close codes, resync, expired ticket, idle timeout, pause.

## Session (SEC-2, SEC-4, SEC-5)

`AuthSession` runs over an `HttpTransport` with `AuthRoutes` (sign-in, second factor,
refresh, logout, optional passkey sign-in, further routes without `Authorization`, the
web refresh cookie name, and whether the sign-in body takes `token_delivery`). It parses
the token pair and the second-factor challenge itself (`AuthTokens`, `AuthChallenge`);
the public and admin specs give both the same shape. Rules: one refresh for parallel
`401`s, a refused refresh (any 4xx but 408, 426, 429) signs out, a refresh without a
connection keeps the session, a failing secret store ends signed out, logout with a
stale token renews it once first, and a `403` whose code is in
`revokingForbiddenCodes` signs out at once.

## Push channel (M7)

`PushRegistrar` is the interface of a push channel (permission, token and its
refreshes, foreground and tapped pushes), `NoopPushRegistrar` the channel of builds
without push, and `PushMessage.fromData` reads a push from its data map only (`kind`,
`notification_id`, opaque ids; anything else is not a push). They live here so the
app and `packages/fynona_push_fcm` share them without Firebase in this package.

## Money

`WireDecimal` keeps the wire string and its scale; `wireDecimalFromJson` and
`wireDecimalToJson` are the codec of the generated models (swagger_parser
`type_mappings`). No `double` or `num` outside the resilience ratios
(`test/money_test.dart`).

```sh
dart test
```
