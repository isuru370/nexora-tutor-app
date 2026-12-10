import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';

/// Replaces the counter test from `flutter create` (there is no MyApp here).
void main() {
  Widget wrap(Widget child) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: Center(child: child)),
      );

  testWidgets('ErrorBox shows the message', (tester) async {
    await tester.pumpWidget(wrap(const ErrorBox('Wrong code. 4 tries left.')));

    expect(find.text('Wrong code. 4 tries left.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('LoadingButton shows a spinner and cannot be tapped while loading', (tester) async {
    var taps = 0;

    await tester.pumpWidget(wrap(LoadingButton(label: 'Save class', loading: false, onPressed: () => taps++)));
    await tester.tap(find.text('Save class'));
    expect(taps, 1);

    await tester.pumpWidget(wrap(LoadingButton(label: 'Save class', loading: true, onPressed: () => taps++)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Save class'), findsNothing);

    await tester.tap(find.byType(FilledButton));
    expect(taps, 1);
  });
}
