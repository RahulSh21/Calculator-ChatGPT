import 'dart:math' as math;

import 'package:calculator/features/calculator/domain/exact_number.dart';

enum AngleUnit { degrees, radians }

/// Pratt parser for literals, constants, prefix signs, functions and operators.
class CalculatorEngine {
  const new();

  ExactNumber evaluate(
    String expression, {
    AngleUnit angle = AngleUnit.degrees,
    ExactNumber? variable,
  }) {
    if (expression.length > 512) {
      throw const FormatException('Expression too long');
    }
    return _Parser(expression, angle, variable).parse();
  }
}

class _Parser {
  new(String source, this.angle, this.variable)
    : source = source
          .replaceAll('−', '-')
          .replaceAll('×', '*')
          .replaceAll('÷', '/');

  static final _number = RegExp(
    r'(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[Ee][+-]?[0-9]+)?',
  );
  static final _identifier = RegExp('[a-z]+|π|√');
  static final _integerLimit = BigInt.from(1000);
  static const _precedence = {
    '+': 10,
    '-': 10,
    '*': 20,
    '/': 20,
    '^': 30,
    '%': 40,
    '!': 40,
  };

  final String source;
  final AngleUnit angle;
  final ExactNumber? variable;
  int position = 0;

  static final _whitespace = RegExp(r'\s+');

  String get current {
    position = _whitespace.matchAsPrefix(source, position)?.end ?? position;
    return position < source.length ? source[position] : '';
  }

  ExactNumber parse() {
    final value = expression();
    if (current.isNotEmpty) throw const FormatException('Unexpected input');
    return value;
  }

  ExactNumber expression([int minPrecedence = 0]) {
    var value = prefix();
    while (true) {
      final operator = current;
      final precedence = _precedence[operator] ?? -1;
      if (precedence < minPrecedence) return value;
      position++;
      value = switch (operator) {
        '%' => value / ExactNumber.hundred,
        '!' => factorial(value),
        '^' => power(value, expression(precedence)),
        '+' => value + expression(precedence + 1),
        '-' => value - expression(precedence + 1),
        '*' => value * expression(precedence + 1),
        _ => value / expression(precedence + 1),
      };
      if (value.numerator.bitLength > 65536 ||
          value.denominator.bitLength > 65536) {
        throw const FormatException('Result too large');
      }
    }
  }

  ExactNumber prefix() {
    switch (current) {
      case '+':
        position++;
        return expression(25);
      case '-':
        position++;
        return -expression(25);
      case '(':
        position++;
        final value = expression();
        expectClose();
        return value;
    }

    final number = _number.matchAsPrefix(source, position);
    if (number != null) {
      position = number.end;
      return ExactNumber.parse(number.group(0)!);
    }

    final identifier = _identifier.matchAsPrefix(source, position);
    if (identifier == null) throw const FormatException('Expected an operand');
    position = identifier.end;
    final name = identifier.group(0)!;
    if (name == 'π' || name == 'pi') return approximate(math.pi);
    if (name == 'e') return approximate(math.e);
    if (name == 'x' && variable != null) return variable!;
    if (current != '(') {
      throw const FormatException('Expected an opening parenthesis');
    }
    position++;
    final argument = expression();
    expectClose();
    return function(name, argument);
  }

  void expectClose() {
    if (current != ')') {
      throw const FormatException('Expected a closing parenthesis');
    }
    position++;
  }

  ExactNumber factorial(ExactNumber value) {
    if (!value.isInteger ||
        value.isNegative ||
        value.numerator > _integerLimit) {
      throw const FormatException('Factorial needs an integer from 0 to 1000');
    }
    var result = BigInt.one;
    for (var n = value.numerator.toInt(); n > 1; n--) {
      result *= BigInt.from(n);
    }
    return ExactNumber(result);
  }

  ExactNumber power(ExactNumber value, ExactNumber exponent) {
    if (!exponent.isInteger) {
      return approximate(
        math.pow(value.toDouble(), exponent.toDouble()).toDouble(),
      );
    }
    if (exponent.numerator.abs() > _integerLimit) {
      throw const FormatException('Power out of range');
    }
    final integer = exponent.numerator.toInt();
    if (math.max(value.numerator.bitLength, value.denominator.bitLength) *
            integer.abs() >
        65536) {
      throw const FormatException('Result too large');
    }
    return value.pow(integer);
  }

  ExactNumber function(String name, ExactNumber argument) {
    if (name == 'abs') return argument.abs();
    if (name == 'inv') return ExactNumber.one / argument;
    final x = argument.toDouble();
    final radians = angle == AngleUnit.degrees ? x * math.pi / 180 : x;
    final angleScale = angle == AngleUnit.degrees ? 180 / math.pi : 1;
    final result = switch (name) {
      'sin' when angle == AngleUnit.degrees && x % 180 == 0 => 0.0,
      'sin' => math.sin(radians),
      'cos' when angle == AngleUnit.degrees && x.abs() % 180 == 90 => 0.0,
      'cos' => math.cos(radians),
      'tan' when math.cos(radians).abs() < 1e-15 => double.nan,
      'tan' => math.tan(radians),
      'asin' => math.asin(x) * angleScale,
      'acos' => math.acos(x) * angleScale,
      'atan' => math.atan(x) * angleScale,
      'sinh' => (math.exp(x) - math.exp(-x)) / 2,
      'cosh' => (math.exp(x) + math.exp(-x)) / 2,
      'tanh' => 2 / (1 + math.exp(-2 * x)) - 1,
      'log' => math.log(x) / math.ln10,
      'ln' => math.log(x),
      'sqrt' || '√' => math.sqrt(x),
      'cbrt' => x.sign * math.pow(x.abs(), 1 / 3).toDouble(),
      _ => throw const FormatException('Unknown function'),
    };
    return approximate(result);
  }

  ExactNumber approximate(double value) {
    if (!value.isFinite) throw const FormatException('Undefined result');
    // A scientific result is limited by double precision.
    return ExactNumber.parse(value.toStringAsPrecision(15));
  }
}
