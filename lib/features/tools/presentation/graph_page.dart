import 'package:calculator/features/calculator/domain/calculator_engine.dart';
import 'package:calculator/features/calculator/domain/exact_number.dart';
import 'package:calculator/features/tools/presentation/tool_fields.dart';
import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _engine = CalculatorEngine();

double? graphValue(String formula, double x) {
  try {
    final result = _engine
        .evaluate(
          formula,
          angle: AngleUnit.radians,
          variable: ExactNumber.parse(x.toStringAsPrecision(15)),
        )
        .toDouble();
    return result.isFinite ? result : null;
  } on FormatException {
    return null;
  }
}

class GraphPage extends StatefulWidget {
  const new({super.key});

  @override
  State<GraphPage> createState() => _GraphPageState();
}

class _GraphPageState extends State<GraphPage> {
  final _formulas = [
    TextEditingController(text: 'x^2'),
    TextEditingController(),
    TextEditingController(),
  ];
  Offset _center = Offset.zero;
  double _scale = 28;
  double _gestureScale = 28;
  Offset? _trace;

  @override
  void dispose() {
    for (final formula in _formulas) {
      formula.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final lines = [colors.primary, colors.tertiary, colors.error];
    final formulas = [
      for (final controller in _formulas) controller.text.trim(),
    ];
    final trace = _trace;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.graphing),
        actions: [
          IconButton(
            tooltip: l.resetGraph,
            onPressed: () => setState(() {
              _center = Offset.zero;
              _scale = 28;
              _trace = null;
            }),
            icon: const Icon(Icons.center_focus_strong),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final (index, formula) in _formulas.indexed)
              ToolField(
                label: 'y${index + 1} = f(x)',
                controller: formula,
                keyboardType: TextInputType.visiblePassword,
                onChanged: (_) => setState(() {}),
              ),
            Text(l.graphHelp),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(
                color: colors.surfaceContainer,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onScaleStart: (_) => _gestureScale = _scale,
                      onScaleUpdate: (details) => setState(() {
                        _scale = (_gestureScale * details.scale).clamp(4, 600);
                        _center += details.focalPointDelta;
                        _trace = null;
                      }),
                      onTapDown: (details) =>
                          setState(() => _trace = details.localPosition),
                      child: CustomPaint(
                        size: Size(width, 310),
                        painter: _Plot(
                          formulas,
                          lines,
                          colors.outline,
                          _center,
                          _scale,
                          trace,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (trace != null)
              LayoutBuilder(
                builder: (context, constraints) {
                  final x =
                      (trace.dx - constraints.maxWidth / 2 - _center.dx) /
                      _scale;
                  final labels = ['x = ${x.toStringAsFixed(3)}'];
                  for (final (index, formula) in formulas.indexed) {
                    if (formula.isEmpty) continue;
                    final y = graphValue(formula, x)?.toStringAsFixed(3) ?? '—';
                    labels.add('y${index + 1} = $y');
                  }
                  return ToolResult(labels.join('\n'));
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Plot extends CustomPainter {
  new(
    this.formulas,
    this.colors,
    this.axis,
    this.center,
    this.scale,
    this.trace,
  );

  final List<String> formulas;
  final List<Color> colors;
  final Color axis;
  final Offset center;
  final double scale;
  final Offset? trace;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = size.center(center);
    final axisPaint = Paint()..color = axis;
    canvas
      ..drawLine(Offset(0, origin.dy), Offset(size.width, origin.dy), axisPaint)
      ..drawLine(
        Offset(origin.dx, 0),
        Offset(origin.dx, size.height),
        axisPaint,
      );
    for (final (index, formula) in formulas.indexed) {
      if (formula.isEmpty) continue;
      final color = colors[index];
      final path = Path();
      double? previous;
      for (var step = 0; step <= 160; step++) {
        final pixel = step * size.width / 160;
        final y = graphValue(formula, (pixel - origin.dx) / scale);
        if (y == null || (y * scale).abs() > size.height * 8) {
          previous = null;
          continue;
        }
        final vertical = origin.dy - y * scale;
        if (previous == null || (previous - vertical).abs() > size.height) {
          path.moveTo(pixel, vertical);
        } else {
          path.lineTo(pixel, vertical);
        }
        previous = vertical;
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      if (trace case final Offset point) {
        final x = (point.dx - origin.dx) / scale;
        if (graphValue(formula, x) case final double y) {
          canvas.drawCircle(
            Offset(point.dx, origin.dy - y * scale),
            4,
            Paint()..color = color,
          );
        }
      }
    }
    if (trace case final Offset point) {
      canvas.drawLine(
        Offset(point.dx, 0),
        Offset(point.dx, size.height),
        axisPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_Plot oldDelegate) => true;
}
