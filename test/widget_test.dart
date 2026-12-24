import 'package:flutter_test/flutter_test.dart';
import 'package:falah/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FalahApp(initialLang: 'fr', initialScale: 1.0));
  });
}
