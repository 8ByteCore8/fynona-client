@Tags(['e2e'])
library;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/e2e.dart';

/// End to end against a running sandbox server (M6 dashboard, CLI-50,
/// CLI-51, card client-e2e): each scope answers its default layout from the
/// widget catalog with `ETag` `"1"`; a `PUT` with `If-Match` stores a new
/// layout and version; a stale `ETag` is `412 precondition.failed` and a
/// widget outside the scope `422`.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// dart test test/e2e_dashboard_test.dart
/// ```
void main() {
  final e2e = E2e.fromEnvironment();

  test(
    'default layout per scope, PUT with If-Match, 412 on a stale ETag',
    () async {
      final transport = e2e.transport();
      await e2e.signUp(transport, e2e.email('dashboard'));
      final fop = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.fop,
            name: 'ФОП e2e',
          ),
        ),
      );
      final catalog = await transport.call(
        (api) => api.analytics.listDashboardWidgets(),
      );
      Set<String> defaultsOf(String scope) => {
        for (final w in catalog.items)
          if (w.defaults.any((s) => s.toJson() == scope)) w.type,
      };
      List<String> types(Dashboard d) => [for (final w in d.widgets) w.type];

      // Defaults: nothing stored yet, version "1" (CLI-51).
      for (final (scope, kind) in [('all', 'all'), (fop.id, 'fop')]) {
        final read = await transport.getVersionedDashboard(scope);
        expect(read.etag, '"1"', reason: kind);
        expect(read.value.default2, isTrue, reason: kind);
        expect(read.value.widgets, isNotEmpty, reason: kind);
        expect(types(read.value).toSet(), defaultsOf(kind), reason: kind);
        print('$kind default: ${types(read.value).join(', ')}');
      }
      expect(defaultsOf('fop'), contains('fop_turnover'));
      expect(defaultsOf('all'), isNot(contains('fop_turnover')));

      // PUT against "1": the order changes and the version moves on.
      final first = await transport.getVersionedDashboard(fop.id);
      final reordered = first.value.widgets.reversed.toList();
      final saved = await transport.updateVersionedDashboard(
        fop.id,
        DashboardUpdate(widgets: reordered),
        etag: first.etag,
      );
      expect(saved.etag, isNot(first.etag));
      expect(saved.value.default2, isFalse);
      expect(types(saved.value), [for (final w in reordered) w.type]);
      final reread = await transport.getVersionedDashboard(fop.id);
      expect(reread.etag, saved.etag);
      expect(types(reread.value), types(saved.value));
      print('fop saved ${saved.etag}: ${types(saved.value).join(', ')}');

      // The stale version is refused, and so is a missing one.
      Matcher problem(int status, String code) => throwsA(
        isA<ApiProblemException>()
            .having((e) => e.status, 'status', status)
            .having((e) => e.code, 'code', code),
      );
      await expectLater(
        transport.updateVersionedDashboard(
          fop.id,
          DashboardUpdate(widgets: first.value.widgets),
          etag: first.etag,
        ),
        problem(412, 'precondition.failed'),
      );
      await expectLater(
        transport.updateVersionedDashboard(
          fop.id,
          DashboardUpdate(widgets: first.value.widgets),
          etag: null,
        ),
        problem(428, 'precondition.required'),
      );

      // A widget that does not apply to the scope (CLI-51).
      final all = await transport.getVersionedDashboard('all');
      await expectLater(
        transport.updateVersionedDashboard(
          'all',
          DashboardUpdate(
            widgets: [
              ...all.value.widgets,
              const DashboardWidget(type: 'fop_turnover'),
            ],
          ),
          etag: all.etag,
        ),
        problem(422, 'dashboard.widget_not_applicable'),
      );
      // The other scope kept its default.
      final untouched = await transport.getVersionedDashboard('all');
      expect(untouched.etag, '"1"');
      expect(untouched.value.default2, isTrue);
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
