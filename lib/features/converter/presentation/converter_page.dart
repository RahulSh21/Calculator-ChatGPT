import 'dart:async';

import 'package:calculator/app/calculator_navigation.dart';
import 'package:calculator/features/calculator/data/calculator_preferences.dart';
import 'package:calculator/features/calculator/domain/number_format.dart';
import 'package:calculator/features/calculator/presentation/calculator_controller.dart';
import 'package:calculator/features/converter/data/converter_catalog.dart';
import 'package:calculator/features/converter/data/exchange_rates.dart';
import 'package:calculator/features/converter/domain/unit_catalog.dart';
import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

typedef UnitPair = ({String category, String from, String to});

class ConverterPage extends ConsumerWidget {
  const new({this.amount, this.from, this.to, super.key});

  final String? amount;
  final String? from;
  final String? to;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      bottomNavigationBar: const CalculatorNavigation(
        CalculatorSection.converter,
      ),
      appBar: AppBar(title: Text(l10n.converter)),
      body: ref
          .watch(unitCatalogProvider)
          .when(
            data: (catalog) => _ConverterForm(
              catalog: catalog,
              amount: amount,
              from: from,
              to: to,
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(child: Text(l10n.unitsUnavailable)),
          ),
    );
  }
}

class _ConverterForm extends ConsumerStatefulWidget {
  const new({required this.catalog, this.amount, this.from, this.to});

  final UnitCatalog catalog;
  final String? amount;
  final String? from;
  final String? to;

  @override
  ConsumerState<_ConverterForm> createState() => _ConverterFormState();
}

class _ConverterFormState extends ConsumerState<_ConverterForm> {
  static const _currency = 'currency';
  static const _storageKey = 'converter.favourites';

  late final _amount = TextEditingController(text: widget.amount ?? '1');
  late UnitPair _selection;
  late final List<UnitPair> _favourites;

  @override
  void initState() {
    super.initState();
    _selection = _defaultPair(widget.catalog.categories.first.id);
    final from = widget.from;
    final to = widget.to;
    if (from != null && to != null) {
      for (final id in [
        ...widget.catalog.categories.map((c) => c.id),
        _currency,
      ]) {
        final options = _options(id);
        if (options.contains(from) && options.contains(to)) {
          _selection = (category: id, from: from, to: to);
          break;
        }
      }
    }
    final saved =
        ref.read(calculatorPreferencesProvider)?.getStringList(_storageKey) ??
        [];
    _favourites = [
      for (final entry in saved)
        if (_parseFavourite(entry) case final UnitPair pair) pair,
    ];
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  List<String> _options(String category) => category == _currency
      ? widget.catalog.currencies
      : [for (final unit in _category(category).units) unit.id];

  UnitCategory _category(String id) =>
      widget.catalog.categories.firstWhere((item) => item.id == id);

  UnitPair _defaultPair(String category) {
    final options = _options(category);
    return (category: category, from: options.first, to: options[1]);
  }

  UnitPair? _parseFavourite(String stored) {
    final parts = stored.split('|');
    if (parts.length != 3) return null;
    final category = parts[0];
    if (category != _currency &&
        !widget.catalog.categories.any((item) => item.id == category)) {
      return null;
    }
    final options = _options(category);
    if (!options.contains(parts[1]) || !options.contains(parts[2])) return null;
    return (category: category, from: parts[1], to: parts[2]);
  }

  void _toggleFavourite() {
    setState(() {
      if (!_favourites.remove(_selection)) _favourites.insert(0, _selection);
    });
    final prefs = ref.read(calculatorPreferencesProvider);
    if (prefs != null) {
      unawaited(
        prefs.setStringList(_storageKey, [
          for (final pair in _favourites)
            '${pair.category}|${pair.from}|${pair.to}',
        ]),
      );
    }
  }

  String _categoryLabel(String id, AppLocalizations l10n) => switch (id) {
    'length' => l10n.length,
    'area' => l10n.area,
    'volume' => l10n.volume,
    'weight' => l10n.weight,
    'temperature' => l10n.temperature,
    'speed' => l10n.speed,
    'time' => l10n.time,
    'data' => l10n.data,
    'pressure' => l10n.pressure,
    'energy' => l10n.energy,
    'power' => l10n.power,
    'fuelEconomy' => l10n.fuelEconomy,
    'angle' => l10n.angle,
    _currency => l10n.currency,
    _ => id,
  };

  Widget _selector({
    required String label,
    required String value,
    required List<String> choices,
    required ValueChanged<String> select,
    String Function(String)? format,
  }) => InputDecorator(
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        isExpanded: true,
        isDense: true,
        value: value,
        items: [
          for (final choice in choices)
            DropdownMenuItem(
              value: choice,
              child: Text(format?.call(choice) ?? choice),
            ),
        ],
        onChanged: (selected) {
          if (selected != null) select(selected);
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final options = _options(_selection.category);
    final saved = _favourites.contains(_selection);
    final datePair = ratePair(_selection.from, _selection.to);
    final needsRate =
        _selection.category == _currency && _selection.from != _selection.to;
    final latest = needsRate ? ref.watch(latestRateProvider(datePair)) : null;
    final rate =
        latest?.value ??
        (needsRate ? ref.watch(exchangeRatesProvider).cached(datePair) : null);
    final cachedLabel = latest?.hasError ?? false ? '\n${l10n.cachedRate}' : '';
    final rateStatus = rate != null
        ? '${l10n.lastUpdated} ${rate.date}$cachedLabel'
        : latest?.hasError ?? false
        ? l10n.ratesUnavailable
        : '';
    final quantity = parseAmount(_amount.text);
    final grouping = ref.watch(
      calculatorProvider.select((view) => view.grouping),
    );
    String? converted;
    String? error;
    if (quantity != null) {
      try {
        if (_selection.category == _currency) {
          if (!needsRate) {
            converted = formatConversion(quantity);
          } else if (rate != null) {
            converted = formatConversion(
              convertCurrency(quantity, _selection.from, datePair, rate),
            );
          }
        } else {
          final units = _category(_selection.category).units;
          final from = units.firstWhere((unit) => unit.id == _selection.from);
          final to = units.firstWhere((unit) => unit.id == _selection.to);
          converted = formatConversion(from.convertTo(quantity, to));
        }
      } on FormatException {
        error = l10n.undefinedConversion;
      }
    } else if (_amount.text.trim().isNotEmpty) {
      error = l10n.invalidAmount;
    }

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _selector(
                label: l10n.category,
                value: _selection.category,
                choices: [
                  for (final category in widget.catalog.categories) category.id,
                  _currency,
                ],
                select: (id) => setState(() => _selection = _defaultPair(id)),
                format: (id) => _categoryLabel(id, l10n),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _selector(
                      label: l10n.fromUnit,
                      value: _selection.from,
                      choices: options,
                      select: (id) => setState(
                        () => _selection = (
                          category: _selection.category,
                          from: id,
                          to: _selection.to,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.swapUnits,
                    onPressed: () => setState(
                      () => _selection = (
                        category: _selection.category,
                        from: _selection.to,
                        to: _selection.from,
                      ),
                    ),
                    icon: const Icon(Icons.swap_horiz),
                  ),
                  Expanded(
                    child: _selector(
                      label: l10n.toUnit,
                      value: _selection.to,
                      choices: options,
                      select: (id) => setState(
                        () => _selection = (
                          category: _selection.category,
                          from: _selection.from,
                          to: id,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                onChanged: (_) => setState(() {}),
                maxLength: 160,
                decoration: InputDecoration(
                  labelText: l10n.amount,
                  suffixText: _selection.from,
                  border: const OutlineInputBorder(),
                  errorText: error,
                  counterText: '',
                ),
              ),
              const SizedBox(height: 16),
              Card(
                color: scheme.surfaceContainer,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SelectableText(
                              converted == null
                                  ? '—'
                                  : converted.contains('e')
                                  ? converted
                                  : groupDecimal(converted, grouping),
                              key: const ValueKey('conversion-result'),
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                          IconButton(
                            onPressed: _toggleFavourite,
                            tooltip: saved
                                ? l10n.removeFavourite
                                : l10n.addFavourite,
                            icon: Icon(saved ? Icons.star : Icons.star_border),
                          ),
                        ],
                      ),
                      Text(_selection.to),
                      if (latest != null)
                        Row(
                          children: [
                            Expanded(child: Text(rateStatus)),
                            if (latest.isLoading)
                              const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              IconButton(
                                tooltip: l10n.refreshRate,
                                onPressed: () => ref.invalidate(
                                  latestRateProvider(datePair),
                                ),
                                icon: const Icon(Icons.refresh),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.favourites,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (_favourites.isEmpty) Text(l10n.noFavourites),
              for (final favourite in _favourites)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.star_border),
                  title: Text('${favourite.from} → ${favourite.to}'),
                  subtitle: Text(_categoryLabel(favourite.category, l10n)),
                  onTap: () => setState(() => _selection = favourite),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
