/// An exact rational value. Decimal literals and basic arithmetic stay exact
/// until formatting or a scientific operation requires an approximation.
class ExactNumber {
  factory(BigInt numerator, [BigInt? denominator]) {
    final divisor = denominator ?? BigInt.one;
    if (divisor == BigInt.zero) throw const FormatException('Division by zero');
    final gcd = numerator.gcd(divisor);
    final sign = divisor.isNegative ? -BigInt.one : BigInt.one;
    return ExactNumber._(numerator ~/ gcd * sign, divisor.abs() ~/ gcd);
  }

  const new _(this.numerator, this.denominator);

  factory parse(String literal) {
    final parts = literal.toLowerCase().split('e');
    final decimal = parts.first.split('.');
    final fraction = decimal.length == 2 ? decimal.last : '';
    final exponent = parts.length == 2 ? int.tryParse(parts.last) : 0;
    if (exponent == null || exponent.abs() > 1000) {
      throw const FormatException('Exponent out of range');
    }
    final coefficient = BigInt.parse('${decimal.first}$fraction');
    final places = fraction.length - exponent;
    return places < 0
        ? ExactNumber(coefficient * _ten.pow(-places))
        : ExactNumber(coefficient, _ten.pow(places));
  }

  static final _two = BigInt.from(2);
  static final _five = BigInt.from(5);
  static final _ten = BigInt.from(10);
  static const _maxDisplayPlaces = 2048;
  static final zero = ExactNumber(BigInt.zero);
  static final one = ExactNumber(BigInt.one);
  static final hundred = ExactNumber(BigInt.from(100));

  final BigInt numerator;
  final BigInt denominator;

  bool get isInteger => denominator == BigInt.one;
  bool get isNegative => numerator.isNegative;

  ExactNumber operator -() => ExactNumber._(-numerator, denominator);

  ExactNumber operator +(ExactNumber other) => ExactNumber(
    numerator * other.denominator + other.numerator * denominator,
    denominator * other.denominator,
  );

  ExactNumber operator -(ExactNumber other) => this + -other;

  ExactNumber operator *(ExactNumber other) =>
      ExactNumber(numerator * other.numerator, denominator * other.denominator);

  ExactNumber operator /(ExactNumber other) =>
      ExactNumber(numerator * other.denominator, denominator * other.numerator);

  ExactNumber pow(int exponent) => exponent < 0
      ? ExactNumber(denominator.pow(-exponent), numerator.pow(-exponent))
      : ExactNumber._(numerator.pow(exponent), denominator.pow(exponent));

  ExactNumber abs() => isNegative ? -this : this;

  double toDouble() => double.parse(toDecimal(fractionDigits: 324));

  String toDisplay() {
    if (isInteger) return numerator.toString();
    final exactPlaces = _terminatingPlaces();
    final leadingZeros =
        denominator.toString().length - numerator.abs().toString().length;
    return toDecimal(
      fractionDigits:
          exactPlaces ?? (32 + leadingZeros).clamp(32, _maxDisplayPlaces),
    );
  }

  int? _terminatingPlaces() {
    var remainder = denominator;
    var twos = 0;
    var fives = 0;
    while (remainder.isEven && twos < _maxDisplayPlaces) {
      remainder ~/= _two;
      twos++;
    }
    while (remainder.remainder(_five) == BigInt.zero &&
        fives < _maxDisplayPlaces) {
      remainder ~/= _five;
      fives++;
    }
    return remainder == BigInt.one ? (twos > fives ? twos : fives) : null;
  }

  String toExpression() {
    if (isInteger) return numerator.toString();
    final decimal = toDisplay();
    final parsed = ExactNumber.parse(decimal);
    if (parsed.numerator == numerator && parsed.denominator == denominator) {
      return decimal;
    }
    return '($numerator/$denominator)';
  }

  String toDecimal({int fractionDigits = 32}) {
    final scale = _ten.pow(fractionDigits);
    final absolute = numerator.abs() * scale;
    final remainder = absolute.remainder(denominator);
    var rounded = absolute ~/ denominator;
    if (remainder * _two >= denominator) rounded += BigInt.one;
    final sign = isNegative && rounded != BigInt.zero ? '-' : '';
    if (fractionDigits == 0) return '$sign$rounded';
    final digits = rounded.toString().padLeft(fractionDigits + 1, '0');
    final split = digits.length - fractionDigits;
    final fraction = digits.substring(split).replaceFirst(RegExp(r'0+$'), '');
    return fraction.isEmpty
        ? '$sign${digits.substring(0, split)}'
        : '$sign${digits.substring(0, split)}.$fraction';
  }
}
