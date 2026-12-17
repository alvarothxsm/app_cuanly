import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';
import '../core/app_data_refresh.dart';
import '../screens/notifikasi/notifikasi_screen.dart';
import '../services/notification_service.dart';

/// Shared header bell: shows a red dot when notifications exist and opens
/// [NotifikasiScreen].
class NotificationBellButton extends StatefulWidget {
  const NotificationBellButton({super.key, this.onOpenProducts});

  /// Opens the Produk tab with a status filter (1 = Tersedia, 2 = DP).
  final ValueChanged<int>? onOpenProducts;

  @override
  State<NotificationBellButton> createState() => _NotificationBellButtonState();
}

class _NotificationBellButtonState extends State<NotificationBellButton> {
  bool _hasNotification = false;
  late final VoidCallback _dataRefreshListener = _loadState;

  @override
  void initState() {
    super.initState();
    AppDataRefresh.revision.addListener(_dataRefreshListener);
    _loadState();
  }

  @override
  void dispose() {
    AppDataRefresh.revision.removeListener(_dataRefreshListener);
    super.dispose();
  }

  Future<void> _loadState() async {
    try {
      final data = await const NotificationService().fetch();
      if (!mounted) return;
      final has = data.isNotEmpty;
      if (has != _hasNotification) {
        setState(() => _hasNotification = has);
      }
    } catch (_) {
      // Keep the previous dot state if notification data cannot load.
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            NotifikasiScreen(onOpenProducts: widget.onOpenProducts),
      ),
    );
    if (mounted) _loadState();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Semantics(
      button: true,
      label: 'Buka notifikasi',
      child: Material(
        color: AppColors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _openNotifications,
          customBorder: const CircleBorder(),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: colors.blue200.withValues(alpha: 0.75),
              ),
              boxShadow: [
                BoxShadow(
                  color: colors.shadow,
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  color: colors.blue700,
                  size: 22,
                ),
                if (_hasNotification)
                  Positioned(
                    top: 12,
                    right: 13,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.white,
                          width: 1.2,
                        ),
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
