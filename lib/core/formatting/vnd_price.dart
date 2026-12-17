final _thousandsSeparator = RegExp(r'\d(?=(?:\d{3})+$)');

/// Formats a catalog amount already expressed in Vietnamese đồng.
String formatVnd(double amount) =>
    '${_groupDigits(amount.toStringAsFixed(0))} ₫';

/// Formats a cart amount without rounding away fractional đồng.
String formatVndHundredths(int amount) {
  final absolute = amount.abs();
  final whole = _groupDigits((absolute ~/ 100).toString());
  final fraction = absolute % 100;
  final sign = amount < 0 ? '-' : '';
  final decimal = fraction == 0
      ? ''
      : ',${fraction.toString().padLeft(2, '0')}';
  return '$sign$whole$decimal ₫';
}

String _groupDigits(String digits) =>
    digits.replaceAllMapped(_thousandsSeparator, (match) => '${match[0]}.');
