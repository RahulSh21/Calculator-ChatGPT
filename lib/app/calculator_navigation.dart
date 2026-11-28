import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

enum CalculatorSection {
  calculator('/'),
  converter('/converter'),
  tools('/tools');

  new(this.path);

  final String path;
}

class CalculatorNavigation extends StatelessWidget {
  const new(this.active, {super.key});

  final CalculatorSection active;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return NavigationBar(
      height: 64,
      selectedIndex: active.index,
      onDestinationSelected: (index) {
        if (index != active.index) {
          context.go(CalculatorSection.values[index].path);
        }
      },
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.calculate_outlined),
          label: l.calculatorTab,
        ),
        NavigationDestination(
          icon: const Icon(Icons.swap_horiz),
          label: l.converter,
          tooltip: l.converter,
        ),
        NavigationDestination(
          icon: const Icon(Icons.apps),
          label: l.tools,
          tooltip: l.tools,
        ),
      ],
    );
  }
}
