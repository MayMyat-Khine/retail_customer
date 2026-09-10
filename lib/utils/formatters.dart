import 'package:intl/intl.dart';

/// 1234567 -> "1,234,567" (integer, thousands separators).
String formatNumber(num value) => NumberFormat('#,##0').format(value);

/// 12.5 -> "12.5", 1234.56 -> "1,234.56" (up to 2 decimals, no trailing zeros).
String formatDecimal(num value) => NumberFormat('#,##0.##').format(value);

/// "1,234,560 MMK"; bare grouped number when [currencyCode] is empty.
String formatPrice(num amount, String? currencyCode) {
  final code = currencyCode;
  return (code == null || code.isEmpty)
      ? formatNumber(amount)
      : '${formatNumber(amount)} $code';
}

/// Quantity with unit label: 3 -> "3 pcs"; bare number when [unit] is empty.
String withUnit(num quantity, String? unit) =>
    (unit == null || unit.isEmpty) ? '$quantity' : '$quantity $unit';
