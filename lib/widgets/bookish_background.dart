import 'package:flutter/material.dart';

/// Layered, zero-asset bookish ambient canvas with soft terracotta radial glows
/// and delicate architectural/botanical line-art watermarks.
class BookishBackground extends StatelessWidget {
  const BookishBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = theme.scaffoldBackgroundColor;
    final primary = theme.colorScheme.primary;
    final linen = theme.colorScheme.surfaceContainerHighest;

    return Container(
      color: baseColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: _BookishCanvasPainter(
                primary: primary,
                linen: linen,
                isDark: isDark,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _BookishCanvasPainter extends CustomPainter {
  const _BookishCanvasPainter({
    required this.primary,
    required this.linen,
    required this.isDark,
  });

  final Color primary;
  final Color linen;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Soft radial warm corner glows
    final topRightGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          primary.withValues(alpha: isDark ? 0.12 : 0.09),
          primary.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.92, size.height * 0.08),
          radius: size.width * 0.55,
        ),
      );
    canvas.drawRect(Offset.zero & size, topRightGlow);

    final bottomLeftGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          linen.withValues(alpha: isDark ? 0.25 : 0.28),
          linen.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.1, size.height * 0.92),
          radius: size.width * 0.6,
        ),
      );
    canvas.drawRect(Offset.zero & size, bottomLeftGlow);

    // 2. Subtle notebook dot texture along margins
    final dotPaint = Paint()
      ..color = primary.withValues(alpha: isDark ? 0.06 : 0.05);
    const spacing = 28.0;
    for (double x = 18; x < size.width; x += spacing) {
      for (double y = 18; y < size.height; y += spacing) {
        if (y < size.height * 0.22 || y > size.height * 0.78) {
          canvas.drawCircle(Offset(x, y), 1.1, dotPaint);
        }
      }
    }

    // 3. Delicate open-book spine & botanical arc watermark
    final linePaint = Paint()
      ..color = primary.withValues(alpha: isDark ? 0.07 : 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final bookPath = Path()
      ..moveTo(size.width * 0.72, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.84,
        size.height * 0.82,
        size.width * 0.96,
        size.height * 0.86,
      )
      ..moveTo(size.width * 0.72, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.84,
        size.height * 0.94,
        size.width * 0.96,
        size.height * 0.90,
      );
    canvas.drawPath(bookPath, linePaint);

    // Subtle botanical leaf curve in top-left margin
    final leafPath = Path()
      ..moveTo(0, size.height * 0.14)
      ..quadraticBezierTo(
        size.width * 0.12,
        size.height * 0.08,
        size.width * 0.18,
        0,
      );
    canvas.drawPath(leafPath, linePaint);
  }

  @override
  bool shouldRepaint(covariant _BookishCanvasPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.linen != linen ||
      oldDelegate.isDark != isDark;
}
