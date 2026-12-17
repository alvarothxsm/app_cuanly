import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';

/// Circular profile photo with an initial fallback.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.imageUrl,
    required this.initial,
    this.size = 56,
    this.backgroundColor,
    this.foregroundColor,
    this.fontSize,
  });

  final String? imageUrl;
  final String initial;
  final double size;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initial,
        style: TextStyle(
          color: foregroundColor ?? AppColors.white,
          fontSize: fontSize ?? size * 0.4,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: imageUrl == null || imageUrl!.isEmpty
          ? fallback
          : Image.network(
              imageUrl!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
