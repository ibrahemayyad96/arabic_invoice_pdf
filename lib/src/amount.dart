/// Money as a whole number of minor units (halalas, fils, cents), so sums
/// never drift the way `double` does (`0.1 + 0.2 != 0.3`).
class Amount implements Comparable<Amount> {
  /// Creates an amount from minor units.
  const Amount(this.minor, {this.decimals = 2}) : assert(decimals >= 0);

  /// Converts a major-unit number (`12.5` SAR) to minor units, rounding half
  /// away from zero.
  factory Amount.of(num major, {int decimals = 2}) =>
      Amount(roundHalfUp(major * _pow10(decimals)), decimals: decimals);

  /// Zero.
  static const zero = Amount(0);

  /// The value in minor units.
  final int minor;

  /// Digits after the decimal point (2 for SAR, 3 for KWD).
  final int decimals;

  /// The value in major units, for display or JSON. Don't do math on it.
  double get major => minor / _pow10(decimals);

  /// Sum.
  Amount operator +(Amount other) =>
      Amount(minor + other.minor, decimals: decimals);

  /// Difference.
  Amount operator -(Amount other) =>
      Amount(minor - other.minor, decimals: decimals);

  /// This amount times [rate] (for example a VAT rate of `0.15`), rounded
  /// half up to the nearest minor unit.
  Amount percent(num rate) =>
      Amount(roundHalfUp(minor * rate), decimals: decimals);

  /// The amount with exactly [decimals] digits and no grouping, for example
  /// `1150.00`. This is the form the ZATCA QR code uses.
  String toPlainString() {
    final negative = minor < 0;
    final digits = minor.abs().toString().padLeft(decimals + 1, '0');
    final whole = digits.substring(0, digits.length - decimals);
    final frac = digits.substring(digits.length - decimals);
    return '${negative ? '-' : ''}$whole${decimals > 0 ? '.$frac' : ''}';
  }

  /// The amount with thousands separators, for example `1,150.00`.
  String format({String thousands = ',', String decimal = '.'}) {
    final plain = toPlainString();
    final negative = plain.startsWith('-');
    final body = negative ? plain.substring(1) : plain;
    final parts = body.split('.');
    final whole = parts[0];
    final grouped = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) grouped.write(thousands);
      grouped.write(whole[i]);
    }
    return '${negative ? '-' : ''}$grouped'
        '${parts.length > 1 ? '$decimal${parts[1]}' : ''}';
  }

  @override
  int compareTo(Amount other) => minor.compareTo(other.minor);

  @override
  bool operator ==(Object other) =>
      other is Amount && other.minor == minor && other.decimals == decimals;

  @override
  int get hashCode => Object.hash(minor, decimals);

  @override
  String toString() => toPlainString();
}

int _pow10(int n) {
  var r = 1;
  for (var i = 0; i < n; i++) {
    r *= 10;
  }
  return r;
}

/// Rounds half away from zero, after removing tiny floating-point noise
/// (so `1.005 * 100` gives 101, not 100).
int roundHalfUp(num value) {
  final cleaned = double.parse(value.toStringAsFixed(6));
  return cleaned.isNegative
      ? -((-cleaned) + 0.5).floor()
      : (cleaned + 0.5).floor();
}
