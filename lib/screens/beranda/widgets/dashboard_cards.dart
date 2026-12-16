import 'package:material_ui/material_ui.dart';

import '../../../core/app_colors.dart';
import '../../../services/report_service.dart';
import '../../../widgets/ui_helpers.dart';

/// Three equal-width compact status cards on Beranda.
class DashboardMetricRow extends StatelessWidget {
  const DashboardMetricRow({
    super.key,
    required this.summary,
    this.onProductsTap,
    this.onSoldTap,
    this.onDpTap,
  });

  final DashboardSummary summary;
  final VoidCallback? onProductsTap;
  final VoidCallback? onSoldTap;
  final VoidCallback? onDpTap;

  @override
  Widget build(BuildContext context) {
    final availableCount = summary.availableCount ?? summary.productCount;
    final items = <_StatusCardData>[
      _StatusCardData(
        icon: Icons.inventory_2_outlined,
        value: '$availableCount',
        label: 'Tersedia',
        onTap: onProductsTap,
      ),
      _StatusCardData(
        icon: Icons.timelapse_rounded,
        value: '${summary.dpCount}',
        label: 'DP',
        onTap: onDpTap,
      ),
      _StatusCardData(
        icon: Icons.shopping_bag_outlined,
        value: '${summary.soldCount}',
        label: 'Terjual',
        onTap: onSoldTap,
      ),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _StatusMetricCard(data: items[i])),
        ],
      ],
    );
  }
}

/// The "Perlu perhatian" list on Beranda.
class DashboardAttentionList extends StatelessWidget {
  const DashboardAttentionList({
    super.key,
    required this.summary,
    required this.onLowStockTap,
    required this.onDpTap,
  });

  final DashboardSummary summary;
  final VoidCallback onLowStockTap;
  final VoidCallback onDpTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Perlu perhatian',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.blue100),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              _Attention(
                icon: Icons.inventory_2_outlined,
                title: 'Produk menipis',
                subtitle: 'Cek stok produk yang hampir habis',
                onTap: onLowStockTap,
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.blue100,
                indent: 16,
                endIndent: 16,
              ),
              _Attention(
                icon: Icons.payments_outlined,
                title: 'DP belum lunas',
                subtitle: '${summary.dpCount} transaksi menunggu pelunasan',
                onTap: onDpTap,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusCardData {
  const _StatusCardData({
    required this.icon,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final VoidCallback? onTap;
}

class _StatusMetricCard extends StatelessWidget {
  const _StatusMetricCard({required this.data});

  final _StatusCardData data;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 108,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.blue100),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: AppColors.transparent,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: data.onTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconTile(
                    icon: data.icon,
                    size: 38,
                    iconSize: 19,
                    radius: 12,
                    background: AppColors.blue100,
                    foreground: AppColors.blue600,
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Text(
                      data.value,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 26,
                        height: 1.1,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Text(
                      data.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: AppColors.blue700,
                        fontSize: 13,
                        height: 1.1,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Attention extends StatelessWidget {
  const _Attention({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              IconTile(
                icon: icon,
                size: 36,
                iconSize: 18,
                radius: 11,
                background: AppColors.blue100,
                foreground: AppColors.blue600,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.blue300,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
