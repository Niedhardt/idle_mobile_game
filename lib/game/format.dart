/// Shortens large amounts, such as 12345 to 12.3K, so they fit on small screens.
String formatAmount(num amount) {
  const units = ['', 'K', 'M', 'B', 'T'];
  if (amount < 10000) {
    return amount.round().toString();
  }
  var value = amount.toDouble();
  var unit = 0;
  // 999.95K would round to 1000.0K, so it moves up to 1.0M.
  while (value >= 999.95 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  // 99.95K would round to 100.0K, so it is shown without a decimal.
  final digits = value >= 99.95 ? 0 : 1;
  return '${value.toStringAsFixed(digits)}${units[unit]}';
}

/// Minutes and seconds, rounded up, such as 1:05.
String formatTime(double seconds) {
  final whole = seconds.ceil();
  return '${whole ~/ 60}:${(whole % 60).toString().padLeft(2, '0')}';
}
