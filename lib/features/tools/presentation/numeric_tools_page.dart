import 'package:calculator/features/tools/domain/everyday.dart';
import 'package:calculator/features/tools/domain/finance.dart';
import 'package:calculator/features/tools/presentation/tool_fields.dart';
import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

enum _Tool {
  emi,
  gst,
  discount,
  tip,
  sip,
  fd,
  rd,
  simple,
  compound,
  bmi,
  change,
}

class NumericToolsPage extends StatefulWidget {
  const new({required this.financial, super.key});

  final bool financial;

  @override
  State<NumericToolsPage> createState() => _NumericToolsPageState();
}

class _NumericToolsPageState extends State<NumericToolsPage> {
  final List<TextEditingController> _controllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  late _Tool _tool = widget.financial ? _Tool.emi : _Tool.bmi;
  bool _inclusive = false;
  String? _result;
  Loan? _loan;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Map<_Tool, String> _tools(AppLocalizations l) => widget.financial
      ? {
          _Tool.emi: l.emi,
          _Tool.gst: l.gst,
          _Tool.discount: l.discount,
          _Tool.tip: l.tipSplit,
          _Tool.sip: l.sip,
          _Tool.fd: l.fd,
          _Tool.rd: l.rd,
          _Tool.simple: l.simpleInterest,
          _Tool.compound: l.compoundInterest,
        }
      : {_Tool.bmi: l.bmi, _Tool.change: l.percentChange};

  List<String> _fields(AppLocalizations l) => switch (_tool) {
    _Tool.emi || _Tool.sip || _Tool.rd => [
      if (_tool == _Tool.emi) l.principal else l.monthlyDeposit,
      l.annualRate,
      l.months,
    ],
    _Tool.gst || _Tool.discount => [l.amount, l.ratePercent],
    _Tool.tip => [l.amount, l.ratePercent, l.people],
    _Tool.fd || _Tool.simple => [l.principal, l.annualRate, l.years],
    _Tool.compound => [l.principal, l.annualRate, l.years, l.periodsPerYear],
    _Tool.bmi => [l.kilograms, l.metres],
    _Tool.change => [l.startValue, l.endValue],
  };

  double _value(int index) {
    final value = double.tryParse(_controllers[index].text.trim());
    if (value == null || !value.isFinite || value.abs() > 1e15) {
      throw const FormatException('Invalid value');
    }
    return value;
  }

  int _whole(int index) {
    final value = _value(index);
    if (value != value.roundToDouble() || value < 1 || value > 12000) {
      throw const FormatException('Invalid count');
    }
    return value.toInt();
  }

  void _calculate(AppLocalizations l) {
    setState(() {
      _loan = null;
      try {
        final first = _value(0);
        final second = _value(1);
        if (widget.financial && (first < 0 || second < 0)) {
          throw const FormatException('Negative amount or rate');
        }
        final result = switch (_tool) {
          _Tool.emi => (_loan = amortize(first, second, _whole(2))).instalment,
          _Tool.gst => gstTotal(first, second, inclusive: _inclusive),
          _Tool.discount when second <= 100 => first * (1 - second / 100),
          _Tool.discount => throw const FormatException('Discount exceeds 100'),
          _Tool.tip => first * (1 + second / 100) / _whole(2),
          _Tool.sip => periodicInvestment(first, second / 1200, _whole(2)),
          _Tool.rd => recurringDeposit(first, second, _whole(2)),
          _Tool.fd => depositMaturity(first, second, _years(), 4),
          _Tool.simple => simpleInterest(first, second, _years()),
          _Tool.compound =>
            depositMaturity(first, second, _years(), _whole(3)) - first,
          _Tool.bmi => bodyMassIndex(first, second),
          _Tool.change => percentChange(first, second),
        };
        if (!result.isFinite) throw const FormatException('Result too large');
        final label = switch (_tool) {
          _Tool.emi => l.monthlyPayment,
          _Tool.tip => l.perPerson,
          _Tool.simple || _Tool.compound => l.interest,
          _Tool.gst => _inclusive ? l.beforeTax : l.afterTax,
          _Tool.bmi => l.bmi,
          _Tool.change => l.percentChange,
          _Tool.sip || _Tool.fd || _Tool.rd => l.maturity,
          _Tool.discount => l.finalPrice,
        };
        _result =
            '$label\n${result.toStringAsFixed(2)}'
            '${_tool == _Tool.change ? '%' : ''}';
      } on FormatException {
        _result = l.invalidAmount;
      }
    });
  }

  double _years() {
    final value = _value(2);
    if (value < 0 || value > 100) throw const FormatException('Invalid years');
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final tools = _tools(l);
    final fields = _fields(l);
    final loan = _loan;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.financial ? l.financial : l.bmiAndChange),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButton<_Tool>(
              value: _tool,
              isExpanded: true,
              items: [
                for (final entry in tools.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _tool = value;
                  _result = null;
                  _loan = null;
                  for (final controller in _controllers) {
                    controller.clear();
                  }
                });
              },
            ),
            const SizedBox(height: 8),
            if (_tool == _Tool.gst)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.includesGst),
                value: _inclusive,
                onChanged: (value) => setState(() {
                  _inclusive = value;
                  _result = null;
                }),
              ),
            for (final (index, label) in fields.indexed)
              ToolField(
                label: label,
                controller: _controllers[index],
                onChanged: (_) => setState(() {
                  _result = null;
                  _loan = null;
                }),
              ),
            FilledButton(
              onPressed: () => _calculate(l),
              child: Text(l.calculate),
            ),
            if (_result case final String result) ToolResult(result),
            if (loan != null)
              OutlinedButton(
                onPressed: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => _AmortizationPage(loan)),
                  );
                },
                child: Text(l.amortization),
              ),
          ],
        ),
      ),
    );
  }
}

class _AmortizationPage extends StatelessWidget {
  const new(this.loan);

  final Loan loan;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.amortization)),
      body: SafeArea(
        child: ListView.builder(
          itemCount: loan.schedule.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return ToolResult(
                '${l.totalPaid} ${loan.total.toStringAsFixed(2)}',
              );
            }
            final row = loan.schedule[index - 1];
            return ListTile(
              title: Text(
                '${l.month} ${row.month} · ${row.payment.toStringAsFixed(2)}',
              ),
              subtitle: Text(
                '${l.principal} ${row.principal.toStringAsFixed(2)}\n'
                '${l.interest} ${row.interest.toStringAsFixed(2)}',
              ),
              trailing: Text('${l.balance}\n${row.balance.toStringAsFixed(2)}'),
            );
          },
        ),
      ),
    );
  }
}
