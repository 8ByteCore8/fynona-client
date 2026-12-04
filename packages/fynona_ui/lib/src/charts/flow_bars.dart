import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../glass/glass.dart';
import '../theme/fynona_theme.dart';
import '../tokens/tokens.g.dart';

/// One period of a [FlowBars] chart: its short axis [label], the integer
/// weights of money in, money out (both non-negative) and the net (signed),
/// all in one unit (e.g. the minor units of the display currency), and the
/// text a screen reader says for it. The weights only size the drawing; the
/// figures shown are in [semanticsLabel] and the app's own texts.
@immutable
class FlowBucket {
  const FlowBucket({
    required this.label,
    required this.inflow,
    required this.outflow,
    required this.net,
    required this.semanticsLabel,
  });

  final String label;
  final int inflow;
  final int outflow;
  final int net;
  final String semanticsLabel;
}

/// Cash flow per period (CLI-51): a bar up for money in and a bar down for
/// money out per bucket around a zero line, with the net as a line through
/// the buckets. Each bucket is one screen-reader node read as its
/// [FlowBucket.semanticsLabel], oldest first; the drawing itself is
/// decoration. Colours are the theme's chart roles; high contrast outlines
/// the bars.
class FlowBars extends StatelessWidget {
  const FlowBars({
    super.key,
    required this.buckets,
    this.height = _defaultHeight,
    this.bucketKey,
  });

  static const _defaultHeight = 160.0;

  final List<FlowBucket> buckets;
  final double height;

  /// The key of a bucket's semantics node, by index.
  final Key Function(int index)? bucketKey;

  @override
  Widget build(BuildContext context) {
    final c = context.fynonaColors;
    final hc = GlassScope.of(context) == GlassMode.highContrast;
    final labelEvery = math.max(1, (buckets.length / 6).ceil());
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
                  painter: _FlowPainter(
                    buckets: buckets,
                    inflow: c.chartSeries1,
                    outflow: c.chartOutflow,
                    line: c.chartLine,
                    axis: c.borderOutline,
                    outline: hc ? c.contentPrimary : null,
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < buckets.length; i++)
                    Expanded(
                      child: Semantics(
                        key: bucketKey?.call(i),
                        label: buckets[i].semanticsLabel,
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
              for (var i = 0; i < buckets.length; i++)
                Expanded(
                  child: Text(
                    i % labelEvery == 0 ? buckets[i].label : '',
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

class _FlowPainter extends CustomPainter {
  _FlowPainter({
    required this.buckets,
    required this.inflow,
    required this.outflow,
    required this.line,
    required this.axis,
    required this.outline,
  });

  final List<FlowBucket> buckets;
  final Color inflow;
  final Color outflow;
  final Color line;
  final Color axis;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;
    var up = 0;
    var down = 0;
    for (final b in buckets) {
      up = math.max(up, math.max(b.inflow, b.net));
      down = math.max(down, math.max(b.outflow, -b.net));
    }
    final range = up + down;
    final zero = range == 0 ? size.height : size.height * up / range;
    double y(int weight) =>
        range == 0 ? zero : zero - weight * size.height / range;
    final slot = size.width / buckets.length;
    final bar = slot * 0.3;
    canvas.drawLine(
      Offset(0, zero),
      Offset(size.width, zero),
      Paint()
        ..color = axis
        ..strokeWidth = FynonaTokens.borderWidthHairline,
    );
    final stroke = outline == null
        ? null
        : (Paint()
            ..color = outline!
            ..style = PaintingStyle.stroke
            ..strokeWidth = FynonaTokens.borderWidthHighContrast);
    const radius = Radius.circular(FynonaTokens.radiusProgress);
    final points = <Offset>[];
    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final center = slot * i + slot / 2;
      final rects = [
        (
          RRect.fromRectAndRadius(
            Rect.fromPoints(
              Offset(center - bar, y(b.inflow)),
              Offset(center, zero),
            ),
            radius,
          ),
          inflow,
        ),
        (
          RRect.fromRectAndRadius(
            Rect.fromPoints(
              Offset(center, zero),
              Offset(center + bar, y(-b.outflow)),
            ),
            radius,
          ),
          outflow,
        ),
      ];
      for (final (rect, color) in rects) {
        if (rect.height <= 0) continue;
        canvas.drawRRect(rect, Paint()..color = color);
        if (stroke != null) canvas.drawRRect(rect, stroke);
      }
      points.add(Offset(center, y(b.net)));
    }
    final paint = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = FynonaTokens.borderWidthFocus;
    if (points.length > 1) {
      canvas.drawPath(Path()..addPolygon(points, false), paint);
    }
    for (final p in points) {
      canvas.drawCircle(p, FynonaTokens.space2 + 1, Paint()..color = line);
    }
  }

  @override
  bool shouldRepaint(_FlowPainter old) =>
      old.buckets != buckets ||
      old.inflow != inflow ||
      old.outflow != outflow ||
      old.line != line ||
      old.axis != axis ||
      old.outline != outline;
}
