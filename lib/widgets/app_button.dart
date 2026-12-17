import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';
import '../core/app_radius.dart';

class AppButton extends StatefulWidget {
  final String label;
  final String? loadingLabel;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool outlined;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double borderRadius;
  final double height;

  const AppButton({
    super.key,
    required this.label,
    this.loadingLabel,
    this.onPressed,
    this.isLoading = false,
    this.outlined = false,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.borderRadius = AppRadius.control,
    this.height = kControlHeight,
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(widget.borderRadius),
    );
    final foreground =
        widget.foregroundColor ??
        (widget.outlined ? context.appColors.blue700 : AppColors.white);
    final child = widget.isLoading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(foreground),
                ),
              ),
              if (widget.loadingLabel != null) ...[
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    widget.loadingLabel!,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 18),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );
    final action = widget.isLoading ? null : widget.onPressed;

    Widget button;
    if (widget.outlined) {
      button = OutlinedButton(
        onPressed: action,
        style: OutlinedButton.styleFrom(
          backgroundColor: context.appColors.surface,
          foregroundColor: foreground,
          side: BorderSide(color: context.appColors.blue200),
          shape: shape,
          textStyle: const TextStyle(fontSize: 15),
        ),
        child: child,
      );
    } else {
      final decoration = BoxDecoration(
        color: widget.backgroundColor,
        gradient: widget.backgroundColor == null
            ? LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [AppColors.brandBlue600, AppColors.brandBlue500],
              )
            : null,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue600.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      );
      button = DecoratedBox(
        decoration: decoration,
        child: ElevatedButton(
          onPressed: action,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.transparent,
            foregroundColor: foreground,
            elevation: 0,
            shadowColor: AppColors.transparent,
            shape: shape,
            textStyle: const TextStyle(fontSize: 15),
          ),
          child: child,
        ),
      );
    }

    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: SizedBox(
          width: double.infinity,
          height: widget.height,
          child: button,
        ),
      ),
    );
  }
}
