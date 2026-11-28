import 'package:calculator/app/calculator_app.dart';
import 'package:calculator/app/environment.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void bootstrap(AppEnvironment environment) {
  if (appFlavor != environment.name) {
    throw StateError(
      'Expected --flavor ${environment.name}, got ${appFlavor ?? "none"}.',
    );
  }

  runApp(const ProviderScope(child: CalculatorApp()));
}
