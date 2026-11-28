import 'dart:math' as math;

import 'package:calculator/features/calculator/domain/calculator_engine.dart';
import 'package:calculator/features/calculator/domain/exact_number.dart';
import 'package:calculator/features/calculator/domain/number_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = CalculatorEngine();

  group('exact arithmetic', () {
    const examples = {
      '0.1+0.2': '0.3',
      '0.0000000000000000000000000000000000001*3':
          '0.0000000000000000000000000000000000003',
      '1+0.0000000000000000000000000000000000001':
          '1.0000000000000000000000000000000000001',
      '999999999999999999999999999999999999+1':
          '1000000000000000000000000000000000000',
      '2 + 3 × 4': '14',
      '(2+3)×4': '20',
      '5−9': '-4',
      '8÷4÷2': '1',
      '(-1)/(-3)*3': '1',
      '1/3*3': '1',
      '+9': '9',
      '-2^2': '-4',
      '(-2)^2': '4',
      '2^3^2': '512',
      '2^-3': '0.125',
      '0^0': '1',
      '50%×200': '100',
      '5!': '120',
      '0!': '1',
      '.5+5.': '5.5',
      '3.5E-4+2e+1': '20.00035',
      'abs(-.7)': '0.7',
      'abs(.7)': '0.7',
      'inv(8)': '0.125',
    };
    for (final MapEntry(:key, :value) in examples.entries) {
      test(key, () => expect(engine.evaluate(key).toDisplay(), value));
    }

    test('rounds displayed repeating fractions and keeps an exact literal', () {
      final third = engine.evaluate('1/3');
      expect(third.toDisplay(), '0.33333333333333333333333333333333');
      expect(third.toExpression(), '(1/3)');
      expect(engine.evaluate('0.5').toExpression(), '0.5');
      expect(engine.evaluate('100').toExpression(), '100');
      expect(engine.evaluate('-1/6').toDecimal(fractionDigits: 2), '-0.17');
      expect(engine.evaluate('2.5').toDecimal(fractionDigits: 0), '3');
      expect(engine.evaluate('-0.001').toDecimal(fractionDigits: 2), '0');
    });
  });

  group('scientific operations', () {
    final examples = <String, double>{
      'sin(30)': 0.5,
      'sin(180)': 0,
      'cos(60)': 0.5,
      'cos(-90)': 0,
      'tan(45)': 1,
      'asin(0.5)': 30,
      'acos(0.5)': 60,
      'atan(1)': 45,
      'sinh(0)': 0,
      'cosh(0)': 1,
      'tanh(0)': 0,
      'log(100)': 2,
      'ln(e)': 1,
      'sqrt(81)': 9,
      '√(81)': 9,
      'cbrt(-8)': -2,
      '4^0.5': 2,
      'π': math.pi,
      'pi': math.pi,
    };
    for (final MapEntry(:key, :value) in examples.entries) {
      test(
        key,
        () => expect(engine.evaluate(key).toDouble(), closeTo(value, 1e-12)),
      );
    }

    test('radian mode for direct and inverse trig', () {
      expect(
        engine.evaluate('sin(π/2)', angle: AngleUnit.radians).toDouble(),
        closeTo(1, 1e-12),
      );
      expect(
        engine.evaluate('atan(1)', angle: AngleUnit.radians).toDouble(),
        closeTo(math.pi / 4, 1e-12),
      );
    });
  });

  group('invalid or unbounded expressions', () {
    final examples = [
      '',
      '.',
      '1+',
      '1 2',
      '(1+2',
      '1+2)',
      '1/0',
      '0^-1',
      'inv(0)',
      'sqrt(-1)',
      'ln(0)',
      'asin(2)',
      'tan(90)',
      '(-2)^.5',
      '2.5!',
      '(-1)!',
      '1001!',
      '2^1001',
      '2^-1001',
      '(1E1000)^1000',
      '1E1001',
      '1foo',
      'sin2',
      'unknown(1)',
      '1+@',
      '1' * 513,
      '${'1E1000*' * 20}1E1000',
    ];
    for (final expression in examples) {
      test(
        expression.length > 25
            ? 'rejects ${expression.length}-character input'
            : 'rejects "$expression"',
        () {
          expect(() => engine.evaluate(expression), throwsFormatException);
        },
      );
    }
    test('guards invalid exponents in direct number parsing', () {
      expect(() => ExactNumber.parse('1e-'), throwsFormatException);
    });
  });

  test('groups integer digits without modifying the fractional part', () {
    expect(
      groupDecimal('12345678.125', DigitGrouping.indian),
      '1,23,45,678.125',
    );
    expect(
      groupDecimal('-12345678.125', DigitGrouping.international),
      '-12,345,678.125',
    );
    expect(groupDecimal('102', DigitGrouping.indian), '102');
  });
}
