import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/utils/card_number.dart';

/// "Type the card number" popup (a card with a damaged QR).
/// Returns the card number ("SA041"), or null when cancelled / not valid.
///
/// The popup owns its text box, so nothing is thrown away while it is still
/// closing (that crashed with "Duplicate GlobalKeys").
Future<String?> askCardNumber(BuildContext context, {String title = 'Card number', String button = 'Open'}) async {
  final typed = await showDialog<String>(
    context: context,
    builder: (_) => _CardNumberDialog(title: title, button: button),
  );
  return CardNumber.normalize(typed);
}

class _CardNumberDialog extends StatefulWidget {
  const _CardNumberDialog({required this.title, required this.button});

  final String title;
  final String button;

  @override
  State<_CardNumberDialog> createState() => _CardNumberDialogState();
}

class _CardNumberDialogState extends State<_CardNumberDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('card-number'),
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(hintText: 'e.g. SA016'),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(widget.button),
        ),
      ],
    );
  }
}
