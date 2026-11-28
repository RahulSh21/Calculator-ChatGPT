import 'package:calculator/features/calculator/domain/number_format.dart';
import 'package:calculator/features/calculator/presentation/calculator_controller.dart';
import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showCalculatorHistory(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => const FractionallySizedBox(
        heightFactor: 0.75,
        child: _HistorySheet(),
      ),
    );

Future<void> showCalculatorSettings(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => const _SettingsSheet(),
    );

class _HistorySheet extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(calculatorProvider);
    final controller = ref.read(calculatorProvider.notifier);
    final l10n = AppLocalizations.of(context)!;

    return SafeArea(
      top: false,
      child: Column(
        children: [
          ListTile(
            title: Text(
              l10n.history,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            trailing: IconButton(
              tooltip: l10n.clearHistory,
              onPressed: view.history.isEmpty ? null : controller.clearHistory,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
          ),
          Expanded(
            child: view.history.isEmpty
                ? Center(child: Text(l10n.historyEmpty))
                : ListView.builder(
                    itemCount: view.history.length,
                    itemBuilder: (context, index) {
                      final entry = view.history[index];
                      return Dismissible(
                        key: ObjectKey(entry),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Theme.of(context).colorScheme.errorContainer,
                          alignment: AlignmentDirectional.centerEnd,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: const Icon(Icons.delete_outline),
                        ),
                        onDismissed: (_) => controller.deleteHistory(entry),
                        child: ListTile(
                          title: Text(
                            groupDecimal(entry.result, view.grouping),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            entry.expression,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            tooltip: l10n.delete,
                            onPressed: () => controller.deleteHistory(entry),
                            icon: const Icon(Icons.close),
                          ),
                          onTap: () {
                            controller.recall(entry);
                            Navigator.of(context).pop();
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSheet extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(calculatorProvider);
    final controller = ref.read(calculatorProvider.notifier);
    final l10n = AppLocalizations.of(context)!;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.settings, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(l10n.theme),
            const SizedBox(height: 6),
            DropdownButton<ThemeMode>(
              value: view.themeMode,
              isExpanded: true,
              items: [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text(l10n.themeSystem),
                ),
                DropdownMenuItem(
                  value: ThemeMode.light,
                  child: Text(l10n.themeLight),
                ),
                DropdownMenuItem(
                  value: ThemeMode.dark,
                  child: Text(l10n.themeDark),
                ),
              ],
              onChanged: (value) {
                if (value != null) controller.setTheme(value);
              },
            ),
            const SizedBox(height: 12),
            Text(l10n.numberFormat),
            const SizedBox(height: 6),
            DropdownButton<DigitGrouping>(
              value: view.grouping,
              isExpanded: true,
              items: [
                DropdownMenuItem(
                  value: DigitGrouping.international,
                  child: Text(l10n.formatInternational),
                ),
                DropdownMenuItem(
                  value: DigitGrouping.indian,
                  child: Text(l10n.formatIndian),
                ),
              ],
              onChanged: (value) {
                if (value != null) controller.setGrouping(value);
              },
            ),
          ],
        ),
      ),
    );
  }
}
