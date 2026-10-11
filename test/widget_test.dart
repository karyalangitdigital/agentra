import 'package:flutter_test/flutter_test.dart';
import 'package:agentra/main.dart';
import 'package:agentra/services/locale_service.dart';

void main() {
  testWidgets('Smart AI Companion app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AgentraApp(isLoggedIn: false));
    await tester.pumpAndSettle();
    expect(find.text(LocaleService.tr('onboarding_headline')), findsOneWidget);
  });
}
