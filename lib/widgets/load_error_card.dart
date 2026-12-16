import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';
import 'ui_helpers.dart';

/// Shared "failed to load" card used by data-driven screens.
class LoadErrorCard extends StatelessWidget {
  const LoadErrorCard({
    super.key,
    required this.title,
    required this.onRetry,
    this.detail,
  });

  final String title;
  final VoidCallback onRetry;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: AppCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.textSecondary,
              size: 32,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              (detail ?? '').trim().isEmpty
                  ? 'Periksa koneksi lalu coba lagi.'
                  : detail!.trim(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
