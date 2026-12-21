import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/utils/card_number.dart';

/// Scan the printed student QR card. Returns the card number.
class CardScannerPage extends StatefulWidget {
  const CardScannerPage({super.key});

  @override
  State<CardScannerPage> createState() => _CardScannerPageState();
}

class _CardScannerPageState extends State<CardScannerPage> {
  final _controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _done = false;
  DateTime? _warnedAt;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;

    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue ?? '';
      final number = CardNumber.fromQr(raw);
      if (number != null) {
        _done = true;
        Navigator.pop(context, number);
        return;
      }

      // Some other QR code: say so (not more than once in 3 seconds)
      final now = DateTime.now();
      if (raw.trim().isNotEmpty && (_warnedAt == null || now.difference(_warnedAt!).inSeconds >= 3)) {
        _warnedAt = now;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('මෙය Nexora Tutor කාඩ්පතක් නොවේ. (Not a Nexora Tutor card)')));
      }
    }
  }

  /// No QR (damaged card): type the number on it
  Future<void> _type() async {
    final controller = TextEditingController();
    final number = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Card number'),
        content: TextField(
          key: const Key('card-number'),
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'e.g. SA016'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Open'),
          ),
        ],
      ),
    );
    controller.dispose();
    final card = CardNumber.normalize(number);
    if (card == null || !mounted || _done) return;
    _done = true;
    Navigator.pop(context, card);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan the ID card'),
        actions: [
          IconButton(
            key: const Key('type-card'),
            tooltip: 'Type the card number',
            onPressed: _type,
            icon: const Icon(Icons.keyboard_outlined),
          ),
          IconButton(
            tooltip: 'Torch',
            onPressed: () => _controller.toggleTorch(),
            icon: const Icon(Icons.flashlight_on_outlined),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          // Frame to aim with
          Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.cyan, width: 3),
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          const Positioned(
            bottom: 48,
            child: Text(
              'Hold the QR code inside the frame\nor tap ⌨ to type the number',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
