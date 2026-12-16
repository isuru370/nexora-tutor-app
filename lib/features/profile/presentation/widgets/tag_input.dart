import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';

/// Several values: chips + a field (type, then Enter or "Add").
/// Used for the subjects and grades a tutor teaches.
class TagInput extends StatefulWidget {
  const TagInput({
    super.key,
    required this.label,
    required this.values,
    required this.onChanged,
    this.hint,
    this.chipPrefix = '',
    this.suggestions = const [],
    this.keyboardType,
  });

  final String label;
  final List<String> values;
  final ValueChanged<List<String>> onChanged;
  final String? hint;

  /// e.g. "Grade " for the grades chips
  final String chipPrefix;

  /// Quick picks not added yet
  final List<String> suggestions;
  final TextInputType? keyboardType;

  @override
  State<TagInput> createState() => _TagInputState();
}

class _TagInputState extends State<TagInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add([String? value]) {
    final text = (value ?? _controller.text).trim();
    _controller.clear();
    if (text.isEmpty) return;
    if (widget.values.any((v) => v.toLowerCase() == text.toLowerCase())) return;
    widget.onChanged([...widget.values, text]);
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.suggestions
        .where((s) => !widget.values.any((v) => v.toLowerCase() == s.toLowerCase()))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
        const SizedBox(height: 8),
        if (widget.values.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final value in widget.values)
                InputChip(
                  label: Text('${widget.chipPrefix}$value'),
                  backgroundColor: AppColors.cyanLight,
                  side: BorderSide.none,
                  onDeleted: () => widget.onChanged(widget.values.where((v) => v != value).toList()),
                ),
            ],
          ),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          keyboardType: widget.keyboardType,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: _add,
          decoration: InputDecoration(
            hintText: widget.hint,
            isDense: true,
            suffixIcon: IconButton(
              tooltip: 'Add',
              icon: const Icon(Icons.add_circle, color: AppColors.cyanDark),
              onPressed: _add,
            ),
          ),
        ),
        if (left.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final s in left)
                ActionChip(
                  label: Text('+ ${widget.chipPrefix}$s'),
                  onPressed: () => _add(s),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
