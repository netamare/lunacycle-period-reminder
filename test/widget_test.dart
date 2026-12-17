// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:lunacycle/app.dart';

void main() {
  testWidgets('dashboard is visible at launch and all tabs navigate', (WidgetTester tester) async {
    await tester.pumpWidget(const LunaCycleApp());

    expect(find.text('Your cycle, in rhythm'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);

    for (final tab in ['Calendar', 'Tracking', 'Insights', 'Profile']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(find.text('$tab is coming soon. Your LunaCycle tools will appear here.'), findsOneWidget);
    }

    await tester.tap(find.text('Dashboard').last);
    await tester.pumpAndSettle();
    expect(find.text('Your cycle, in rhythm'), findsOneWidget);
  });
}
