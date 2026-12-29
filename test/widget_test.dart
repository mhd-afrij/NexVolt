import 'package:flutter_test/flutter_test.dart';
import 'package:nexvolt/app.dart';

void main() {
  testWidgets('App renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const NexvoltApp());

    // Initial route shows splash screen
    expect(find.text('NexVolt'), findsOneWidget);
    expect(find.text('Power your journey'), findsOneWidget);

    // Fast-forward to allow splash navigation to complete
    await tester.pump(const Duration(seconds: 5));

    // After splash, the app should navigate to either welcome or home depending on auth state
    // Since we're in test environment with no auth, it goes to welcome screen
    // Verify either welcome or home is visible
    final homeFound = find.text('Home').evaluate().isNotEmpty;
    final welcomeFound = find.text('NexVolt').evaluate().isNotEmpty;
    final languageFound = find.text('Select Language').evaluate().isNotEmpty;

    expect(homeFound || welcomeFound || languageFound, isTrue);
  });
}
