import 'package:flutter/widgets.dart';

import '../theme/fynona_theme.dart';
import '../tokens/tokens.g.dart';

/// One part of an [Allocation]: its name, its value as the app formats it,
/// and its integer [weight] in the whole (any unit, e.g. tenths of a
/// percent). A weight below zero draws no segment.
@immutable
class AllocationSlice {
  const AllocationSlice({
    required this.label,
    required this.value,
    required this.weight,
  });

  final String label;
  final String value;
  final int weight;
}

/// The structure of a whole (CLI-51): one bar split by the slices' weights
/// in the brand chart series colours, and a legend row per slice with its
/// colour, name, value and share. The bar is decoration; the legend carries
/// the text alternative for screen readers (CLI-42), each row read as
/// [semanticsOf] says. Rows wrap under large text instead of clipping.
class Allocation extends StatelessWidget {
  const Allocation({
    super.key,
    required this.slices,
    required this.semanticsOf,
    required this.shareText,
    this.sliceKey,
  });

  final List<AllocationSlice> slices;

  /// The screen-reader label of one row, given the slice and its share in
  /// whole percent.
  final String Function(AllocationSlice slice, int percent) semanticsOf;

  /// The visible share of a row, given in whole percent (e.g. `12 %`).
  final String Function(int percent) shareText;

  /// The key of a legend row, by index.
  final Key Function(int index)? sliceKey;

  /// The share of [weight] in [total] in whole percent, rounded half up.
  static int percentOf(int weight, int total) =>
      total <= 0 || weight <= 0 ? 0 : (weight * 200 + total) ~/ (total * 2);

  @override
  Widget build(BuildContext context) {
    final c = context.fynonaColors;
    final series = [
      c.chartSeries1,
      c.chartSeries2,
      c.chartSeries3,
      c.chartSeries4,
      c.chartSeries5,
      c.chartSeries6,
    ];
    Color colorOf(int i) => series[i % series.length];
    final total = slices.fold(
      0,
      (sum, s) => s.weight > 0 ? sum + s.weight : sum,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(FynonaTokens.radiusBar),
            child: SizedBox(
              height: FynonaTokens.sizeLimitBar,
              child: Row(
                children: [
                  for (var i = 0; i < slices.length; i++)
                    if (slices[i].weight > 0)
                      Expanded(
                        flex: slices[i].weight,
                        child: ColoredBox(color: colorOf(i)),
                      ),
                  if (total == 0)
                    Expanded(child: ColoredBox(color: c.chartOutflow)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: FynonaTokens.space8),
        for (var i = 0; i < slices.length; i++)
          Semantics(
            key: sliceKey?.call(i),
            label: semanticsOf(slices[i], percentOf(slices[i].weight, total)),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: FynonaTokens.space2,
              ),
              child: Wrap(
                spacing: FynonaTokens.space8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    width: FynonaTokens.sizeIconXs,
                    height: FynonaTokens.sizeIconXs,
                    decoration: BoxDecoration(
                      color: colorOf(i),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Text(
                    slices[i].label,
                    style: FynonaTypography.body.copyWith(
                      color: c.contentPrimary,
                    ),
                  ),
                  Text(
                    slices[i].value,
                    style: FynonaTypography.rowTitle.copyWith(
                      color: c.contentPrimary,
                    ),
                  ),
                  Text(
                    shareText(percentOf(slices[i].weight, total)),
                    style: FynonaTypography.caption.copyWith(
                      color: c.contentSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
