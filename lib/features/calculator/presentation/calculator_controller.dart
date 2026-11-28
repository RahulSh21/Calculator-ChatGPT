import 'dart:async';
import 'dart:convert';

import 'package:calculator/features/calculator/data/calculator_preferences.dart';
import 'package:calculator/features/calculator/domain/calculator_engine.dart';
import 'package:calculator/features/calculator/domain/exact_number.dart';
import 'package:calculator/features/calculator/domain/number_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

class Calculation {
  new(this.expression, this.result, this.angle);

  final String expression;
  final String result;
  final AngleUnit angle;
}

typedef CalculatorView = ({
  String expression,
  AngleUnit angle,
  DigitGrouping grouping,
  ThemeMode themeMode,
  bool scientific,
  bool hasSubmitted,
  bool hasError,
  ExactNumber? result,
  bool hasMemory,
  List<Calculation> history,
});

final calculatorProvider =
    NotifierProvider<CalculatorController, CalculatorView>(
      CalculatorController.new,
    );

/// The M1 hook can receive keypad events without opening a vault.
/// Its default implementation discards them.
final vaultEntryHookProvider = Provider<void Function(String? digits)>(
  (ref) => (_) {},
);
final vaultKeyProvider = Provider<String>((ref) {
  final prefs = ref.watch(calculatorPreferencesProvider);
  return prefs?.getString('calculator.vaultKey') ?? '−';
});

class CalculatorController extends Notifier<CalculatorView> {
  static const _engine = CalculatorEngine();
  static final _literal = RegExp(
    r'(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[Ee][+-]?[0-9]*)?$',
  );
  static final _functionEnd = RegExp(r'[a-z√]+\($');
  static final _digits = RegExp(r'^[0-9]{4,8}$');
  static const _operators = {'+', '-', '*', '/', '^'};

  String expression = '';
  bool _typedOnKeypad = true;
  AngleUnit angle = AngleUnit.degrees;
  DigitGrouping grouping = DigitGrouping.international;
  ThemeMode themeMode = ThemeMode.system;
  bool scientific = false;
  bool hasSubmitted = false;
  bool hasError = false;
  ExactNumber? result;
  ExactNumber? memory;
  List<Calculation> history = [];

  @override
  CalculatorView build() {
    final prefs = ref.watch(calculatorPreferencesProvider);
    themeMode =
        ThemeMode.values.asNameMap()[prefs?.getString('calculator.theme')] ??
        ThemeMode.system;
    grouping =
        DigitGrouping.values.asNameMap()[prefs?.getString(
          'calculator.grouping',
        )] ??
        DigitGrouping.international;
    angle =
        AngleUnit.values.asNameMap()[prefs?.getString('calculator.angle')] ??
        AngleUnit.degrees;
    history = (prefs?.getStringList('calculator.history') ?? [])
        .map(_decode)
        .whereType<Calculation>()
        .toList(growable: false);
    return _view;
  }

  Calculation? _decode(String source) {
    try {
      if (jsonDecode(source) case [
        final String formula,
        final String value,
        final String unit,
      ]) {
        final storedAngle = AngleUnit.values.asNameMap()[unit];
        if (storedAngle != null) {
          return Calculation(formula, value, storedAngle);
        }
      }
    } on FormatException {
      // Skip an invalid saved entry.
    }
    return null;
  }

  CalculatorView get _view => (
    expression: expression,
    angle: angle,
    grouping: grouping,
    themeMode: themeMode,
    scientific: scientific,
    hasSubmitted: hasSubmitted,
    hasError: hasError,
    result: result,
    hasMemory: memory != null,
    history: List.unmodifiable(history),
  );

  void _notify() => state = _view;

  void _saveSetting(String key, String value) {
    final prefs = ref.read(calculatorPreferencesProvider);
    if (prefs != null) unawaited(prefs.setString('calculator.$key', value));
  }

  void _saveHistory() {
    final prefs = ref.read(calculatorPreferencesProvider);
    if (prefs == null) return;
    unawaited(
      prefs.setStringList('calculator.history', [
        for (final entry in history)
          jsonEncode([entry.expression, entry.result, entry.angle.name]),
      ]),
    );
  }

  void setTheme(ThemeMode mode) {
    themeMode = mode;
    _saveSetting('theme', mode.name);
    _notify();
  }

  void setGrouping(DigitGrouping value) {
    grouping = value;
    _saveSetting('grouping', value.name);
    _notify();
  }

  void setAngle(AngleUnit unit) {
    angle = unit;
    hasSubmitted = false;
    _saveSetting('angle', unit.name);
    _update();
  }

  void toggleScientific() {
    scientific = !scientific;
    _notify();
  }

  void _update() {
    result = null;
    hasError = false;
    if (expression.isNotEmpty) {
      try {
        result = _engine.evaluate(expression, angle: angle);
      } on FormatException {
        // A partially typed expression has no live result yet.
      }
    }
    _notify();
  }

  void append(String token, {String? label}) {
    if (label != null) appendVaultEvent(label);
    if (hasSubmitted) {
      expression =
          _operators.contains(token) ||
              token == '%' ||
              token == '!' ||
              token == '^2'
          ? result?.toExpression() ?? expression
          : '';
      hasSubmitted = false;
    }

    final last = expression.isEmpty ? '' : expression[expression.length - 1];
    if (token == '.' &&
        (_literal.firstMatch(expression)?.group(0)?.contains('.') ?? false)) {
      return;
    }
    if (RegExp(r'^[0-9]$').hasMatch(token) && expression == '0') {
      expression = '';
    }
    final startsOperand =
        token == '(' || token == 'π' || token == 'e' || token.endsWith('(');
    if ((startsOperand && RegExp(r'[0-9.πe)%!]$').hasMatch(expression)) ||
        (RegExp(r'^[0-9.]$').hasMatch(token) &&
            'πe)%!'.contains(last) &&
            last.isNotEmpty)) {
      expression += '*';
    }
    if (expression.length + token.length > 512) return;
    if (expression.isEmpty) _typedOnKeypad = true;
    expression += token;
    _update();
  }

  void appendVaultEvent(String label) {
    if (_typedOnKeypad &&
        !hasSubmitted &&
        label == ref.read(vaultKeyProvider) &&
        _digits.hasMatch(expression)) {
      ref.read(vaultEntryHookProvider)(expression);
    }
  }

  void longPress(String label) {
    if (label == ref.read(vaultKeyProvider)) {
      ref.read(vaultEntryHookProvider)(null);
    }
  }

  void applyFunction(String name) {
    if (hasSubmitted && result != null) {
      expression = '$name(${result!.toExpression()})';
      hasSubmitted = false;
      _update();
    } else {
      append('$name(');
    }
  }

  bool _isUnaryMinusAt(int index) =>
      index >= 0 &&
      expression[index] == '-' &&
      (index == 0 || '+-*/^('.contains(expression[index - 1]));

  void negate() {
    if (hasSubmitted && result != null) expression = result!.toExpression();
    hasSubmitted = false;
    final match = _literal.firstMatch(expression);
    if (match != null) {
      final start = match.start;
      expression = _isUnaryMinusAt(start - 1)
          ? expression.replaceRange(start - 1, start, '')
          : expression.replaceRange(start, start, '-');
    } else if (_isUnaryMinusAt(expression.length - 1)) {
      expression = expression.substring(0, expression.length - 1);
    } else if (expression.isEmpty ||
        RegExp(r'[+*/^(-]$').hasMatch(expression)) {
      expression += '-';
    } else {
      expression = '-($expression)';
    }
    _update();
  }

  void clear() {
    expression = '';
    hasSubmitted = false;
    _update();
  }

  void clearEntry() {
    if (hasSubmitted) {
      clear();
      return;
    }
    final operand =
        _literal.firstMatch(expression) ?? _functionEnd.firstMatch(expression);
    if (operand == null) {
      backspace();
    } else {
      final start = _isUnaryMinusAt(operand.start - 1)
          ? operand.start - 1
          : operand.start;
      expression = expression.substring(0, start);
      _update();
    }
  }

  void backspace() {
    if (expression.isEmpty) return;
    hasSubmitted = false;
    final end =
        _functionEnd.firstMatch(expression)?.start ?? expression.length - 1;
    expression = expression.substring(0, end);
    _update();
  }

  void submit() {
    if (expression.isEmpty || hasSubmitted) return;
    final value = result;
    if (value == null) {
      hasError = true;
    } else {
      history = [
        Calculation(expression, value.toDisplay(), angle),
        ...history.take(99),
      ];
      hasSubmitted = true;
      _saveHistory();
    }
    _notify();
  }

  void paste(String text) {
    final input = text.trim();
    if (input.isEmpty || input.length > 512) return;
    final grouped = RegExp(
      r'^-?(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]{1,2}(?:,[0-9]{2})+,[0-9]{3})(?:\.[0-9]+)?$',
    );
    expression = (grouped.hasMatch(input) ? input.replaceAll(',', '') : input)
        .replaceAll('−', '-')
        .replaceAll('×', '*')
        .replaceAll('÷', '/');
    _typedOnKeypad = false;
    hasSubmitted = false;
    _update();
  }

  void recall(Calculation calculation) {
    setAngle(calculation.angle);
    paste(calculation.expression);
  }

  void deleteHistory(Calculation calculation) {
    final index = history.indexOf(calculation);
    if (index == -1) return;
    history = [...history]..removeAt(index);
    _saveHistory();
    _notify();
  }

  void clearHistory() {
    history = [];
    _saveHistory();
    _notify();
  }

  void clearMemory() {
    memory = null;
    _notify();
  }

  void recallMemory() {
    final value = memory;
    if (value == null) return;
    append('(${value.toExpression()})');
  }

  void changeMemory({bool subtract = false}) {
    final value = result;
    if (value == null) return;
    memory = (memory ?? ExactNumber.zero) + (subtract ? -value : value);
    _notify();
  }
}
