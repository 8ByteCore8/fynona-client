import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../glass/glass.dart';
import '../theme/fynona_theme.dart';
import '../tokens/tokens.g.dart';

/// One point of a [TrendLine]: its short axis [label], its integer [weight]
/// (signed, any unit shared by the points) and the text a screen reader
/// says for it. The weight only places the point.
@immutable
class TrendPoint {
  const TrendPoint({
    required this.label,
    required this.weight,
    required this.semanticsLabel,
  });

  final String label;
  final int weight;
  final String semanticsLabel;
}

/// A value over time, e.g. the capital trend (CLI-51): a line through the
/// points over a filled area, the lowest point at the bottom and the highest
/// at the top. Each point is one screen-reader node read as its
/// [TrendPoint.semanticsLabel], oldest first; the drawing is decoration.
class TrendLine extends StatelessWidget {
  const TrendLine({
    super.key,
    required this.points,
    this.height = _defaultHeight,
    this.pointKey,
  });

  static const _defaultHeight = 140.0;

  final List<TrendPoint> points;
  final double height;

  /// The key of a point's semantics node, by index.
  final Key Function(int index)? pointKey;

  @override
  Widget build(BuildContext context) {
    final c = context.fynonaColors;
    final hc = GlassScope.of(context) == GlassMode.highContrast;
    final labelEvery = math.max(1, (points.length / 6).ceil());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                child: CustomPaint(
                  painter: _TrendPainter(
                    points: points,
                    line: hc ? c.contentPrimary : c.chartSeries1,
                    area: c.chartArea,
                    width: hc
                        ? FynonaTokens.borderWidthFocus +
                              FynonaTokens.borderWidthHairline
                        : FynonaTokens.borderWidthFocus,
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < points.length; i++)
                    Expanded(
                      child: Semantics(
                        key: pointKey?.call(i),
                        label: points[i].semanticsLabel,
                        excludeSemantics: true,
                        child: const SizedBox.expand(),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: FynonaTokens.space4),
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < points.length; i++)
                Expanded(
                  child: Text(
                    i % labelEvery == 0 ? points[i].label : '',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    textAlign: TextAlign.center,
                    style: FynonaTypography.captionSmall.copyWith(
                      color: c.contentSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.line,
    required this.area,
    required this.width,
  });

  final List<TrendPoint> points;
  final Color line;
  final Color area;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final low = points.map((p) => p.weight).reduce(math.min);
    final high = points.map((p) => p.weight).reduce(math.max);
    final range = high - low;
    final pad = width * 2;
    final slot = size.width / points.length;
    final offsets = [
      for (var i = 0; i < points.length; i++)
        Offset(
          slot * i + slot / 2,
          range == 0
              ? size.height / 2
              : pad +
                    (high - points[i].weight) * (size.height - pad * 2) / range,
        ),
    ];
    if (offsets.length > 1) {
      final fill = Path()..moveTo(offsets.first.dx, size.height);
      for (final o in offsets) {
        fill.lineTo(o.dx, o.dy);
      }
      fill
        ..lineTo(offsets.last.dx, size.height)
        ..close();
      canvas.drawPath(fill, Paint()..color = area);
      canvas.drawPath(
        Path()..addPolygon(offsets, false),
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeJoin = StrokeJoin.round,
      );
    }
    for (final o in offsets) {
      canvas.drawCircle(o, width + 1, Paint()..color = line);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.points != points ||
      old.line != line ||
      old.area != area ||
      old.width != width;
}
