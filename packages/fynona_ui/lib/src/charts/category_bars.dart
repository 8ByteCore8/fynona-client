import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../theme/fynona_theme.dart';
import '../tokens/tokens.g.dart';

/// One row of [CategoryBars]: a category's name, its value as the app
/// formats it, its integer [weight] (non-negative, sizes the bar), its
/// [depth] in the tree and whether it has children to open.
@immutable
class CategoryBar {
  const CategoryBar({
    required this.label,
    required this.value,
    required this.weight,
    required this.semanticsLabel,
    this.depth = 0,
    this.expandable = false,
    this.expanded = false,
  });

  final String label;
  final String value;
  final int weight;
  final String semanticsLabel;
  final int depth;
  final bool expandable;
  final bool expanded;
}

/// Totals per category (CLI-51): a row per category with its name, value
/// and a bar sized against the largest row, indented by depth; a row with
/// children opens and closes them on tap ([onToggle]). Each row is one
/// screen-reader node read as its [CategoryBar.semanticsLabel], a button
/// with its expanded state when it has children. Rows wrap under large text.
class CategoryBars extends StatelessWidget {
  const CategoryBars({
    super.key,
    required this.rows,
    this.onToggle,
    this.rowKey,
  });

  final List<CategoryBar> rows;
  final ValueChanged<int>? onToggle;

  /// The key of a row, by index.
  final Key Function(int index)? rowKey;

  @override
  Widget build(BuildContext context) {
    final c = context.fynonaColors;
    final hc = GlassScope.of(context) == GlassMode.highContrast;
    final most = rows.fold(0, (m, r) => r.weight > m ? r.weight : m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++)
          _Row(
            key: rowKey?.call(i),
            row: rows[i],
            share: most == 0 ? 0 : rows[i].weight / most,
            color: hc ? c.contentPrimary : _seriesOf(c, i),
            track: c.surfaceContainerHigh,
            onTap: rows[i].expandable && onToggle != null
                ? () => onToggle!(i)
                : null,
          ),
      ],
    );
  }

  static Color _seriesOf(FynonaColors c, int i) => [
    c.chartSeries1,
    c.chartSeries2,
    c.chartSeries3,
    c.chartSeries4,
    c.chartSeries5,
    c.chartSeries6,
  ][i % 6];
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.row,
    required this.share,
    required this.color,
    required this.track,
    required this.onTap,
  });

  final CategoryBar row;
  final double share;
  final Color color;
  final Color track;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.fynonaColors;
    return Semantics(
      label: row.semanticsLabel,
      button: row.expandable,
      expanded: row.expandable ? row.expanded : null,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(FynonaTokens.radiusSmall),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: FynonaTokens.space16 * row.depth,
            top: FynonaTokens.space6,
            bottom: FynonaTokens.space6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: FynonaTokens.space8,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          row.label,
                          style: FynonaTypography.body.copyWith(
                            color: c.contentPrimary,
                          ),
                        ),
                        Text(
                          row.value,
                          style: FynonaTypography.rowTitle.copyWith(
                            color: c.contentPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (row.expandable)
                    Icon(
                      row.expanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: FynonaTokens.sizeIconMd,
                      color: c.contentSecondary,
                    ),
                ],
              ),
              const SizedBox(height: FynonaTokens.space4),
              ClipRRect(
                borderRadius: BorderRadius.circular(
                  FynonaTokens.radiusProgress,
                ),
                child: SizedBox(
                  height: FynonaTokens.sizeProgressTrack,
                  child: Stack(
                    children: [
                      Positioned.fill(child: ColoredBox(color: track)),
                      FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: share,
                        heightFactor: 1,
                        child: ColoredBox(color: color),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
