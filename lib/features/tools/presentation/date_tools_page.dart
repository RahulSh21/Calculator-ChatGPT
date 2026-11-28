import 'package:calculator/features/tools/domain/everyday.dart';
import 'package:calculator/features/tools/presentation/numeric_tools_page.dart';
import 'package:calculator/features/tools/presentation/tool_fields.dart';
import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

enum _DateTool { age, difference, offset }

class DateToolsPage extends StatefulWidget {
  const new({super.key});

  @override
  State<DateToolsPage> createState() => _DateToolsPageState();
}

class _DateToolsPageState extends State<DateToolsPage> {
  _DateTool _tool = _DateTool.age;
  DateTime _start = DateTime.now();
  DateTime _end = DateTime.now();
  final _days = TextEditingController(text: '0');

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool start}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (start) {
        _start = selected;
      } else {
        _end = selected;
      }
    });
  }

  String _result(AppLocalizations l, MaterialLocalizations material) {
    switch (_tool) {
      case _DateTool.age:
        if (daysBetween(_start, _end) < 0) return l.invalidAmount;
        final age = ageBetween(_start, _end);
        return l.ageResult(age.years, age.months, age.days);
      case _DateTool.difference:
        return '${daysBetween(_start, _end)} ${l.days}';
      case _DateTool.offset:
        final offset = int.tryParse(_days.text.trim());
        if (offset == null || offset.abs() > 3650000) return l.invalidAmount;
        final date = addDays(_start, offset);
        if (date.year < 1 || date.year > 9999) return l.invalidAmount;
        return material.formatFullDate(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final material = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.everyday)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButton<_DateTool>(
              isExpanded: true,
              value: _tool,
              items: [
                DropdownMenuItem(value: _DateTool.age, child: Text(l.age)),
                DropdownMenuItem(
                  value: _DateTool.difference,
                  child: Text(l.dateDifference),
                ),
                DropdownMenuItem(
                  value: _DateTool.offset,
                  child: Text(l.addDays),
                ),
              ],
              onChanged: (tool) {
                if (tool != null) setState(() => _tool = tool);
              },
            ),
            ListTile(
              title: Text(_tool == _DateTool.age ? l.birthDate : l.startDate),
              subtitle: Text(material.formatMediumDate(_start)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () => _pick(start: true),
            ),
            if (_tool == _DateTool.offset)
              ToolField(
                label: l.days,
                controller: _days,
                onChanged: (_) => setState(() {}),
                integer: true,
              )
            else
              ListTile(
                title: Text(l.endDate),
                subtitle: Text(material.formatMediumDate(_end)),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: () => _pick(start: false),
              ),
            ToolResult(_result(l, material)),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () async {
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const NumericToolsPage(financial: false),
                  ),
                );
              },
              child: Text(l.bmiAndChange),
            ),
          ],
        ),
      ),
    );
  }
}
