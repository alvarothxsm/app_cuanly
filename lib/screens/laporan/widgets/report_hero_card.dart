import 'package:material_ui/material_ui.dart';

import '../../../core/app_colors.dart';
import '../../../services/product_service.dart';
import '../../../widgets/ui_helpers.dart';

/// Summary card at the top of the "Bulan" report tab.
class ReportHeroCard extends StatelessWidget {
  const ReportHeroCard({
    super.key,
    required this.month,
    required this.netProfit,
  });

  final String month;
  final int netProfit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.brandBlue700,
            AppColors.brandBlue600,
            AppColors.brandBlue500,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: context.appColors.blue600.withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _glassPill(
                Text(
                  'Laba bersih $month',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.70),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Spacer(),
              _glassPill(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.trending_up_rounded,
                      size: 14,
                      color: AppColors.white.withValues(alpha: 0.92),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'vs bulan lalu',
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.96),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                border: true,
              ),
            ],
          ),
          const SizedBox(height: 16),
          CountUpText(
            value: netProfit,
            formatter: formatRupiah,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Keuntungan bersih setelah modal dan biaya operasional',
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.70),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassPill(Widget child, {bool border = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: border ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.white.withValues(alpha: border ? 0.22 : 0.0),
        ),
      ),
      child: child,
    );
  }
}
