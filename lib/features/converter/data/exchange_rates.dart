import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:calculator/features/calculator/data/calculator_preferences.dart';
import 'package:calculator/features/calculator/domain/exact_number.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:shared_preferences/shared_preferences.dart';

typedef CurrencyPair = ({String base, String quote});

CurrencyPair ratePair(String from, String to) =>
    from.compareTo(to) <= 0 ? (base: from, quote: to) : (base: to, quote: from);

typedef Rate = ({ExactNumber value, String date});

final exchangeRatesProvider = Provider<ExchangeRates>(
  (ref) => ExchangeRates(ref.watch(calculatorPreferencesProvider)),
);

final FutureProviderFamily<Rate, CurrencyPair> latestRateProvider =
    FutureProvider.autoDispose.family<Rate, CurrencyPair>(
      (ref, pair) => ref.watch(exchangeRatesProvider).refresh(pair),
      retry: (_, _) => null,
    );

class ExchangeRates {
  new(this._preferences, {Future<String> Function(Uri)? request})
    : _request = request ?? _get;

  final SharedPreferences? _preferences;
  final Future<String> Function(Uri) _request;

  String _key(CurrencyPair pair) => 'converter.rate.${pair.base}.${pair.quote}';

  Rate? cached(CurrencyPair pair) {
    final stored = _preferences?.getString(_key(pair));
    if (stored == null) return null;
    try {
      return _parse(stored, pair);
    } on FormatException {
      return null;
    }
  }

  Future<Rate> refresh(CurrencyPair pair) async {
    final uri = Uri.https(
      'api.frankfurter.dev',
      '/v2/rate/${pair.base}/${pair.quote}',
    );
    final source = await _request(uri);
    final rate = _parse(source, pair);
    final prefs = _preferences;
    if (prefs != null) await prefs.setString(_key(pair), source);
    return rate;
  }

  static Rate _parse(String source, CurrencyPair pair) {
    final json = jsonDecode(source);
    if (json
        case {
          'base': final String base,
          'quote': final String quote,
          'date': final String date,
          'rate': final num rate,
        }
        when base == pair.base &&
            quote == pair.quote &&
            rate.isFinite &&
            rate > 0 &&
            RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) &&
            DateTime.tryParse(date) != null) {
      return (value: ExactNumber.parse(rate.toString()), date: date);
    }
    throw const FormatException('Invalid exchange-rate response');
  }

  static Future<String> _get(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      return await (() async {
        final request = await client.getUrl(uri);
        final response = await request.close();
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('Exchange rate unavailable', uri: uri);
        }
        return await response.transform(utf8.decoder).join();
      })().timeout(const Duration(seconds: 10));
    } finally {
      client.close(force: true);
    }
  }
}

ExactNumber convertCurrency(
  ExactNumber value,
  String from,
  CurrencyPair pair,
  Rate rate,
) => from == pair.base ? value * rate.value : value / rate.value;
