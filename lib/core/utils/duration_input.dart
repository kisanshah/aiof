import 'package:flutter/services.dart';

/// Masks a numeric entry into a fixed `MM:SS` timer display, filling from the
/// right as digits are typed (so "9" → 00:09, "130" → 01:30, "1230" → 12:30).
/// At most four digits are kept. Pair with [parseMmSs]/[formatMmSs] to convert
/// to and from a plain seconds value.
class MmSsInputFormatter extends TextInputFormatter {
  const MmSsInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    if (digits.length > 4) digits = digits.substring(digits.length - 4);

    final sec = digits.length <= 2
        ? digits.padLeft(2, '0')
        : digits.substring(digits.length - 2);
    final min = digits.length <= 2
        ? '00'
        : digits.substring(0, digits.length - 2).padLeft(2, '0');
    final text = '$min:$sec';

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// `seconds` → `MM:SS` (e.g. 90 → "01:30").
String formatMmSs(int seconds) {
  final m = (seconds ~/ 60).toString().padLeft(2, '0');
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// `MM:SS` (or raw digits) → total seconds, or null when empty.
int? parseMmSs(String text) {
  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  final d = digits.length > 4 ? digits.substring(digits.length - 4) : digits;
  final sec = int.parse(d.length <= 2 ? d : d.substring(d.length - 2));
  final min = d.length <= 2 ? 0 : int.parse(d.substring(0, d.length - 2));
  return min * 60 + sec;
}
