// Goldens of the shell on Операції and of the Огляд dashboard at 390×844
// (CLI-32 visual states).
// Regenerate on Linux: flutter test --update-goldens test/golden_test.dart
@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/analytics.dart';
import 'package:fynona/screens/dashboard_view.dart';
import 'package:fynona/screens/overview_screen.dart';
import 'package:fynona/settings/appearance.dart';
import 'package:fynona/shell/router.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('shell light', (tester) async {
    await pumpApp(tester, initialLocation: operationsPath);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/shell_light.png'),
    );
  });

  testWidgets('shell dark', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester, initialLocation: operationsPath);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/shell_dark.png'),
    );
  });

  // The dashboard widgets of Огляд (CLI-50), scrolled into view, with the
  // in-app high contrast and without glass (CLI-30 fallbacks).
  for (final (name, highContrast) in [
    ('light', false),
    ('high_contrast', true),
  ]) {
    testWidgets('dashboard $name', (tester) async {
      await pumpApp(
        tester,
        overrides: [todayProvider.overrideWithValue(DateTime(2026, 11, 28))],
      );
      if (highContrast) {
        ProviderScope.containerOf(tester.element(find.byType(OverviewScreen)))
            .read(appearanceProvider.notifier)
          ..setHighContrast(true)
          ..setNoGlass(true);
      }
      await tester.drag(find.byKey(overviewListKey), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.byKey(dashboardKey), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/dashboard_$name.png'),
      );
    });
  }

  testWidgets('shell high contrast', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(tester, initialLocation: operationsPath);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/shell_high_contrast.png'),
    );
  });
}
