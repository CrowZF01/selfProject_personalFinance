import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'formatters.dart';

/// Memberi titik ribuan saat mengetik nominal rupiah (1500000 -> 1.500.000).
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return TextEditingValue.empty;
    if (digits.length > 13) return oldValue;
    final text = NumberFormat('#,##0', 'id_ID').format(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Kolom isian nominal sesuai mata uang aktif.
class AmountInput {
  AmountInput._();

  static List<TextInputFormatter> get formatters => [
        AppFormatters.isIdr
            ? const RupiahInputFormatter()
            : FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ];

  static TextInputType get keyboard =>
      TextInputType.numberWithOptions(decimal: !AppFormatters.isIdr);

  /// Null bila kosong atau bukan angka.
  static double? parse(String text) => double.tryParse(
        AppFormatters.isIdr ? text.replaceAll(RegExp(r'\D'), '') : text.trim(),
      );

  /// Nilai awal kolom isian.
  static String initial(double? v) {
    if (v == null || v <= 0) return '';
    if (AppFormatters.isIdr) return NumberFormat('#,##0', 'id_ID').format(v.round());
    return v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);
  }
}
