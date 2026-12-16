import 'package:material_ui/material_ui.dart';

import '../../../core/app_colors.dart';

/// Seven-day profit chart card on Beranda.
class WeeklyChartCard extends StatelessWidget {
  const WeeklyChartCard({super.key, required this.weeklySeries});

  final List<int> weeklySeries;

  /// Monday..Sunday labels, matching `DashboardSummary.weeklySeries` order.
  static const _dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    final series = List<int>.generate(
      _dayLabels.length,
      (i) => i < weeklySeries.length ? weeklySeries[i] : 0,
    );
    final maxVal = series.fold<int>(0, (a, b) => b > a ? b : a);
    final todayIndex = DateTime.now().weekday - 1;
    final bars = List.generate(_dayLabels.length, (i) {
      final value = series[i];
      final ratio = maxVal > 0 ? value / maxVal : 0.0;
      return _Bar(
        _dayLabels[i],
        ratio.clamp(0.0, 1.0),
        value: value,
        isToday: i == todayIndex,
      );
    });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Laba 7 hari',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 190,
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
            decoration: BoxDecoration(
              color: AppColors.blue50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.blue100),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(
                      4,
                      (_) => Container(height: 1, color: AppColors.blue100),
                    ),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: bars.map((b) {
                    final h = b.ratio <= 0
                        ? 4.0
                        : (132 * b.ratio).clamp(14.0, 132.0);
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            SizedBox(
                              height: 14,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _compactValue(b.value),
                                  maxLines: 1,
                                  softWrap: false,
                                  style: const TextStyle(
                                    color: AppColors.blue700,
                                    fontSize: 9,
                                    height: 1.1,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              height: h,
                              decoration: BoxDecoration(
                                color: b.isToday
                                    ? AppColors.blue600
                                    : AppColors.blue200,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              height: 14,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  b.day,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    color: b.isToday
                                        ? AppColors.blue700
                                        : AppColors.textSecondary,
                                    fontSize: 10.5,
                                    height: 1.1,
                                    fontWeight: b.isToday
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _compactValue(int value) {
  final abs = value.abs();
  final sign = value < 0 ? '-' : '';
  if (abs >= 1000000) {
    final jt = abs / 1000000;
    return '$sign${jt.toStringAsFixed(jt % 1 == 0 ? 0 : 1)}jt';
  }
  if (abs >= 1000) return '$sign${(abs / 1000).round()}rb';
  return '$sign$abs';
}

class _Bar {
  const _Bar(this.day, this.ratio, {required this.value, this.isToday = false});

  final String day;
  final double ratio;
  final int value;
  final bool isToday;
}
