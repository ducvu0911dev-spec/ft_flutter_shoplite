final _thousandsSeparator = RegExp(r'\d(?=(?:\d{3})+$)');

/// Formats a catalog amount already expressed in Vietnamese đồng.
String formatVnd(double amount) {
  final wholeDong = amount.toStringAsFixed(0);
  final grouped = wholeDong.replaceAllMapped(
    _thousandsSeparator,
    (match) => '${match[0]}.',
  );
  return '$grouped ₫';
}
