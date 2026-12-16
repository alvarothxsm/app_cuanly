import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';

/// Cuanly app mark: a four-quadrant rounded square, with a crisp white card
/// in the middle and a navy-slate checkmark.
class CuanlyLogo extends StatelessWidget {
  static const Color topLeftColor = Color(0xFF005792);
  static const Color topRightColor = Color(0xFF0CA0C8);
  static const Color bottomLeftColor = Color(0xFF0CA0C8);
  static const Color bottomRightColor = Color(0xFF1B365D);
  static const Color documentFoldColor = Color(0xFFD5D0C8);
  static const Color checkColor = Color(0xFF26323F);

  static const List<Color> quadrantColors = [
    topLeftColor,
    topRightColor,
    bottomLeftColor,
    bottomRightColor,
  ];

  final double size;
  final bool showShadow;

  const CuanlyLogo({super.key, this.size = 88, this.showShadow = false});

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: context.appColors.navy.withValues(alpha: 0.24),
                  blurRadius: size * 0.34,
                  offset: Offset(0, size * 0.14),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(child: CustomPaint(painter: _QuadrantPainter())),
            SizedBox(
              width: size * 0.50,
              height: size * 0.50,
              child: CustomPaint(
                painter: _DocumentPainter(
                  fold: size * 0.13,
                  radius: size * 0.10,
                  shadowColor: context.appColors.navy.withValues(alpha: 0.20),
                  foldColor: CuanlyLogo.documentFoldColor,
                  edgeColor: CuanlyLogo.documentFoldColor,
                ),
                child: Center(
                  child: Icon(
                    Icons.check_rounded,
                    color: CuanlyLogo.checkColor,
                    size: size * 0.32,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Paints the white document card with a folded top-right corner.
class _DocumentPainter extends CustomPainter {
  const _DocumentPainter({
    required this.fold,
    required this.radius,
    required this.shadowColor,
    required this.foldColor,
    required this.edgeColor,
  });

  final double fold;
  final double radius;
  final Color shadowColor;
  final Color foldColor;
  final Color edgeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Rounded card with the top-right corner sliced off along the fold.
    final card = Path.combine(
      PathOperation.difference,
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))),
      Path()
        ..moveTo(size.width - fold, -1)
        ..lineTo(size.width + 1, fold)
        ..lineTo(size.width + 1, -1)
        ..close(),
    );

    canvas.drawShadow(card, shadowColor, 2, false);
    canvas.drawPath(card, Paint()..color = AppColors.white);

    // The folded flap that remains inside the card.
    final flap = Path()
      ..moveTo(size.width - fold, 0)
      ..lineTo(size.width, fold)
      ..lineTo(size.width - fold, fold)
      ..close();
    canvas.drawPath(flap, Paint()..color = foldColor);
    canvas.drawLine(
      Offset(size.width - fold, 0),
      Offset(size.width, fold),
      Paint()
        ..color = edgeColor
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _DocumentPainter oldDelegate) {
    return oldDelegate.fold != fold ||
        oldDelegate.radius != radius ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.foldColor != foldColor ||
        oldDelegate.edgeColor != edgeColor;
  }
}

class _QuadrantPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final halfWidth = size.width / 2;
    final halfHeight = size.height / 2;
    final paint = Paint()..style = PaintingStyle.fill;

    paint.color = CuanlyLogo.topLeftColor;
    canvas.drawRect(Rect.fromLTWH(0, 0, halfWidth, halfHeight), paint);

    paint.color = CuanlyLogo.topRightColor;
    canvas.drawRect(Rect.fromLTWH(halfWidth, 0, halfWidth, halfHeight), paint);

    paint.color = CuanlyLogo.bottomLeftColor;
    canvas.drawRect(Rect.fromLTWH(0, halfHeight, halfWidth, halfHeight), paint);

    paint.color = CuanlyLogo.bottomRightColor;
    canvas.drawRect(
      Rect.fromLTWH(halfWidth, halfHeight, halfWidth, halfHeight),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
