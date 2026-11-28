import 'dart:io';

import 'package:calculator/app/calculator_app.dart';
import 'package:calculator/features/tools/domain/everyday.dart';
import 'package:calculator/features/tools/domain/finance.dart';
import 'package:calculator/features/tools/domain/programmer.dart';
import 'package:calculator/features/tools/domain/voice_grammar.dart';
import 'package:calculator/features/tools/presentation/graph_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show NavigationDestination, Text, TextField, ValueKey;

void main() {
  test('SBI sample repayment schedule matches the published EMI', () {
    // SBI Sample Key Fact Statement: INR 20,000, 15% p.a., 24 months.
    // https://sbi.bank.in/documents/26274/57947458/7.%2BSample%2BKey%2BFact%2BStatement.pdf/4c5a14a9-2dc3-3a52-e131-f41ffb8d21fb
    final loan = amortize(20000, 15, 24);
    expect(loan.instalment.toStringAsFixed(2), '969.73');
    expect(loan.schedule.first.interest.toStringAsFixed(2), '250.00');
    expect(loan.schedule.first.principal.toStringAsFixed(2), '719.73');
    expect(loan.schedule.last.balance, 0);
    expect(loan.total, closeTo(loan.instalment * 24, 1e-8));
  });

  test('financial formulas cover zero rates and tax inclusion', () {
    expect(amortize(1200, 0, 12).instalment, 100);
    expect(() => amortize(1200, -1, 12), throwsFormatException);
    expect(gstTotal(1000, 18, inclusive: false), closeTo(1180, 1e-9));
    expect(gstTotal(1180, 18, inclusive: true), closeTo(1000, 1e-9));
    expect(simpleInterest(5000, 5, 2), 500);
    expect(depositMaturity(100000, 8, 1, 4), closeTo(108243.216, 1e-6));
    expect(periodicInvestment(1000, .01, 12), closeTo(12809.328, .001));
    expect(periodicInvestment(1000, 0, 12), 12000);
    expect(recurringDeposit(1000, 8, 12), closeTo(12529.326, .001));
  });

  test('calendar arithmetic handles leap day and reversed offsets', () {
    final birth = DateTime.utc(2000, 2, 29);
    expect(ageBetween(birth, DateTime.utc(2025, 2, 28)), (
      years: 25,
      months: 0,
      days: 0,
    ));
    expect(daysBetween(DateTime(2024, 2, 28), DateTime(2024, 3)), 2);
    expect(addDays(DateTime(2024, 3), -1), DateTime.utc(2024, 2, 29));
    expect(() => ageBetween(DateTime(2025), birth), throwsFormatException);
    expect(bodyMassIndex(70, 1.75), closeTo(22.857142857, 1e-9));
    expect(percentChange(-10, -5), 50);
    expect(() => percentChange(0, 5), throwsFormatException);
  });

  test('programmer conversion supports signed values and bitwise bounds', () {
    final a = parseInteger('FF', 16);
    final b = parseInteger('77', 8);
    expect(a.toRadixString(2), '11111111');
    expect(bitwise(BitOperation.and, a, b), BigInt.from(63));
    expect(bitwise(BitOperation.or, a, b), a);
    expect(bitwise(BitOperation.xor, a, b), BigInt.from(192));
    expect(bitwise(BitOperation.not, a, b), BigInt.from(-256));
    expect(bitwise(BitOperation.shiftLeft, b, BigInt.one), BigInt.from(126));
    expect(bitwise(BitOperation.shiftRight, b, BigInt.one), BigInt.from(31));
    expect(
      () => bitwise(BitOperation.shiftLeft, b, -BigInt.one),
      throwsFormatException,
    );
    expect(() => parseInteger('19', 8), throwsFormatException);
  });

  test('plot uses the calculator parser, radians and discontinuities', () {
    expect(graphValue('x^2-4', -3), 5);
    expect(graphValue('sin(x)', 1.5707963267948966), closeTo(1, 1e-12));
    expect(graphValue('1/x', 0), isNull);
    expect(graphValue('foo(x)', 0), isNull);
  });

  test('voice grammars normalize arithmetic, percent and unit conversions', () {
    JsonVoiceGrammar grammar(String locale) => JsonVoiceGrammar(
      File('assets/voice/grammars/$locale.json').readAsStringSync(),
    );

    expect(
      (grammar('en').parse('twenty five divided by five')! as SpokenExpression)
          .expression,
      '25/5',
    );
    expect(
      (grammar('en').parse('ten percent of fifty')! as SpokenExpression)
          .expression,
      '(10)%*(50)',
    );
    expect(
      (grammar('en').parse('two point five plus one')! as SpokenExpression)
          .expression,
      '2.5+1',
    );
    final hindi =
        grammar('hi').parse('ढाई सौ लीटर को गैलन में')! as SpokenConversion;
    expect((hindi.amount, hindi.from, hindi.to), ('250', 'L', 'US gal'));
    expect(
      (grammar('hi').parse('१२ गुणा दो')! as SpokenExpression).expression,
      '12*2',
    );
    final mixed =
        grammar('hinglish').parse('ek sau meter ko kilometer mein')!
            as SpokenConversion;
    expect((mixed.amount, mixed.from, mixed.to), ('100', 'm', 'km'));
    expect(grammar('en').parse('unrelated words'), isNull);
  });
  testWidgets(
    'opens tools and solves only after confirming typed camera input',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: CalculatorApp()));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(NavigationDestination, 'Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camera math'));
      await tester.pumpAndSettle();
      expect(find.text('Take photo'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '0.1 + 0.2=');
      await tester.pumpAndSettle();
      expect(find.text('Confirm input'), findsOneWidget);
      await tester.tap(find.text('Confirm input'));
      await tester.pumpAndSettle();

      final display = tester.widget<Text>(
        find.byKey(const ValueKey('calculator-result')),
      );
      expect(display.data, '0.3');
    },
  );
}
