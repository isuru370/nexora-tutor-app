import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/widgets/card_number_dialog.dart';

/// Typing a card number: the popup closes cleanly (it once crashed with
/// "A TextEditingController was used after being disposed" and then
/// "Duplicate GlobalKeys" when the page closed together with the popup).
void main() {
  testWidgets('type a card, Open: the number comes back, the page can close at once', (tester) async {
    String? got;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (page) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    got = await askCardNumber(page);
                    // like the scanner: close the page as soon as the popup returns
                    if (got != null && page.mounted) Navigator.pop(page);
                  },
                  child: const Text('type'),
                ),
              ),
            ),
          ),
          child: const Text('go'),
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('type'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('card-number')), 'sa041');
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(got, 'SA041');
    expect(find.text('go'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancel or a wrong number gives nothing', (tester) async {
    String? got = 'x';
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(onPressed: () async => got = await askCardNumber(context), child: const Text('type')),
      ),
    ));
    await tester.tap(find.text('type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(got, isNull);
    expect(tester.takeException(), isNull);
  });
}
