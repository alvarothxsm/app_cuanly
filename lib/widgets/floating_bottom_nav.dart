import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';

/// Height of the floating capsule itself (excluding the safe-area gap).
const double kFloatingNavHeight = 62;

/// Gap between the capsule and the system navigation area/home indicator.
const double kFloatingNavBottomGap = 14;

/// Maximum capsule width on tablets and wide browser viewports.
const double kFloatingNavMaxWidth = 420;

/// Bottom padding scrollable screens should add so their last item clears the
/// floating bar. Add `MediaQuery.paddingOf(context).bottom` on top of this.
const double kFloatingNavClearance = 96;

/// One destination in [FloatingBottomNav].
class FloatingNavItem {
  const FloatingNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badge,
    this.badgeSemanticLabel,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;

  /// Optional badge text, e.g. `'3'` for a count or `'!'` for an alert.
  final String? badge;
  final String? badgeSemanticLabel;
}

/// Compact frosted-white floating pill navigation bar with animated active
/// highlights.
class FloatingBottomNav extends StatelessWidget {
  const FloatingBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelected,
  }) : assert(items.length > 0);

  final List<FloatingNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, kFloatingNavBottomGap),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kFloatingNavMaxWidth),
          child: SizedBox(
            height: kFloatingNavHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: context.appColors.blue600.withValues(alpha: 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: [
                      // Base translucent fill so content behind shows through.
                      Positioned.fill(
                        child: ColoredBox(
                          color: context.appColors.surface.withValues(
                            alpha: 0.90,
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: context.appColors.blue200.withValues(
                              alpha: 0.75,
                            ),
                            width: 1.2,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 5,
                          ),
                          child: Row(
                            children: [
                              for (var i = 0; i < items.length; i++)
                                Expanded(
                                  child: _FloatingNavSlot(
                                    item: items[i],
                                    selected: i == currentIndex,
                                    onTap: () {
                                      if (i == currentIndex) return;
                                      HapticFeedback.selectionClick();
                                      onSelected(i);
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavSlot extends StatelessWidget {
  const _FloatingNavSlot({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final FloatingNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.appColors.primary
        : context.appColors.blue700.withValues(alpha: 0.72);
    final badge = (item.badge == null || item.badge!.isEmpty)
        ? null
        : item.badge;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          splashColor: context.appColors.primary.withValues(alpha: 0.06),
          highlightColor: context.appColors.primary.withValues(alpha: 0.04),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: selected
                  ? context.appColors.navActiveTint
                  : AppColors.transparent,
              borderRadius: BorderRadius.circular(999),
              border: selected
                  ? Border.all(
                      color: context.appColors.blue200.withValues(alpha: 0.85),
                    )
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      selected ? item.activeIcon : item.icon,
                      size: 20,
                      color: color,
                    ),
                    if (badge != null)
                      Positioned(
                        top: -5,
                        right: -9,
                        child: _NavBadge(
                          label: badge,
                          semanticLabel: item.badgeSemanticLabel,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.05,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBadge extends StatelessWidget {
  const _NavBadge({required this.label, this.semanticLabel});

  final String label;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? '$label notifikasi',
      child: Container(
        constraints: const BoxConstraints(minWidth: 16),
        height: 16,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.navBadge,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.90),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 10,
            height: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
