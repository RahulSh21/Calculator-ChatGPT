import 'package:material_ui/material_ui.dart';

class ToolField extends StatelessWidget {
  const new({
    required this.label,
    required this.controller,
    this.onChanged,
    this.integer = false,
    this.keyboardType,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final bool integer;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType:
          keyboardType ??
          TextInputType.numberWithOptions(decimal: !integer, signed: true),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );
}

class ToolResult extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: SelectableText(text),
    ),
  );
}
