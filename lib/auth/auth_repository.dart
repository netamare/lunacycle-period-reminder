import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthUser {
  const AuthUser({required this.id, this.email, this.emailVerified = false});
  final String id;
  final String? email;
  final bool emailVerified;
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract interface class AuthRepository {
  Stream<AuthUser?> get authStateChanges;
  AuthUser? get currentUser;
  Future<AuthUser> signIn(String email, String password);
  Future<bool> signInWithGoogle();
  Future<AuthUser> register(String email, String password, String fullName);
  Future<void> sendPasswordReset(String email);
  Future<void> changePassword(String currentPassword, String newPassword);
  Future<void> updatePassword(String newPassword);
  Future<void> signOut();
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(),
);
final authStateProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges,
);

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({SupabaseClient? client}) : _client = client;
  SupabaseClient? _client;
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const authRedirectUrl = String.fromEnvironment(
    'SUPABASE_AUTH_REDIRECT_URL',
    defaultValue: 'com.example.lunacycle://auth-callback',
  );

  SupabaseClient get _supabase {
    if (_client != null) return _client!;
    if (supabaseUrl.isEmpty || publishableKey.isEmpty) {
      throw const AuthFailure(
        'Supabase is not configured. Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY using --dart-define.',
      );
    }
    try {
      return _client = Supabase.instance.client;
    } on Object {
      throw const AuthFailure(
        'Supabase is not initialized. Restart the app with its build-time configuration.',
      );
    }
  }

  AuthUser _map(User user) => AuthUser(
    id: user.id,
    email: user.email,
    emailVerified: user.emailConfirmedAt != null,
  );
  @override
  AuthUser? get currentUser {
    try {
      final user = _supabase.auth.currentUser;
      return user == null ? null : _map(user);
    } on Object {
      return null;
    }
  }

  @override
  Stream<AuthUser?> get authStateChanges => _supabase.auth.onAuthStateChange
      .map((event) => event.session == null ? null : _map(event.session!.user));

  @override
  Future<AuthUser> signIn(String email, String password) async {
    try {
      final result = await _supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = result.user;
      if (user == null || result.session == null) {
        throw const AuthFailure(
          'Sign-in did not create a session. Confirm your email, then try again.',
        );
      }
      if (user.emailConfirmedAt == null) {
        await _supabase.auth.signOut();
        throw const AuthFailure(
          'Please verify your email using the link we sent before signing in.',
        );
      }
      return _map(user);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(_message(e));
    } on Object {
      throw const AuthFailure(
        'Could not sign in. Check your connection and try again.',
      );
    }
  }

  /// Starts Google OAuth and returns whether the browser flow launched.
  /// The eventual authenticated session arrives through [authStateChanges].
  @override
  Future<bool> signInWithGoogle() async {
    try {
      return await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: authRedirectUrl,
      );
    } on AuthException catch (e) {
      throw AuthFailure(_message(e));
    } on Object {
      throw const AuthFailure(
        'Could not start Google sign-in. Please try again.',
      );
    }
  }

  @override
  Future<AuthUser> register(
    String email,
    String password,
    String fullName,
  ) async {
    try {
      final result = await _supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'onboarding_completed': false,
        },
        emailRedirectTo: authRedirectUrl.isEmpty ? null : authRedirectUrl,
      );
      final user = result.user;
      if (user == null) {
        throw const AuthFailure(
          'Supabase did not return an account. Please try again.',
        );
      }
      return _map(user);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(_message(e));
    } on Object {
      throw const AuthFailure(
        'Could not create your account. Check your connection and try again.',
      );
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: authRedirectUrl.isEmpty ? null : authRedirectUrl,
      );
    } on AuthException catch (e) {
      throw AuthFailure(_message(e));
    } on Object {
      throw const AuthFailure(
        'Could not send a recovery email. Check your connection and try again.',
      );
    }
  }

  @override
  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    final email = _supabase.auth.currentUser?.email;
    if (email == null) {
      throw const AuthFailure('Sign in again to change your password.');
    }
    try {
      await _supabase.auth.signInWithPassword(
        email: email,
        password: currentPassword,
      );
    } on AuthException catch (e) {
      final text = e.message.toLowerCase();
      if (text.contains('invalid login credentials') ||
          text.contains('invalid_credentials')) {
        throw const AuthFailure('Current password is incorrect.');
      }
      throw AuthFailure(_message(e));
    } on Object {
      throw const AuthFailure(
        'Could not verify your current password. Check your connection and try again.',
      );
    }
    await updatePassword(newPassword);
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    if (_supabase.auth.currentUser == null) {
      throw const AuthFailure(
        'Your reset session has expired. Request a new reset link.',
      );
    }
    try {
      await _supabase.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (e) {
      throw AuthFailure(_message(e));
    } on Object {
      throw const AuthFailure(
        'Could not update your password. Check your connection and try again.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } on AuthException catch (e) {
      throw AuthFailure(_message(e));
    } on Object {
      throw const AuthFailure('Could not sign out. Please try again.');
    }
  }

  String _message(AuthException e) {
    final text = e.message.toLowerCase();
    if (text.contains('already registered') ||
        text.contains('already exists')) {
      return 'An account already exists for this email.';
    }
    if (text.contains('invalid login credentials')) {
      return 'Email or password is incorrect.';
    }
    if (text.contains('email not confirmed')) {
      return 'Please verify your email using the link we sent before signing in.';
    }
    if (text.contains('password') &&
        (text.contains('weak') || text.contains('least'))) {
      return 'Choose a stronger password.';
    }
    if (text.contains('rate limit')) {
      return 'Too many attempts. Wait a moment and retry.';
    }
    if (text.contains('network') || text.contains('socket')) {
      return 'Check your internet connection and retry.';
    }
    return e.message;
  }
}
