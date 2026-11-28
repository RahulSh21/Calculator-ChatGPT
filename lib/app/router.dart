import 'package:calculator/features/calculator/presentation/calculator_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const CalculatorPage()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
