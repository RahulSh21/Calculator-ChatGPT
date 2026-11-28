import 'package:calculator/app/calculator_app.dart';
import 'package:calculator/app/environment.dart';
import 'package:calculator/features/calculator/data/calculator_preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> bootstrap(AppEnvironment environment) async {
  if (appFlavor != environment.name) {
    throw StateError(
      'Expected --flavor ${environment.name}, got ${appFlavor ?? "none"}.',
    );
  }

  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [calculatorPreferencesProvider.overrideWithValue(preferences)],
      child: const CalculatorApp(),
    ),
  );
}
