import 'dart:convert';
import 'dart:math' as math;

import 'package:calculator/features/calculator/domain/exact_number.dart';

ExactNumber parseFactor(String factor) {
  final parts = factor.split('/');
  final numerator = ExactNumber.parse(parts.first);
  return parts.length == 1
      ? numerator
      : numerator / ExactNumber.parse(parts.last);
}

class UnitDefinition {
  new({
    required this.id,
    required this.scale,
    required this.offset,
    required this.reciprocal,
  });

  factory fromJson(Map<String, Object?> json) => UnitDefinition(
    id: json['id']! as String,
    scale: parseFactor(json['scale']! as String),
    offset: parseFactor(json['offset'] as String? ?? '0'),
    reciprocal: json['reciprocal'] as bool? ?? false,
  );

  final String id;
  final ExactNumber scale;
  final ExactNumber offset;
  final bool reciprocal;

  ExactNumber _toBase(ExactNumber value) =>
      reciprocal ? scale / value : value * scale + offset;

  ExactNumber _fromBase(ExactNumber value) =>
      reciprocal ? scale / value : (value - offset) / scale;

  ExactNumber convertTo(ExactNumber value, UnitDefinition target) =>
      id == target.id ? value : target._fromBase(_toBase(value));
}

class UnitCategory {
  new(this.id, this.units);

  final String id;
  final List<UnitDefinition> units;
}

class UnitCatalog {
  new(this.categories, this.currencies);

  factory decode(String source) {
    final json = jsonDecode(source) as Map<String, Object?>;
    final categories = (json['categories']! as List<Object?>)
        .cast<Map<String, Object?>>();
    return UnitCatalog([
      for (final item in categories)
        UnitCategory(
          item['id']! as String,
          (item['units']! as List<Object?>)
              .cast<Map<String, Object?>>()
              .map(UnitDefinition.fromJson)
              .toList(growable: false),
        ),
    ], (json['currencies']! as List<Object?>).cast<String>());
  }

  final List<UnitCategory> categories;
  final List<String> currencies;
}

final _amountPattern = RegExp(
  r'^[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?$',
);

ExactNumber? parseAmount(String source) {
  final text = source.trim();
  if (text.length > 160 || !_amountPattern.hasMatch(text)) return null;
  try {
    return ExactNumber.parse(text);
  } on FormatException {
    return null;
  }
}

/// Displays up to 12 decimal places for everyday conversions and preserves
/// small nonzero results in scientific notation.
String formatConversion(ExactNumber value) {
  final plain = value.toDecimal(fractionDigits: 12);
  if (plain != '0' || value.numerator == BigInt.zero) return plain;
  final digits =
      value.denominator.toString().length -
      value.numerator.abs().toString().length;
  var exponent = math.max(1, digits);
  ExactNumber scaled(int power) =>
      value * ExactNumber(BigInt.from(10).pow(power));
  var mantissa = scaled(exponent);
  if (mantissa.abs().numerator < mantissa.denominator) {
    mantissa = scaled(++exponent);
  }
  return '${mantissa.toDecimal(fractionDigits: 11)}e-$exponent';
}
