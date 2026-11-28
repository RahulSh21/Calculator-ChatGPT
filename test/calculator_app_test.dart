import 'dart:ui';

import 'package:calculator/app/calculator_app.dart';
import 'package:calculator/features/calculator/data/calculator_preferences.dart';
import 'package:calculator/features/calculator/presentation/calculator_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Text, ValueKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Dismissible;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('opens the calculator shell', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CalculatorApp()));
    await tester.pumpAndSettle();

    expect(find.text('Calculator'), findsOneWidget);
    expect(find.byKey(const ValueKey('calculator-result')), findsOneWidget);
  });

  testWidgets('uses Hindi when the device requests it', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('hi')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(const ProviderScope(child: CalculatorApp()));
    await tester.pumpAndSettle();

    expect(find.text('कैलकुलेटर'), findsOneWidget);
  });

  testWidgets('evaluates keypad input and previews exact decimals', (
    tester,
  ) async {
    await mount(tester);
    await press(tester, ['0', '.', '1', '+', '0', '.', '2']);
    expect(result(tester), '0.3');
    await press(tester, ['=', '×', '1', '0', '=']);
    expect(result(tester), '3');
    await press(tester, ['AC', '1', '2', '3', 'C']);
    expect(result(tester), '0');
    await press(tester, ['5', '−', '8', '±']);
    expect(result(tester), '13');
    await tester.tap(find.byTooltip('Backspace'));
    await tester.pump();
    await press(tester, ['=']);
    expect(result(tester), 'Invalid expression');
    await press(tester, ['AC', '8', '+', '±', '5']);
    expect(result(tester), '3');
    await press(tester, ['C', '4']);
    expect(result(tester), '12');
  });

  testWidgets('scientific keys are available in landscape', (tester) async {
    await mount(tester, size: const Size(844, 390));
    await press(tester, ['sin', '3', '0', ')', '=']);
    expect(result(tester), '0.5');
    await press(tester, ['M+', 'AC', 'MR']);
    expect(result(tester), '0.5');
    await press(tester, ['M−', 'AC', 'MR']);
    expect(result(tester), '0');
    await press(tester, ['MC', 'DEG']);
    expect(find.byKey(const ValueKey('key-RAD')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scientific toggle and settings persist locally', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await mount(tester, preferences: prefs);
    await tester.tap(find.byTooltip('Scientific keypad'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('key-sin')), findsOneWidget);
    await tester.tap(find.byTooltip('Basic keypad'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();
    expect(prefs.getString('calculator.theme'), 'dark');
    await tester.tap(find.text('International · 100,000'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indian · 1,00,000').last);
    await tester.pumpAndSettle();
    expect(prefs.getString('calculator.grouping'), 'indian');
    await tester.tapAt(const Offset(10, 100));
    await tester.pumpAndSettle();
    await press(tester, ['1', '0', '0', '0', '0', '0', '=']);
    expect(result(tester), '1,00,000');
  });

  testWidgets('pastes and copies and reuses or deletes saved history', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') return {'text': '1,00,000'};
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await mount(tester, preferences: prefs);
    await tester.tap(find.byTooltip('Paste expression'));
    await tester.pumpAndSettle();
    expect(result(tester), '100,000');
    await press(tester, ['=', '+', '5', '=']);
    await tester.tap(find.byTooltip('Copy result'));
    await tester.pump();
    expect(copied, '100005');
    expect(prefs.getStringList('calculator.history'), hasLength(2));

    await tester.tap(find.byTooltip('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('100,000').first);
    await tester.pumpAndSettle();
    expect(result(tester), '100,000');
    await tester.tap(find.byTooltip('History'));
    await tester.pumpAndSettle();
    final row = find.widgetWithText(Dismissible, '100,005');
    await tester.ensureVisible(row);
    await tester.dragFrom(
      tester.getCenter(
        find.descendant(of: row, matching: find.text('100,005')),
      ),
      const Offset(-380, 0),
    );
    await tester.pumpAndSettle();
    expect(prefs.getStringList('calculator.history'), hasLength(1));
    await tester.tap(find.byTooltip('Clear history'));
    await tester.pumpAndSettle();
    expect(find.text('No calculations yet'), findsOneWidget);
    expect(prefs.getStringList('calculator.history'), isEmpty);
  });

  testWidgets('the configured vault key emits only inactive hook calls', (
    tester,
  ) async {
    final events = <String?>[];
    await mount(tester, vaultKey: '+', onVaultEvent: events.add);
    await tester.longPress(find.byKey(const ValueKey('key-+')));
    await tester.pump();
    await press(tester, ['1', '2', '3', '4', '+', '1', '=']);
    expect(events, [null, '1234']);
    expect(result(tester), '1,235');
    expect(find.text('Calculator'), findsOneWidget);
  });
}

Future<void> mount(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  SharedPreferences? preferences,
  String? vaultKey,
  void Function(String?)? onVaultEvent,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (preferences != null)
          calculatorPreferencesProvider.overrideWithValue(preferences),
        if (vaultKey != null) vaultKeyProvider.overrideWithValue(vaultKey),
        if (onVaultEvent != null)
          vaultEntryHookProvider.overrideWithValue(onVaultEvent),
      ],
      child: const CalculatorApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, List<String> keys) async {
  for (final key in keys) {
    final finder = find.byKey(ValueKey('key-$key'));
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pump();
  }
}

String result(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('calculator-result'))).data!;
