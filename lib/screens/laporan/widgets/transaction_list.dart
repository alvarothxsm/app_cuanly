import 'package:material_ui/material_ui.dart';

import '../../../core/app_colors.dart';
import '../../../services/product_service.dart';
import '../../../services/report_service.dart';
import '../../../widgets/ui_helpers.dart';

/// The "Pembeli" report tab.
class PembeliTab extends StatelessWidget {
  const PembeliTab({
    super.key,
    required this.report,
    required this.revenueLabel,
  });

  final ReportSummary report;
  final String revenueLabel;

  @override
  Widget build(BuildContext context) {
    final items = report.transactions;
    final list = <Widget>[];
    String? last;
    for (final t in items) {
      if (t.group != last) {
        last = t.group;
        list.add(
          Padding(
            padding: EdgeInsets.only(top: list.isEmpty ? 0 : 8, bottom: 8),
            child: Text(
              t.group,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }
      list.add(ReportTransactionTile(item: t));
      list.add(const SizedBox(height: 10));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: MiniStatCard(
                title: 'Terjual',
                value: '${report.soldCount} item',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MiniStatCard(
                title: 'Pemasukan',
                value: revenueLabel,
                valueColor: AppColors.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MiniStatCard(
                title: 'DP aktif',
                value: '${report.dpCount}',
                valueColor: AppColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Riwayat transaksi',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          const EmptyStateCard(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada transaksi',
            subtitle: 'Transaksi penjualan akan muncul di sini.',
          )
        else
          ...list,
      ],
    );
  }
}

class ReportTransactionTile extends StatelessWidget {
  const ReportTransactionTile({super.key, required this.item});

  final ReportTransaction item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.arrow_downward_rounded,
              color: AppColors.success,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '+${formatRupiah(item.amount)}',
            style: const TextStyle(
              color: AppColors.success,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
