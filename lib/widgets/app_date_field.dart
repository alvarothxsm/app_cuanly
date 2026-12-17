import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';
import '../core/app_radius.dart';
import '../core/date_labels.dart';

/// Labelled read-only date input that opens a date picker when tapped.
class AppDateField extends StatelessWidget {
  const AppDateField({
    super.key,
    required this.label,
    required this.date,
    required this.onTap,
    this.showTodayPrefix = false,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;
  final bool showTodayPrefix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: context.appColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: Container(
            height: kControlHeight,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: context.appColors.blue50,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: context.appColors.blue200),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    showTodayPrefix
                        ? formatDateWithTodayId(date)
                        : formatDateId(date),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.appColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.calendar_month_outlined,
                  color: context.appColors.blue500,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
