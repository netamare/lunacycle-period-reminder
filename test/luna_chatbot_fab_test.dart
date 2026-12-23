import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunacycle/core/widgets/luna_avatar.dart';
import 'package:lunacycle/core/widgets/luna_chatbot_fab.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _host({double keyboardInset = 0}) => ProviderScope(
  child: MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(viewInsets: EdgeInsets.only(bottom: keyboardInset)),
      child: child ?? const SizedBox.shrink(),
    ),
    home: const Scaffold(floatingActionButton: LunaChatbotFab()),
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows the Luna AI button with an accessible label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();

    expect(find.byType(LunaAvatar), findsOneWidget);
    expect(find.bySemanticsLabel('Open Luna AI Assistant'), findsOneWidget);
    expect(find.byType(Tooltip), findsWidgets);

    semantics.dispose();
  });

  testWidgets('hides while the keyboard is open', (tester) async {
    await tester.pumpWidget(_host(keyboardInset: 320));
    await tester.pumpAndSettle();

    expect(find.byType(LunaAvatar), findsNothing);
  });
}
