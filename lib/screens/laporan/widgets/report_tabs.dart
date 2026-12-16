import 'package:material_ui/material_ui.dart';

import '../../../core/app_colors.dart';
import '../../../core/date_labels.dart';
import '../../../services/product_service.dart';
import '../../../services/report_service.dart';
import '../../../widgets/ui_helpers.dart';

/// Shared revenue/cost breakdown used by the "Bulan" and "Rekap" tabs.
class FinancialBreakdown extends StatelessWidget {
  const FinancialBreakdown({super.key, required this.report});

  final ReportSummary report;

  @override
  Widget build(BuildContext context) {
    final netColor = report.netProfit < 0
        ? AppColors.danger
        : context.appColors.blue600;
    return Column(
      children: [
        InfoRow(
          label: 'Penjualan',
          value: formatRupiah(report.revenue),
          valueColor: context.appColors.textPrimary,
          icon: Icons.point_of_sale_outlined,
        ),
        const SizedBox(height: 14),
        InfoRow(
          label: 'HPP (modal barang)',
          value: '-${formatRupiah(report.cogs)}',
          valueColor: context.appColors.blue700,
          icon: Icons.inventory_2_outlined,
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1),
        ),
        InfoRow(
          label: 'Laba kotor',
          value: formatRupiah(report.grossProfit),
          valueColor: context.appColors.blue600,
          bold: true,
          icon: Icons.savings_outlined,
        ),
        const SizedBox(height: 14),
        InfoRow(
          label: 'Pengeluaran operasional',
          value: '-${formatRupiah(report.expense)}',
          valueColor: context.appColors.blue700,
          icon: Icons.receipt_long_outlined,
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1),
        ),
        InfoRow(
          label: 'Laba bersih',
          value: formatRupiah(report.netProfit),
          valueColor: netColor,
          bold: true,
          icon: Icons.account_balance_wallet_outlined,
        ),
      ],
    );
  }
}

/// The "DP" report tab.
class DpTab extends StatelessWidget {
  const DpTab({super.key, required this.report});

  final ReportSummary report;

  @override
  Widget build(BuildContext context) {
    final hasDp =
        report.dpItems.isNotEmpty ||
        report.dpOutstanding > 0 ||
        report.dpReceived > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: MiniStatCard(
                title: 'Sisa tagihan',
                value: formatRupiah(report.dpOutstanding),
                valueColor: AppColors.white,
                backgroundColor: context.appColors.cyan,
                titleColor: AppColors.white.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MiniStatCard(
                title: 'DP diterima',
                value: formatRupiah(report.dpReceived),
                valueColor: AppColors.white,
                backgroundColor: context.appColors.primary,
                titleColor: AppColors.white.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (!hasDp)
          const EmptyStateCard(
            icon: Icons.payments_outlined,
            title: 'Tidak ada DP aktif',
            subtitle: 'Semua transaksi sudah lunas.',
          )
        else
          SectionCard(
            title: 'Transaksi DP',
            subtitle: 'Pantau pembayaran yang belum lunas',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (report.dpItems.isNotEmpty) ...[
                  for (var i = 0; i < report.dpItems.length; i++) ...[
                    if (i > 0) const SizedBox(height: 14),
                    _DpProductRow(item: report.dpItems[i]),
                  ],
                  const SizedBox(height: 16),
                ],
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.appColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      InfoRow(
                        label: 'Harga',
                        value: formatRupiah(
                          report.dpReceived + report.dpOutstanding,
                        ),
                        valueColor: context.appColors.textPrimary,
                      ),
                      const SizedBox(height: 10),
                      InfoRow(
                        label: 'DP diterima',
                        value: formatRupiah(report.dpReceived),
                        valueColor: context.appColors.success,
                      ),
                      const SizedBox(height: 10),
                      InfoRow(
                        label: 'Sisa tagihan',
                        value: formatRupiah(report.dpOutstanding),
                        valueColor: AppColors.danger,
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DpProductRow extends StatelessWidget {
  const _DpProductRow({required this.item});

  final DpItem item;

  @override
  Widget build(BuildContext context) {
    final variant = item.variant.isEmpty ? 'Menunggu pelunasan' : item.variant;
    final due = item.dueDate;
    final days = due == null ? null : _daysUntil(due);
    final overdue = days != null && days < 0;
    final dueToday = days != null && days == 0;
    final dueSoon = days != null && days > 0 && days <= 3;
    final accent = overdue || dueToday
        ? AppColors.danger
        : context.appColors.warning;
    final accentSoft = overdue || dueToday
        ? AppColors.danger.withValues(alpha: 0.10)
        : context.appColors.warningSoft;

    var badgeLabel = 'Belum lunas';
    if (days != null) {
      if (days < 0) {
        badgeLabel = 'Terlambat ${-days} hari';
      } else if (days == 0) {
        badgeLabel = 'Jatuh tempo hari ini';
      } else if (days == 1) {
        badgeLabel = 'Besok';
      } else if (days <= 3) {
        badgeLabel = '$days hari lagi';
      }
    }

    final dueNote = days == null
        ? ''
        : days < 0
        ? ' · Terlambat ${-days} hari'
        : days == 0
        ? ' · Hari ini'
        : days <= 3
        ? ' · $days hari lagi'
        : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appColors.blue50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: overdue || dueToday || dueSoon
              ? accent.withValues(alpha: 0.35)
              : context.appColors.blue200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.hourglass_bottom_rounded,
                  color: accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      variant,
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
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: accentSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    color: accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (item.customerName.isNotEmpty ||
              item.customerPhone.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  color: context.appColors.blue500,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item.customerName.isNotEmpty)
                        Text(
                          'Pembeli: ${item.customerName}',
                          style: TextStyle(
                            color: context.appColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (item.customerPhone.isNotEmpty) ...[
                        if (item.customerName.isNotEmpty)
                          const SizedBox(height: 2),
                        Text(
                          'Telepon: ${item.customerPhone}',
                          style: TextStyle(
                            color: context.appColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
          if (due != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.event_outlined,
                  color: overdue || dueToday || dueSoon
                      ? accent
                      : context.appColors.blue500,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Janji pelunasan: ${formatDateId(due)}$dueNote',
                    style: TextStyle(
                      color: overdue || dueToday || dueSoon
                          ? accent
                          : context.appColors.textSecondary,
                      fontSize: 12,
                      fontWeight: overdue || dueToday || dueSoon
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (item.price > 0 || item.dpPaid > 0 || item.dpRemaining > 0) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1),
            ),
            InfoRow(
              label: 'Harga',
              value: formatRupiah(item.price),
              valueColor: context.appColors.textPrimary,
            ),
            const SizedBox(height: 8),
            InfoRow(
              label: 'DP dibayar',
              value: formatRupiah(item.dpPaid),
              valueColor: context.appColors.success,
            ),
            const SizedBox(height: 8),
            InfoRow(
              label: 'Sisa pembayaran',
              value: formatRupiah(item.dpRemaining),
              valueColor: accent,
              bold: true,
            ),
          ],
        ],
      ),
    );
  }
}

int _daysUntil(DateTime due) {
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);
  final date = DateTime.utc(due.year, due.month, due.day);
  return date.difference(today).inDays;
}

/// The "Rekap" report tab.
class RekapTab extends StatelessWidget {
  const RekapTab({super.key, required this.month, required this.report});

  final String month;
  final ReportSummary report;

  @override
  Widget build(BuildContext context) {
    final sold = report.transactions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionCard(
          title: 'Rekap bulan ini',
          subtitle: 'Perhitungan laba bersih $month',
          color: context.appColors.softSurface,
          child: FinancialBreakdown(report: report),
        ),
        const SizedBox(height: 14),
        if (sold.isEmpty)
          const EmptyStateCard(
            icon: Icons.inventory_2_outlined,
            title: 'Belum ada barang terjual',
            subtitle: 'Produk yang terjual bulan ini akan muncul di sini.',
          )
        else
          SectionCard(
            title: 'Ringkasan barang terjual',
            subtitle: 'Produk yang keluar bulan ini',
            child: Column(
              children: sold
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 6),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: context.appColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${item.title} · ${formatRupiah(item.amount)}',
                              style: TextStyle(
                                color: context.appColors.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur unduh laporan siap dihubungkan'),
              ),
            ),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text(
              'Unduh laporan',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.appColors.navy,
              foregroundColor: AppColors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
