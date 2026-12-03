// The chart components of CLI-51: themed in light, dark and high contrast
// (goldens), and read value by value by a screen reader (CLI-42).
// Regenerate on Linux: flutter test --update-goldens test/charts_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

// Test data: the package itself holds no user-facing strings.
const buckets = [
  FlowBucket(
    label: 'Jan',
    inflow: 1200000,
    outflow: 800000,
    net: 400000,
    semanticsLabel: 'January: in 12 000 UAH, out 8 000 UAH',
  ),
  FlowBucket(
    label: 'Feb',
    inflow: 300000,
    outflow: 900000,
    net: -600000,
    semanticsLabel: 'February: in 3 000 UAH, out 9 000 UAH',
  ),
  FlowBucket(
    label: 'Mar',
    inflow: 0,
    outflow: 0,
    net: 0,
    semanticsLabel: 'March: nothing',
  ),
];

const points = [
  TrendPoint(label: 'Jan', weight: 100, semanticsLabel: 'January: 1.00 UAH'),
  TrendPoint(label: 'Feb', weight: 250, semanticsLabel: 'February: 2.50 UAH'),
  TrendPoint(label: 'Mar', weight: 180, semanticsLabel: 'March: 1.80 UAH'),
];

const rows = [
  CategoryBar(
    label: 'Food',
    value: '900.00 UAH',
    weight: 90000,
    semanticsLabel: 'Food, 900.00 UAH',
    expandable: true,
    expanded: true,
  ),
  CategoryBar(
    label: 'Cafe',
    value: '300.00 UAH',
    weight: 30000,
    semanticsLabel: 'Cafe, 300.00 UAH',
    depth: 1,
  ),
  CategoryBar(
    label: 'Taxi',
    value: '100.00 UAH',
    weight: 10000,
    semanticsLabel: 'Taxi, 100.00 UAH',
  ),
];

Widget charts({ValueChanged<int>? onToggle}) => Padding(
  padding: const EdgeInsetsDirectional.all(16),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FlowBars(buckets: buckets, bucketKey: (i) => ValueKey('bucket-$i')),
      const SizedBox(height: 16),
      TrendLine(points: points, pointKey: (i) => ValueKey('point-$i')),
      const SizedBox(height: 16),
      const LimitProgress(
        key: ValueKey('limit-ok'),
        title: 'Group 3',
        value: '41 %',
        basisPoints: 4100,
        state: LimitState.ok,
        semanticsLabel: 'Revenue 41 % of the limit',
      ),
      const SizedBox(height: 8),
      const LimitProgress(
        title: 'Group 2',
        value: '85 %',
        basisPoints: 8500,
        state: LimitState.warning,
        semanticsLabel: 'Revenue 85 % of the limit',
        detail: 'Close to the limit',
      ),
      const SizedBox(height: 8),
      const LimitProgress(
        title: 'Group 1',
        value: '120 %',
        basisPoints: 12000,
        state: LimitState.exceeded,
        semanticsLabel: 'Revenue 120 % of the limit',
        detail: 'Over the limit',
      ),
      const SizedBox(height: 16),
      CategoryBars(
        rows: rows,
        onToggle: onToggle,
        rowKey: (i) => ValueKey('row-$i'),
      ),
    ],
  ),
);

Future<void> pumpCharts(
  WidgetTester tester, {
  ThemeData? theme,
  GlassMode mode = GlassMode.blur,
  ValueChanged<int>? onToggle,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 760);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme ?? FynonaTheme.light(),
      home: GlassScope(
        mode: mode,
        child: Scaffold(
          body: SingleChildScrollView(child: charts(onToggle: onToggle)),
        ),
      ),
    ),
  );
}

void main() {
  group('goldens', () {
    for (final (name, theme, mode) in [
      ('light', FynonaTheme.light(), GlassMode.blur),
      ('dark', FynonaTheme.dark(), GlassMode.blur),
      ('no_blur', FynonaTheme.light(), GlassMode.opaque),
      (
        'high_contrast',
        FynonaTheme.highContrastLight(),
        GlassMode.highContrast,
      ),
    ]) {
      testWidgets('charts $name', (tester) async {
        await pumpCharts(tester, theme: theme, mode: mode);
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/charts_$name.png'),
        );
      });
    }
  });

  testWidgets('every bucket, point, limit and row reads its value', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpCharts(tester);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('bucket-0'))),
      matchesSemantics(label: 'January: in 12 000 UAH, out 8 000 UAH'),
    );
    expect(
      tester.getSemantics(find.byKey(const ValueKey('bucket-2'))),
      matchesSemantics(label: 'March: nothing'),
    );
    expect(
      tester.getSemantics(find.byKey(const ValueKey('point-1'))),
      matchesSemantics(label: 'February: 2.50 UAH'),
    );
    expect(find.bySemanticsLabel('Revenue 85 % of the limit'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('row-1'))),
      matchesSemantics(label: 'Cafe, 300.00 UAH'),
    );
    // The axis labels are decoration: the bucket nodes already say them.
    expect(find.bySemanticsLabel('Jan'), findsNothing);
    handle.dispose();
  });

  testWidgets('a parent row is a button with its state and toggles', (
    tester,
  ) async {
    final toggled = <int>[];
    final handle = tester.ensureSemantics();
    await pumpCharts(tester, onToggle: toggled.add);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('row-0'))),
      matchesSemantics(
        label: 'Food, 900.00 UAH',
        isButton: true,
        hasExpandedState: true,
        isExpanded: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.byKey(const ValueKey('row-0')));
    await tester.tap(find.byKey(const ValueKey('row-2')));
    expect(toggled, [0]);
    handle.dispose();
  });

  testWidgets('large text wraps without overflow', (tester) async {
    await pumpCharts(tester, textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
