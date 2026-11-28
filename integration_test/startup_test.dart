import 'package:calculator/main_dev.dart' as app;
import 'package:flutter/widgets.dart' show Text, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('dev flavor launches directly into Calculator', (tester) async {
    await app.main();
    await tester.pumpAndSettle();

    expect(find.text('Calculator'), findsOneWidget);
    final result = find.byKey(const ValueKey('calculator-result'));
    expect(tester.widget<Text>(result).data, '0');
    for (final key in ['0', '.', '1', '+', '0', '.', '2', '=']) {
      final button = find.byKey(ValueKey('key-$key'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }
    expect(tester.widget<Text>(result).data, '0.3');
  });
}
