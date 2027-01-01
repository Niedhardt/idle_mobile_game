import 'package:flutter_test/flutter_test.dart';
import 'package:idle_mobile_game/game/format.dart';

void main() {
  test('small amounts are shown in full', () {
    expect(formatAmount(0), '0');
    expect(formatAmount(9999), '9999');
    expect(formatAmount(12.6), '13');
  });

  test('large amounts are shortened', () {
    expect(formatAmount(12345), '12.3K');
    expect(formatAmount(99999), '100K');
    expect(formatAmount(999999), '1.0M');
    expect(formatAmount(1500000), '1.5M');
    expect(formatAmount(250000000), '250M');
    expect(formatAmount(7e12), '7.0T');
  });

  test('times are minutes and seconds, rounded up', () {
    expect(formatTime(60), '1:00');
    expect(formatTime(59.2), '1:00');
    expect(formatTime(5), '0:05');
    expect(formatTime(0), '0:00');
    expect(formatTime(125), '2:05');
  });
}
