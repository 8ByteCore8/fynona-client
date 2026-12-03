import 'package:flutter/widgets.dart';

import '../glass/glass.dart';
import '../theme/fynona_theme.dart';
import '../tokens/tokens.g.dart';

/// Where a [LimitProgress] stands against its limit, as the server judged
/// it: below the warning threshold, from it (80 % for the FOP turnover,
/// DOM-5) or from the limit itself.
enum LimitState { ok, warning, exceeded }

/// Progress towards a limit, e.g. a FOP's revenue against its group limit
/// (CLI-51): a title, the value text, a bar filled to [basisPoints] of the
/// limit (10 000 = 100 %; capped at the end) with a tick at
/// [warningBasisPoints], coloured by [state], and an optional [detail] line.
/// It is read as one node with [semanticsLabel].
class LimitProgress extends StatelessWidget {
  const LimitProgress({
    super.key,
    required this.title,
    required this.value,
    required this.basisPoints,
    required this.state,
    required this.semanticsLabel,
    this.warningBasisPoints = 8000,
    this.detail,
  });

  final String title;
  final String value;
  final int basisPoints;
  final int warningBasisPoints;
  final LimitState state;
  final String semanticsLabel;
  final String? detail;

  static const _full = 10000;

  @override
  Widget build(BuildContext context) {
    final c = context.fynonaColors;
    final hc = GlassScope.of(context) == GlassMode.highContrast;
    final fill = switch (state) {
      LimitState.ok => c.chartSeries1,
      LimitState.warning => c.statusWarning,
      LimitState.exceeded => c.statusDanger,
    };
    final filled = basisPoints.clamp(0, _full);
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: FynonaTokens.space8,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: FynonaTypography.body.copyWith(color: c.contentPrimary),
              ),
              Text(
                value,
                style: FynonaTypography.rowTitle.copyWith(
                  color: state == LimitState.ok ? c.contentPrimary : fill,
                ),
              ),
            ],
          ),
          const SizedBox(height: FynonaTokens.space6),
          Container(
            height: FynonaTokens.sizeLimitBar,
            decoration: BoxDecoration(
              color: c.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(FynonaTokens.radiusBar),
              border: Border.all(
                color: hc ? c.contentPrimary : c.borderOutline,
                width: hc
                    ? FynonaTokens.borderWidthHighContrast
                    : FynonaTokens.borderWidthHairline,
              ),
            ),
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                children: [
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: box.maxWidth * filled / _full,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(
                          FynonaTokens.radiusBar,
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: box.maxWidth * warningBasisPoints / _full,
                    top: 0,
                    bottom: 0,
                    width: FynonaTokens.borderWidthFocus,
                    child: ColoredBox(color: c.contentSecondary),
                  ),
                ],
              ),
            ),
          ),
          if (detail case final text?) ...[
            const SizedBox(height: FynonaTokens.space4),
            Text(
              text,
              style: FynonaTypography.caption.copyWith(
                color: state == LimitState.ok ? c.contentSecondary : fill,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
