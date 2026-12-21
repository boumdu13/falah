import 'package:flutter_test/flutter_test.dart';
import 'package:falah/main.dart';
void main() {
testWidgets('Falah app smoke test', (WidgetTester tester) async {
await tester.pumpWidget(const FalahApp(initialLang: 'ar'));
expect(find.text('فلاح'), findsOneWidget);
});
}
