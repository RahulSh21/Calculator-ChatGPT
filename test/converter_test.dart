import 'dart:io';

import 'package:calculator/app/calculator_app.dart';
import 'package:calculator/features/calculator/data/calculator_preferences.dart';
import 'package:calculator/features/calculator/domain/exact_number.dart';
import 'package:calculator/features/converter/data/converter_catalog.dart';
import 'package:calculator/features/converter/data/exchange_rates.dart';
import 'package:calculator/features/converter/domain/unit_catalog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show NavigationDestination, SelectableText, TextField, ValueKey;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final catalog = UnitCatalog.decode(
    File('assets/units/units.json').readAsStringSync(),
  );

  group('conversion factors', () {
    // Base value equivalent to one named unit in catalog order.
    final standards = <String, List<String>>{
      'length': [
        '1',
        '1000',
        '.01',
        '.001',
        '.000001',
        '.0254',
        '.3048',
        '.9144',
        '1609.344',
        '1852',
      ],
      'area': [
        '1',
        '1000000',
        '.0001',
        '10000',
        '4046.8564224',
        '.09290304',
        '.00064516',
        '.83612736',
      ],
      'volume': [
        '1',
        '.001',
        '1000',
        '3.785411784',
        '4.54609',
        '.946352946',
        '.0295735295625',
        '.0284130625',
        '.2365882365',
      ],
      'weight': [
        '1',
        '.001',
        '.000001',
        '1000',
        '.45359237',
        '.028349523125',
        '6.35029318',
      ],
      'temperature': ['1', '-155/9', '-272.15'],
      'speed': ['1', '5/18', '.44704', '1852/3600', '.3048'],
      'time': ['1', '.001', '60', '3600', '86400', '604800'],
      'data': [
        '1',
        '1/8',
        '1000',
        '1000000',
        '1000000000',
        '1000000000000',
        '1024',
        '1048576',
        '1073741824',
        '1099511627776',
      ],
      'pressure': [
        '1',
        '100',
        '1000',
        '1000000',
        '100000',
        '101325',
        '101325/760',
        '6894.75729316836',
      ],
      'energy': [
        '1',
        '1000',
        '4.184',
        '4184',
        '3600',
        '3600000',
        '1.602176634e-19',
      ],
      'power': ['1', '1000', '1000000', '745.69987158227022', '735.49875'],
      'fuelEconomy': [
        '1',
        '100',
        '235.2145833333333333333333333',
        '282.480936331822',
      ],
      'angle': ['1', '57.29577951308232087679815', '.9', '360'],
    };

    test('all categories have reference factors', () {
      expect(
        catalog.categories.map((c) => c.id),
        unorderedEquals(standards.keys),
      );
      expect(catalog.currencies, containsAll(['USD', 'EUR', 'INR']));
    });

    for (final category in catalog.categories) {
      test(category.id, () {
        final base = category.units.first;
        final references = standards[category.id]!;
        expect(category.units, hasLength(references.length));
        for (final (index, unit) in category.units.indexed) {
          final expected = parseFactor(references[index]);
          final actual = unit.convertTo(ExactNumber.one, base);
          expect(
            actual.toDouble(),
            closeTo(expected.toDouble(), expected.toDouble().abs() * 1e-12),
            reason: unit.id,
          );

          final quantity = ExactNumber.parse('123.125');
          final back = base.convertTo(unit.convertTo(quantity, base), unit);
          expect(back.toDisplay(), quantity.toDisplay(), reason: unit.id);
        }
      });
    }

    test('supports exact offset and reciprocal conversions', () {
      final temperature = catalog.categories.firstWhere(
        (c) => c.id == 'temperature',
      );
      final fuel = catalog.categories.firstWhere((c) => c.id == 'fuelEconomy');
      final [celsius, fahrenheit, kelvin] = temperature.units;
      expect(
        fahrenheit.convertTo(ExactNumber.parse('32'), celsius).toDisplay(),
        '0',
      );
      expect(
        celsius.convertTo(ExactNumber.parse('100'), fahrenheit).toDisplay(),
        '212',
      );
      expect(
        kelvin.convertTo(ExactNumber.parse('273.15'), celsius).toDisplay(),
        '0',
      );
      expect(
        fuel.units[1]
            .convertTo(ExactNumber.parse('20'), fuel.units.first)
            .toDisplay(),
        '5',
      );
      expect(
        () => fuel.units.first.convertTo(ExactNumber.zero, fuel.units[1]),
        throwsFormatException,
      );
    });
  });

  test(
    'parses signed decimals and exponent input and formats tiny results',
    () {
      expect(parseAmount(' -.5e-2 ')?.toDisplay(), '-0.005');
      expect(parseAmount('1e'), isNull);
      expect(parseAmount('1e1001'), isNull);
      expect(parseAmount('1 + 2'), isNull);
      expect(
        formatConversion(ExactNumber.parse('1.602176634e-19')),
        '1.602176634e-19',
      );
      expect(formatConversion(ExactNumber.parse('-2.5e-17')), '-2.5e-17');
      expect(formatConversion(ExactNumber.zero), '0');
    },
  );

  test('keeps the valid cached rate after a failed refresh', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final pair = ratePair('USD', 'INR');
    final online = ExchangeRates(
      prefs,
      request: (uri) async {
        expect(uri.toString(), 'https://api.frankfurter.dev/v2/rate/INR/USD');
        return '{"base":"INR","quote":"USD","date":"2026-11-27","rate":0.0125}';
      },
    );

    expect(online.cached(pair), isNull);
    final rate = await online.refresh(pair);
    expect(rate.date, '2026-11-27');
    expect(
      convertCurrency(ExactNumber.one, 'USD', pair, rate).toDisplay(),
      '80',
    );
    expect(
      convertCurrency(ExactNumber.parse('80'), 'INR', pair, rate).toDisplay(),
      '1',
    );
    expect(ratePair('INR', 'USD'), pair);

    final offline = ExchangeRates(
      prefs,
      request: (_) async => throw const SocketException('offline'),
    );
    await expectLater(offline.refresh(pair), throwsA(isA<SocketException>()));
    expect(offline.cached(pair)?.value.toDisplay(), '0.0125');
    expect(offline.cached(pair)?.date, rate.date);

    final invalid = ExchangeRates(prefs, request: (_) async => '{"rate":0}');
    await expectLater(invalid.refresh(pair), throwsFormatException);
    expect(invalid.cached(pair)?.value.toDisplay(), '0.0125');
  });
  testWidgets('converts while typing, swaps units and restores favourites', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          calculatorPreferencesProvider.overrideWithValue(prefs),
          unitCatalogProvider.overrideWith((ref) async => catalog),
        ],
        child: const CalculatorApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Converter'));
    await tester.pumpAndSettle();

    String displayed() => tester
        .widget<SelectableText>(find.byKey(const ValueKey('conversion-result')))
        .data!;
    expect(displayed(), '0.001');

    await tester.enterText(find.byType(TextField), '2500');
    await tester.pumpAndSettle();
    expect(displayed(), '2.5');

    await tester.tap(find.byTooltip('Swap units'));
    await tester.pumpAndSettle();
    expect(displayed(), '2,500,000');

    await tester.tap(find.byTooltip('Add favourite'));
    await tester.pumpAndSettle();
    expect(find.text('km → m'), findsOneWidget);
    expect(prefs.getStringList('converter.favourites'), ['length|km|m']);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Calc'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Converter'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('km → m'));
    await tester.tap(find.text('km → m'));
    await tester.pumpAndSettle();
    expect(displayed(), '1,000');
  });
}
