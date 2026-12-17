const _monthNames = <String>[
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const _monthShortNames = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Example: `15 Desember 2026`.
String formatDateId(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

/// Example: `Des 2026`. Matches the month filter used by reports.
String formatMonthYearId(DateTime date) =>
    '${_monthShortNames[date.month - 1]} ${date.year}';

/// Whole days from today to [due]: negative when overdue, 0 when today.
int daysUntilDate(DateTime due) {
  final now = DateTime.now();
  final today = DateTime.utc(now.year, now.month, now.day);
  final date = DateTime.utc(due.year, due.month, due.day);
  return date.difference(today).inDays;
}

/// Example: `Hari ini, 15 Desember 2026` when [date] is today.
String formatDateWithTodayId(DateTime date) {
  final now = DateTime.now();
  final formatted = formatDateId(date);
  final isToday =
      date.year == now.year && date.month == now.month && date.day == now.day;
  return isToday ? 'Hari ini, $formatted' : formatted;
}
