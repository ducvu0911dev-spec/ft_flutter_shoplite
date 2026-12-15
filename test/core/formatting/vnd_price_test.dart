import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/formatting/vnd_price.dart';

void main() {
  test('formats whole đồng with periods between digit groups', () {
    expect(formatVnd(0), '0 ₫');
    expect(formatVnd(999), '999 ₫');
    expect(formatVnd(1000), '1.000 ₫');
    expect(formatVnd(250000), '250.000 ₫');
    expect(formatVnd(1234567), '1.234.567 ₫');
  });
}
