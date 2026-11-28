import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class CalculatorPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.calculatorTitle),
      ),
      body: const SafeArea(
        child: Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('0', style: TextStyle(fontSize: 48)),
          ),
        ),
      ),
    );
  }
}
