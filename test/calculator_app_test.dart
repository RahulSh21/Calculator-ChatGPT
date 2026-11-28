import 'dart:ui';

import 'package:calculator/app/calculator_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('opens the calculator shell', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CalculatorApp()));
    await tester.pumpAndSettle();

    expect(find.text('Calculator'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('uses Hindi when the device requests it', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('hi')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(const ProviderScope(child: CalculatorApp()));
    await tester.pumpAndSettle();

    expect(find.text('कैलकुलेटर'), findsOneWidget);
  });
}
