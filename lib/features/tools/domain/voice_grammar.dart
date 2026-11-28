import 'dart:convert';

import 'package:calculator/features/calculator/domain/exact_number.dart';

sealed class VoiceCommand {
  const new();
}

class SpokenExpression extends VoiceCommand {
  const new(this.expression);
  final String expression;
}

class SpokenConversion extends VoiceCommand {
  const new(this.amount, this.from, this.to);
  final String amount;
  final String from;
  final String to;
}

abstract interface class VoiceGrammar {
  VoiceCommand? parse(String input);
}

class JsonVoiceGrammar implements VoiceGrammar {
  new(String source)
    : _entries = (jsonDecode(source) as Map<String, Object?>).map(
        (key, value) => MapEntry(key, value! as String),
      );

  final Map<String, String> _entries;

  static final _numeric = RegExp(r'^\d+(?:\.\d+)?$');
  static final _operators = {'+', '-', '*', '/', '^', '%', '(', ')'};

  @override
  VoiceCommand? parse(String input) {
    if (input.length > 512) return null;
    var line = input.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
    const devanagari = '०१२३४५६७८९';
    for (var i = 0; i < devanagari.length; i++) {
      line = line.replaceAll(devanagari[i], '$i');
    }
    final aliases = _entries.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final pattern = RegExp(
      '(?:^| )(${aliases.map(RegExp.escape).join('|')})(?= |\$)',
    );
    line = line.replaceAllMapped(pattern, (match) => ' ${_entries[match[1]]} ');
    final tokens = line.trim().split(RegExp(r'\s+'))
      ..removeWhere((token) => token == '_');
    if (tokens.contains('→')) return _conversion(tokens);
    final percentageOf = tokens.indexOf('@');
    if (percentageOf >= 0) {
      final left = _expression(tokens.take(percentageOf));
      final right = _expression(tokens.skip(percentageOf + 1));
      if (left != null && right != null) {
        return SpokenExpression('($left)%*($right)');
      }
      return null;
    }
    final expression = _expression(tokens);
    return expression == null ? null : SpokenExpression(expression);
  }

  VoiceCommand? _conversion(List<String> tokens) {
    final arrow = tokens.indexOf('→');
    if (arrow < 2 || arrow != tokens.length - 2) return null;
    final from = tokens[arrow - 1];
    final to = tokens.last;
    if (!from.startsWith('unit:') || !to.startsWith('unit:')) return null;
    final amount = _number(tokens.take(arrow - 1));
    return amount == null
        ? null
        : SpokenConversion(
            amount,
            from.substring(5).replaceAll('~', ' '),
            to.substring(5).replaceAll('~', ' '),
          );
  }

  String? _expression(Iterable<String> tokens) {
    final result = StringBuffer();
    final quantity = <String>[];
    for (final token in tokens) {
      if (!_operators.contains(token)) {
        quantity.add(token);
        continue;
      }
      if (quantity.isNotEmpty) {
        final value = _number(quantity);
        if (value == null) return null;
        result.write(value);
        quantity.clear();
      }
      result.write(token);
    }
    if (quantity.isNotEmpty) {
      final value = _number(quantity);
      if (value == null) return null;
      result.write(value);
    }
    return result.isEmpty ? null : result.toString();
  }

  String? _number(Iterable<String> tokens) {
    var total = ExactNumber.zero;
    var current = ExactNumber.zero;
    var found = false;
    var decimal = false;
    final fraction = StringBuffer();
    for (final token in tokens) {
      if (token == 'dot' && !decimal) {
        decimal = true;
        continue;
      }
      if (!_numeric.hasMatch(token)) return null;
      found = true;
      if (decimal) {
        if (token.length != 1) return null;
        fraction.write(token);
        continue;
      }
      final value = ExactNumber.parse(token);
      if (token == '100') {
        current =
            (current.numerator == BigInt.zero ? ExactNumber.one : current) *
            value;
      } else if (token == '1000' || token == '100000' || token == '1000000') {
        total +=
            (current.numerator == BigInt.zero ? ExactNumber.one : current) *
            value;
        current = ExactNumber.zero;
      } else {
        current += value;
      }
    }
    if (!found || (decimal && fraction.isEmpty)) return null;
    final whole = (total + current).toDisplay();
    if (decimal && whole.contains('.')) return null;
    return decimal ? '$whole.$fraction' : whole;
  }
}
