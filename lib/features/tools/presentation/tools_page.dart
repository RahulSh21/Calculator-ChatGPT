import 'package:calculator/app/calculator_navigation.dart';
import 'package:calculator/features/calculator/presentation/calculator_controller.dart';
import 'package:calculator/features/converter/data/converter_catalog.dart';
import 'package:calculator/features/tools/domain/voice_grammar.dart';
import 'package:calculator/features/tools/presentation/capture_math_page.dart';
import 'package:calculator/features/tools/presentation/date_tools_page.dart';
import 'package:calculator/features/tools/presentation/graph_page.dart';
import 'package:calculator/features/tools/presentation/numeric_tools_page.dart';
import 'package:calculator/features/tools/presentation/programmer_page.dart';
import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ToolsPage extends ConsumerWidget {
  const new({super.key});

  Future<void> _capture(
    BuildContext context,
    WidgetRef ref, {
    required bool voice,
  }) async {
    final command = await Navigator.of(context).push<VoiceCommand>(
      MaterialPageRoute(builder: (_) => CaptureMathPage(voice: voice)),
    );
    if (!context.mounted || command == null) return;
    switch (command) {
      case SpokenExpression(:final expression):
        ref.read(calculatorProvider.notifier)
          ..paste(expression)
          ..submit();
        context.pop();
      case SpokenConversion(:final amount, :final from, :final to):
        final catalog = await ref.read(unitCatalogProvider.future);
        if (!context.mounted) return;
        final supported =
            catalog.categories.any(
              (category) =>
                  category.units.any((unit) => unit.id == from) &&
                  category.units.any((unit) => unit.id == to),
            ) ||
            (catalog.currencies.contains(from) &&
                catalog.currencies.contains(to));
        if (!supported) {
          final l10n = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l10n.undefinedConversion)));
          return;
        }
        context.pushReplacement(
          Uri(
            path: '/converter',
            queryParameters: {'amount': amount, 'from': from, 'to': to},
          ).toString(),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tools = [
      (
        l10n.financial,
        Icons.account_balance_outlined,
        const NumericToolsPage(financial: true),
      ),
      (l10n.everyday, Icons.event_outlined, const DateToolsPage()),
      (l10n.programmer, Icons.memory, const ProgrammerPage()),
      (l10n.graphing, Icons.show_chart, const GraphPage()),
    ];
    return Scaffold(
      bottomNavigationBar: const CalculatorNavigation(CalculatorSection.tools),
      appBar: AppBar(title: Text(l10n.tools)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text(l10n.cameraMath),
                onTap: () => _capture(context, ref, voice: false),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.mic_outlined),
                title: Text(l10n.voiceInput),
                onTap: () => _capture(context, ref, voice: true),
              ),
            ),
            for (final (title, icon, page) in tools)
              Card(
                child: ListTile(
                  leading: Icon(icon),
                  title: Text(title),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.of(context)
                        .push<void>(MaterialPageRoute(builder: (_) => page));
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
