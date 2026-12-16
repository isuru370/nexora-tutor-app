import 'package:material_ui/material_ui.dart';

/// Asks for a new category name.
class ClassFormNewTypeDialog extends StatefulWidget {
  const ClassFormNewTypeDialog({super.key});

  @override
  State<ClassFormNewTypeDialog> createState() => _ClassFormNewTypeDialogState();
}

class _ClassFormNewTypeDialogState extends State<ClassFormNewTypeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New category'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        maxLength: 100,
        decoration: const InputDecoration(hintText: 'Group class', counterText: ''),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, _controller.text), child: const Text('Add')),
      ],
    );
  }
}
