import 'package:flutter_test/flutter_test.dart';
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

// Test data: the package itself holds no user-facing strings.
const slices = [
  AllocationSlice(label: 'A', value: '750.00 UAH', weight: 750),
  AllocationSlice(label: 'B', value: '250.00 UAH', weight: 250),
  AllocationSlice(label: 'C', value: '-5.00 UAH', weight: -5),
];

Future<void> pumpAllocation(WidgetTester tester, {double textScale = 1}) async {
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: FynonaTheme.light(),
      home: Scaffold(
        body: SizedBox(
          width: 320,
          child: Allocation(
            slices: slices,
            sliceKey: (i) => ValueKey('slice-$i'),
            semanticsOf: (s, percent) => '${s.label}, ${s.value}, $percent %',
            shareText: (percent) => '$percent %',
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('percentOf rounds half up and ignores non-positive weights', () {
    expect(Allocation.percentOf(1, 3), 33);
    expect(Allocation.percentOf(1, 2), 50);
    expect(Allocation.percentOf(1, 200), 1);
    expect(Allocation.percentOf(-5, 100), 0);
    expect(Allocation.percentOf(5, 0), 0);
  });

  testWidgets('each legend row has a text alternative with its share', (
    tester,
  ) async {
    await pumpAllocation(tester);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('slice-0'))),
      matchesSemantics(label: 'A, 750.00 UAH, 75 %'),
    );
    expect(
      tester.getSemantics(find.byKey(const ValueKey('slice-2'))),
      matchesSemantics(label: 'C, -5.00 UAH, 0 %'),
    );
  });

  testWidgets('large text wraps without overflow', (tester) async {
    await pumpAllocation(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('750.00 UAH'), findsOneWidget);
  });
}
