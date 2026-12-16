import 'package:flutter/services.dart';

final _nonDigits = RegExp(r'\D');

/// Formats digits as `1.250.000` while typing and keeps the amount as an int.
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(_nonDigits, '');
    if (digits.isEmpty) return const TextEditingValue();

    final normalized = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final formatted = formatRupiahDigits(int.tryParse(normalized) ?? 0);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Groups digits with dots, e.g. `1250000` becomes `1.250.000`.
String formatRupiahDigits(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) buffer.write('.');
  }
  final grouped = buffer.toString();
  return value < 0 ? '-$grouped' : grouped;
}

/// Reads a formatted rupiah string back into an integer.
int parseRupiah(String value) =>
    int.tryParse(value.replaceAll(_nonDigits, '')) ?? 0;
