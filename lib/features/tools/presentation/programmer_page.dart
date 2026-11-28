import 'package:calculator/features/tools/domain/programmer.dart';
import 'package:calculator/features/tools/presentation/tool_fields.dart';
import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _bases = {2: 'BIN', 8: 'OCT', 10: 'DEC', 16: 'HEX'};

class ProgrammerPage extends StatefulWidget {
  const new({super.key});

  @override
  State<ProgrammerPage> createState() => _ProgrammerPageState();
}

class _ProgrammerPageState extends State<ProgrammerPage> {
  final _left = TextEditingController();
  final _right = TextEditingController();
  int _base = 10;
  BitOperation? _operation;

  @override
  void dispose() {
    _left.dispose();
    _right.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final operation = _operation;
    final shifts =
        operation == BitOperation.shiftLeft ||
        operation == BitOperation.shiftRight;
    final unary = operation == BitOperation.not;
    BigInt? result;
    String? error;
    if (_left.text.isNotEmpty) {
      try {
        final left = parseInteger(_left.text, _base);
        if (operation == null) {
          result = left;
        } else if (unary || _right.text.isNotEmpty) {
          final right = unary
              ? BigInt.zero
              : parseInteger(_right.text, shifts ? 10 : _base);
          result = bitwise(operation, left, right);
        }
      } on FormatException {
        error = shifts ? l.invalidShift : l.invalidAmount;
      }
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.programmer)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButton<int>(
              isExpanded: true,
              value: _base,
              items: [
                for (final entry in _bases.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (base) {
                if (base == null) return;
                setState(() => _base = base);
              },
            ),
            DropdownButton<BitOperation?>(
              isExpanded: true,
              value: operation,
              items: [
                DropdownMenuItem<BitOperation?>(child: Text(l.baseConversion)),
                for (final (kind, label) in [
                  (BitOperation.and, 'AND'),
                  (BitOperation.or, 'OR'),
                  (BitOperation.xor, 'XOR'),
                  (BitOperation.not, 'NOT'),
                  (BitOperation.shiftLeft, '<<'),
                  (BitOperation.shiftRight, '>>'),
                ])
                  DropdownMenuItem(value: kind, child: Text(label)),
              ],
              onChanged: (value) => setState(() => _operation = value),
            ),
            ToolField(
              label: l.firstOperand,
              controller: _left,
              keyboardType: TextInputType.visiblePassword,
              onChanged: (_) => setState(() {}),
            ),
            if (operation != null && !unary)
              ToolField(
                label: shifts ? l.shiftCount : l.secondOperand,
                controller: _right,
                keyboardType: shifts
                    ? TextInputType.number
                    : TextInputType.visiblePassword,
                onChanged: (_) => setState(() {}),
              ),
            if (error != null) ToolResult(error),
            if (result != null)
              for (final entry in _bases.entries)
                ToolResult(
                  '${entry.value}\n'
                  '${result.toRadixString(entry.key).toUpperCase()}',
                ),
          ],
        ),
      ),
    );
  }
}
