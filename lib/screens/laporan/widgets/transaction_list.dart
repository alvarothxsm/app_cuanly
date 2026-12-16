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
              style: TextStyle(
                color: context.appColors.textSecondary,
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
                valueColor: context.appColors.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MiniStatCard(
                title: 'DP aktif',
                value: '${report.dpCount}',
                valueColor: context.appColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Riwayat transaksi',
          style: TextStyle(
            color: context.appColors.textPrimary,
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
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: context.appColors.successSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.arrow_downward_rounded,
              color: context.appColors.success,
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
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.appColors.textSecondary,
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
            style: TextStyle(
              color: context.appColors.success,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
