import 'package:calculator/features/calculator/presentation/calculator_page.dart';
import 'package:calculator/features/converter/presentation/converter_page.dart';
import 'package:calculator/features/tools/presentation/tools_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const CalculatorPage(),
        routes: [
          GoRoute(
            path: 'converter',
            builder: (context, state) => ConverterPage(
              amount: state.uri.queryParameters['amount'],
              from: state.uri.queryParameters['from'],
              to: state.uri.queryParameters['to'],
            ),
          ),
          GoRoute(
            path: 'tools',
            builder: (context, state) => const ToolsPage(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
