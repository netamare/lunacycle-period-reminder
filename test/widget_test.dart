import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lunacycle/app.dart';
import 'package:lunacycle/auth/auth_repository.dart';
import 'package:lunacycle/routing/app_router.dart';
import 'package:lunacycle/routing/app_routes.dart';

class FakeAuth implements AuthRepository {
  final events = StreamController<AuthUser?>.broadcast();
  AuthUser? user;
  @override
  AuthUser? get currentUser => user;
  @override
  Stream<AuthUser?> get authStateChanges async* {
    yield user;
    yield* events.stream;
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    user = const AuthUser(
      id: 'u',
      email: 'luna@example.com',
      emailVerified: true,
    );
    events.add(user);
    return user!;
  }

  @override
  Future<bool> signInWithGoogle() async => throw UnimplementedError();

  @override
  Future<AuthUser> register(
    String email,
    String password,
    String fullName,
  ) async => const AuthUser(id: 'u', email: 'luna@example.com');
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {}
  @override
  Future<void> updatePassword(String newPassword) async {}
  @override
  Future<void> signOut() async {
    user = null;
    events.add(null);
  }
}

void main() {
  testWidgets(
    'registration prompts email verification and does not open dashboard',
    (tester) async {
      final auth = FakeAuth();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(auth)],
          child: const LunaCycleApp(),
        ),
      );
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
      expect(find.textContaining('verify your email'), findsOneWidget);
      expect(find.text('Your cycle, in rhythm'), findsNothing);
      await auth.events.close();
    },
  );

  testWidgets('dashboard redirects to login when signed out', (tester) async {
    final auth = FakeAuth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: const LunaCycleApp(),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LunaCycleApp)),
    );
    container.read(appRouterProvider).go(AppRoutes.dashboard);
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    await auth.events.close();
  });

  testWidgets('login, logout, and restored session route correctly', (
    tester,
  ) async {
    final auth = FakeAuth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: const LunaCycleApp(),
      ),
    );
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
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    await auth.events.close();

    final restored = FakeAuth()
      ..user = const AuthUser(
        id: 'persisted',
        email: 'luna@example.com',
        emailVerified: true,
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(restored)],
        child: const LunaCycleApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your cycle, in rhythm'), findsOneWidget);
    await restored.events.close();
  });
}
