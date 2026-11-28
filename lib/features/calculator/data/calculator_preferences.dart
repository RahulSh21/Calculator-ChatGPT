import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The bootstrap overrides this provider with the device preferences.
final calculatorPreferencesProvider = Provider<SharedPreferences?>(
  (ref) => null,
);
