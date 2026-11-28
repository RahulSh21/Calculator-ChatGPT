import 'dart:async';

import 'package:calculator/features/calculator/domain/calculator_engine.dart';
import 'package:calculator/features/calculator/domain/number_format.dart';
import 'package:calculator/features/calculator/presentation/calculator_controller.dart';
import 'package:calculator/features/calculator/presentation/calculator_panels.dart';
import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class CalculatorPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(calculatorProvider);
    final controller = ref.read(calculatorProvider.notifier);
    final l10n = AppLocalizations.of(context)!;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final showScientific = landscape || view.scientific;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(l10n.calculatorTitle),
        actions: [
          IconButton(
            onPressed: () => unawaited(context.push<void>('/converter')),
            tooltip: l10n.converter,
            icon: const Icon(Icons.swap_horiz),
          ),
          if (!landscape)
            IconButton(
              onPressed: controller.toggleScientific,
              isSelected: view.scientific,
              tooltip: view.scientific ? l10n.basic : l10n.scientific,
              icon: const Icon(Icons.functions),
            ),
          IconButton(
            onPressed: () => unawaited(showCalculatorHistory(context)),
            tooltip: l10n.history,
            icon: const Icon(Icons.history),
          ),
          IconButton(
            onPressed: () => unawaited(showCalculatorSettings(context)),
            tooltip: l10n.settings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = landscape && constraints.maxWidth >= 640;
            final basic = _basicKeys(context, controller);
            final science = _scientificKeys(context, view, controller);
            final keypadRows = wide ? 6 : (showScientific ? 11 : 5);
            final available = constraints.maxHeight - (wide ? 12 : 148);
            final rowHeight = (available / keypadRows).clamp(
              48.0,
              wide ? 66.0 : (showScientific ? 62.0 : 90.0),
            );
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 1000 : 520),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _Display(view: view, compact: true),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: _Keypad(rows: science, height: rowHeight),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: _Keypad(rows: basic, height: rowHeight),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            _Display(view: view, compact: false),
                            const SizedBox(height: 12),
                            if (showScientific)
                              _Keypad(rows: science, height: rowHeight),
                            _Keypad(rows: basic, height: rowHeight),
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<List<_Key>> _basicKeys(
    BuildContext context,
    CalculatorController controller,
  ) {
    final l10n = AppLocalizations.of(context)!;
    _Key operator(String label, String token, String semantic) => _Key(
      label,
      () => controller.append(token, label: label),
      semantic: semantic,
      kind: _KeyKind.operation,
      longPress: () => controller.longPress(label),
    );
    return [
      [
        _Key(
          'AC',
          controller.clear,
          semantic: l10n.clearAll,
          kind: _KeyKind.utility,
        ),
        _Key(
          'C',
          controller.clearEntry,
          semantic: l10n.clearEntry,
          kind: _KeyKind.utility,
        ),
        operator('%', '%', '%'),
        operator('÷', '/', l10n.divide),
      ],
      [
        for (final n in ['7', '8', '9']) _Key(n, () => controller.append(n)),
        operator('×', '*', l10n.multiply),
      ],
      [
        for (final n in ['4', '5', '6']) _Key(n, () => controller.append(n)),
        operator('−', '-', l10n.subtract),
      ],
      [
        for (final n in ['1', '2', '3']) _Key(n, () => controller.append(n)),
        operator('+', '+', l10n.add),
      ],
      [
        _Key('±', controller.negate, semantic: l10n.changeSign),
        _Key('0', () => controller.append('0')),
        _Key('.', () => controller.append('.')),
        _Key(
          '=',
          () {
            controller
              ..appendVaultEvent('=')
              ..submit();
          },
          semantic: l10n.equals,
          kind: _KeyKind.equal,
          longPress: () => controller.longPress('='),
        ),
      ],
    ];
  }

  List<List<_Key>> _scientificKeys(
    BuildContext context,
    CalculatorView view,
    CalculatorController controller,
  ) {
    final l10n = AppLocalizations.of(context)!;
    _Key token(String label, [String? value]) => _Key(
      label,
      () => controller.append(value ?? label),
      kind: _KeyKind.utility,
    );
    _Key function(String label, String name) => _Key(
      label,
      () => controller.applyFunction(name),
      kind: _KeyKind.utility,
    );
    final degrees = view.angle == AngleUnit.degrees;

    return [
      [
        _Key(
          degrees ? 'DEG' : 'RAD',
          () => controller.setAngle(
            degrees ? AngleUnit.radians : AngleUnit.degrees,
          ),
          semantic:
              '${l10n.angleUnit}, ${degrees ? l10n.degrees : l10n.radians}',
          kind: _KeyKind.operation,
        ),
        _Key(
          'MC',
          controller.clearMemory,
          semantic: l10n.memoryClear,
          kind: _KeyKind.utility,
        ),
        _Key(
          'MR',
          controller.recallMemory,
          semantic: l10n.memoryRecall,
          kind: _KeyKind.utility,
        ),
        _Key(
          'M+',
          controller.changeMemory,
          semantic: l10n.memoryAdd,
          kind: _KeyKind.utility,
        ),
        _Key(
          'M−',
          () => controller.changeMemory(subtract: true),
          semantic: l10n.memorySubtract,
          kind: _KeyKind.utility,
        ),
      ],
      [token('('), token(')'), token('π'), token('e'), token('EXP', 'E')],
      [
        function('sin', 'sin'),
        function('cos', 'cos'),
        function('tan', 'tan'),
        function('log', 'log'),
        function('ln', 'ln'),
      ],
      [
        function('sin⁻¹', 'asin'),
        function('cos⁻¹', 'acos'),
        function('tan⁻¹', 'atan'),
        token('xʸ', '^'),
        token('n!', '!'),
      ],
      [
        function('sinh', 'sinh'),
        function('cosh', 'cosh'),
        function('tanh', 'tanh'),
        function('√', 'sqrt'),
        function('∛', 'cbrt'),
      ],
      [function('1/x', 'inv'), function('|x|', 'abs'), token('x²', '^2')],
    ];
  }
}

class _Display extends ConsumerWidget {
  const new({required this.view, required this.compact});

  final CalculatorView view;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(calculatorProvider.notifier);
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final raw = view.result?.toDisplay();
    final display = view.hasError
        ? l10n.invalidExpression
        : raw == null
        ? (view.expression.isEmpty ? '0' : ' ')
        : groupDecimal(raw, view.grouping);
    final expression = view.expression
        .replaceAll('*', '×')
        .replaceAll('/', '÷')
        .replaceAll('-', '−');

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, compact ? 4 : 8, 8, compact ? 8 : 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (view.hasMemory)
                Text('M', style: TextStyle(color: scheme.primary)),
              IconButton(
                tooltip: l10n.copy,
                onPressed: raw == null
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(text: raw));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(l10n.copied)));
                      },
                icon: const Icon(Icons.copy_outlined, size: 19),
              ),
              IconButton(
                tooltip: l10n.paste,
                onPressed: () async {
                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                  if (context.mounted && data?.text != null) {
                    controller.paste(data!.text!);
                  }
                },
                icon: const Icon(Icons.content_paste, size: 19),
              ),
              IconButton(
                tooltip: l10n.backspace,
                onPressed: view.expression.isEmpty
                    ? null
                    : controller.backspace,
                icon: const Icon(Icons.backspace_outlined, size: 21),
              ),
            ],
          ),
          if (expression.isNotEmpty)
            SizedBox(
              width: double.infinity,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Text(
                  expression,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Text(
              display,
              key: const ValueKey('calculator-result'),
              style: TextStyle(
                color: view.hasError ? scheme.error : scheme.onSurface,
                fontSize: compact ? 28 : (view.hasError ? 23 : 40),
                fontWeight: view.hasSubmitted
                    ? FontWeight.w700
                    : FontWeight.w500,
                height: 1.12,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _KeyKind { number, utility, operation, equal }

class _Key {
  const new(
    this.label,
    this.press, {
    this.semantic,
    this.kind = _KeyKind.number,
    this.longPress,
  });

  final String label;
  final VoidCallback press;
  final String? semantic;
  final _KeyKind kind;
  final VoidCallback? longPress;
}

class _Keypad extends StatelessWidget {
  const new({required this.rows, required this.height});

  final List<List<_Key>> rows;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final row in rows)
          SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final key in row)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: FilledButton(
                        key: ValueKey('key-${key.label}'),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          backgroundColor: switch (key.kind) {
                            _KeyKind.number => colors.surfaceContainer,
                            _KeyKind.utility => colors.surfaceContainerHigh,
                            _KeyKind.operation => colors.secondaryContainer,
                            _KeyKind.equal => colors.primary,
                          },
                          foregroundColor: switch (key.kind) {
                            _KeyKind.number ||
                            _KeyKind.utility => colors.onSurface,
                            _KeyKind.operation => colors.onSecondaryContainer,
                            _KeyKind.equal => colors.onPrimary,
                          },
                        ),
                        onPressed: () {
                          unawaited(HapticFeedback.selectionClick());
                          key.press();
                        },
                        onLongPress: key.longPress,
                        child: Text(
                          key.label,
                          semanticsLabel: key.semantic,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: row.length == 5 ? 15 : 21,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
