import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunacycle/app.dart';
import 'package:lunacycle/auth/auth_repository.dart';
import 'package:lunacycle/routing/app_router.dart';
import 'package:lunacycle/routing/app_routes.dart';

class _FakeAuthRepository implements AuthRepository {
  final _changes = StreamController<AuthUser?>.broadcast();
  AuthUser? user;
  String? failureMessage;
  int googleAttempts = 0;

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> get authStateChanges async* {
    yield user;
    yield* _changes.stream;
  }

  Future<AuthUser> _authenticate() async {
    if (failureMessage != null) throw AuthFailure(failureMessage!);
    user = const AuthUser(id: 'test-user', email: 'luna@example.com');
    _changes.add(user);
    return user!;
  }

  @override
  Future<AuthUser> signIn(String email, String password) => _authenticate();

  @override
  Future<AuthUser> register(String email, String password, String fullName) =>
      _authenticate();

  @override
  Future<AuthUser> signInWithGoogle() {
    googleAttempts++;
    return _authenticate();
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (failureMessage != null) throw AuthFailure(failureMessage!);
  }

  @override
  Future<void> signOut() async {
    user = null;
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}

Future<void> _pumpApp(
  WidgetTester tester,
  _FakeAuthRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
      child: const LunaCycleApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('registration creates an account and opens the dashboard', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await _pumpApp(tester, repository);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Luna Example');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'luna@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'Moonlight8!');
    await tester.enterText(find.byType(TextFormField).at(3), 'Moonlight8!');
    await tester.ensureVisible(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).first);
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(repository.user, isNotNull);
    expect(find.text('Your cycle, in rhythm'), findsOneWidget);
    await repository.dispose();
  });

  testWidgets('login authenticates and opens the dashboard', (tester) async {
    final repository = _FakeAuthRepository();
    await _pumpApp(tester, repository);
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'luna@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Moonlight8!');
    await tester.ensureVisible(find.text('Log in'));
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Your cycle, in rhythm'), findsOneWidget);
    await repository.dispose();
  });

  testWidgets(
    'Google action delegates to auth and opens dashboard on success',
    (tester) async {
      final repository = _FakeAuthRepository();
      await _pumpApp(tester, repository);
      await tester.tap(find.text('I already have an account'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continue with Google'));
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(repository.googleAttempts, 1);
      expect(find.text('Your cycle, in rhythm'), findsOneWidget);
      await repository.dispose();
    },
  );

  testWidgets('Google setup errors are shown without signing in', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..failureMessage = 'Google sign-in is not configured for this app.';
    await _pumpApp(tester, repository);
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(repository.googleAttempts, 1);
    expect(find.text('Your cycle, in rhythm'), findsNothing);
    expect(
      find.text('Google sign-in is not configured for this app.'),
      findsOneWidget,
    );
    await repository.dispose();
  });

  testWidgets('auth errors remain visible and do not open the dashboard', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..failureMessage = 'Firebase is not configured for this app.';
    await _pumpApp(tester, repository);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Luna Example');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'luna@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'Moonlight8!');
    await tester.enterText(find.byType(TextFormField).at(3), 'Moonlight8!');
    await tester.ensureVisible(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).first);
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Your cycle, in rhythm'), findsNothing);
    expect(
      find.text('Firebase is not configured for this app.'),
      findsOneWidget,
    );
    await repository.dispose();
  });

  testWidgets('dashboard redirects to welcome while signed out', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await _pumpApp(tester, repository);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LunaCycleApp)),
    );
    container.read(appRouterProvider).go(AppRoutes.dashboard);
    await tester.pumpAndSettle();
    expect(find.text('A softer way to\nunderstand your cycle'), findsOneWidget);
    await repository.dispose();
  });

  testWidgets('dashboard tabs still navigate after authentication', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await _pumpApp(tester, repository);
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'luna@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Moonlight8!');
    await tester.ensureVisible(find.text('Log in'));
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calendar').last);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Calendar is coming soon. Your LunaCycle tools will appear here.',
      ),
      findsOneWidget,
    );
    await repository.dispose();
  });

  test('route constants keep dashboard and auth paths stable', () {
    expect(AppRoutes.dashboard, '/dashboard');
    expect(AppRoutes.login, '/login');
    expect(AppRoutes.register, '/register');
  });

  test('missing Firebase setup returns a configuration error', () async {
    final repository = FirebaseAuthRepository();
    await expectLater(
      repository.signIn('luna@example.com', 'Moonlight8!'),
      throwsA(
        isA<AuthFailure>().having(
          (failure) => failure.message,
          'message',
          contains('Firebase is not configured'),
        ),
      ),
    );
  });
}
