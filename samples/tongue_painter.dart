import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game_config.dart';
import 'model/tongue.dart';

/// Draws a tapered, softly curved chameleon tongue from the mouth to its prey.
class TonguePainter extends CustomPainter {
  TonguePainter({required this.tongue, required this.anchor});

  final Tongue tongue;
  final Offset anchor;

  @override
  void paint(Canvas canvas, Size size) {
    final target = tongue.targetPosition;
    if (tongue.isIdle || target == null) return;

    final targetPixels = Offset(
      target.dx * size.width,
      target.dy * size.height,
    );
    final tip = Offset.lerp(anchor, targetPixels, tongue.extension)!;
    final delta = tip - anchor;
    final distance = delta.distance;
    if (distance < 1) return;

    final direction = delta / distance;
    final normal = Offset(-direction.dy, direction.dx);
    // A small downward bow gives the tongue volume and elasticity without
    // making its fast ballistic strike look floppy.
    final control =
        Offset.lerp(anchor, tip, 0.52)! +
        Offset(0, math.min(12, distance * 0.035));
    const segments = 22;
    final centers = <Offset>[];
    final widths = <double>[];
    for (var index = 0; index <= segments; index++) {
      final t = index / segments;
      final inverse = 1 - t;
      centers.add(
        anchor * (inverse * inverse) +
            control * (2 * inverse * t) +
            tip * (t * t),
      );
      // Muscular at the mouth, narrower through the projected shaft.
      widths.add(
        (GameConfig.tongueWidth * 0.68) * (1 - t) +
            (GameConfig.tongueWidth * 0.36) * t,
      );
    }

    final silhouette = Path();
    for (var index = 0; index <= segments; index++) {
      final point = centers[index] + normal * widths[index];
      if (index == 0) {
        silhouette.moveTo(point.dx, point.dy);
      } else {
        silhouette.lineTo(point.dx, point.dy);
      }
    }
    for (var index = segments; index >= 0; index--) {
      final point = centers[index] - normal * widths[index];
      silhouette.lineTo(point.dx, point.dy);
    }
    silhouette.close();

    final bounds = Rect.fromPoints(anchor, tip).inflate(16);
    canvas.drawPath(
      silhouette.shift(const Offset(0, 1.7)),
      Paint()
        ..color = const Color(0x660E0710)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
    );
    canvas.drawPath(
      silhouette,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF8F244B), Color(0xFFE64B78), Color(0xFFFF7795)],
          stops: [0, 0.48, 1],
        ).createShader(bounds),
    );

    // Wet specular ribbon following the upper surface.
    final highlight = Path()..moveTo(centers[2].dx, centers[2].dy);
    for (var index = 3; index < segments; index++) {
      final point = centers[index] - normal * (widths[index] * 0.36);
      highlight.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      highlight,
      Paint()
        ..color = const Color(0x99FFD5DF)
        ..strokeWidth = 1.35
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Chameleon tongues terminate in a fleshy adhesive pad rather than a
    // perfect circle. It widens slightly at full contact.
    final contact = Curves.easeOut.transform(tongue.extension);
    final tipRadius = GameConfig.tongueTipRadius * (0.82 + contact * 0.18);
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(math.atan2(direction.dy, direction.dx));
    final pad = Rect.fromCenter(
      center: Offset.zero,
      width: tipRadius * 2.35,
      height: tipRadius * 1.55,
    );
    canvas.drawOval(
      pad.shift(const Offset(1.2, 1.5)),
      Paint()
        ..color = const Color(0x550D050A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8),
    );
    canvas.drawOval(
      pad,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          colors: [Color(0xFFFFA1B5), Color(0xFFF05B82), Color(0xFFB52D59)],
          stops: [0, 0.58, 1],
        ).createShader(pad),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-tipRadius * 0.25, -tipRadius * 0.28),
        width: tipRadius * 0.72,
        height: tipRadius * 0.27,
      ),
      Paint()..color = const Color(0xB3FFE3E9),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TonguePainter oldDelegate) =>
      oldDelegate.tongue != tongue || oldDelegate.anchor != anchor;
}
