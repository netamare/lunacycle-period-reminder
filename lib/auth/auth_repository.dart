import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthUser {
  const AuthUser({required this.id, this.email});
  final String id;
  final String? email;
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
  Future<AuthUser> register(String email, String password, String fullName);
  Future<AuthUser> signInWithGoogle();
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(),
);

final authStateProvider = StreamProvider<AuthUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

/// Firebase values can be supplied with `--dart-define`; native apps may use
/// their usual Google services plist or JSON configuration instead.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({firebase.FirebaseAuth? auth}) : _auth = auth;

  firebase.FirebaseAuth? _auth;
  Future<firebase.FirebaseAuth>? _initializeFuture;
  bool _googleInitialized = false;

  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const _storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const _googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
  static const _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  @override
  Stream<AuthUser?> get authStateChanges async* {
    final auth = await _readyAuth();
    yield* auth.authStateChanges().map(_mapUser);
  }

  @override
  AuthUser? get currentUser {
    try {
      return _mapUser((_auth ?? firebase.FirebaseAuth.instance).currentUser);
    } on Object {
      return null;
    }
  }

  Future<firebase.FirebaseAuth> _readyAuth() =>
      _initializeFuture ??= _initializeFirebase();

  Future<firebase.FirebaseAuth> _initializeFirebase() async {
    if (_auth != null) return _auth!;
    try {
      if (Firebase.apps.isEmpty) {
        final options = _optionsFromDefines();
        if (kIsWeb && options == null) {
          throw const AuthFailure(
            'Firebase is not configured for web. Add your Firebase web app '
            'values as FIREBASE_API_KEY, FIREBASE_APP_ID, '
            'FIREBASE_MESSAGING_SENDER_ID and FIREBASE_PROJECT_ID dart defines, '
            'then enable Email/Password and Google in Firebase Authentication.',
          );
        }
        await Firebase.initializeApp(options: options);
      }
      _auth = firebase.FirebaseAuth.instance;
      return _auth!;
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      throw AuthFailure(
        'Firebase is not configured for this app. Add the Firebase project '
        'configuration (GoogleService-Info.plist / google-services.json or '
        'FlutterFire options), enable Email/Password and Google providers, '
        'then rebuild. Details: $error',
      );
    }
  }

  FirebaseOptions? _optionsFromDefines() {
    final values = [_apiKey, _appId, _messagingSenderId, _projectId];
    if (values.every((value) => value.isEmpty)) return null;
    if (values.any((value) => value.isEmpty)) {
      throw const AuthFailure(
        'Firebase configuration is incomplete. Provide FIREBASE_API_KEY, '
        'FIREBASE_APP_ID, FIREBASE_MESSAGING_SENDER_ID and FIREBASE_PROJECT_ID.',
      );
    }
    return FirebaseOptions(
      apiKey: _apiKey,
      appId: _appId,
      messagingSenderId: _messagingSenderId,
      projectId: _projectId,
      authDomain: _authDomain.isEmpty
          ? '$_projectId.firebaseapp.com'
          : _authDomain,
      storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
    );
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    try {
      final result = await (await _readyAuth()).signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _requiredUser(result.user);
    } on AuthFailure {
      rethrow;
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error));
    } on Object catch (error) {
      throw AuthFailure('Could not sign in. Please try again. Details: $error');
    }
  }

  @override
  Future<AuthUser> register(
    String email,
    String password,
    String fullName,
  ) async {
    try {
      final auth = await _readyAuth();
      final result = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      try {
        await result.user?.updateDisplayName(fullName.trim());
      } on firebase.FirebaseAuthException {
        // Account creation already succeeded. A profile-label failure should
        // not keep an authenticated user on the registration form.
      }
      return _requiredUser(result.user);
    } on AuthFailure {
      rethrow;
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error));
    } on Object catch (error) {
      throw AuthFailure(
        'Could not create your account. Please try again. Details: $error',
      );
    }
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    final auth = await _readyAuth();
    if (kIsWeb) {
      try {
        final result = await auth.signInWithPopup(
          firebase.GoogleAuthProvider(),
        );
        return _requiredUser(result.user);
      } on firebase.FirebaseAuthException catch (error) {
        throw AuthFailure(_messageForGoogle(error));
      } on Object catch (error) {
        throw AuthFailure(
          'Google sign-in could not start. Check your Firebase web app and '
          'authorized domains. Details: $error',
        );
      }
    }

    if (!{
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }.contains(defaultTargetPlatform)) {
      throw const AuthFailure(
        'Google sign-in is available on Android, iOS, macOS and web. This '
        'platform does not have a Google sign-in provider configured.',
      );
    }

    try {
      final google = GoogleSignIn.instance;
      if (!_googleInitialized) {
        await google.initialize(
          clientId: _googleClientId.isEmpty ? null : _googleClientId,
          serverClientId: _googleServerClientId.isEmpty
              ? null
              : _googleServerClientId,
        );
        _googleInitialized = true;
      }
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailure(
          'Google did not return an ID token. Check the OAuth client IDs and '
          'Android SHA fingerprints / iOS URL scheme in Firebase.',
        );
      }
      final credential = firebase.GoogleAuthProvider.credential(
        idToken: idToken,
      );
      final result = await auth.signInWithCredential(credential);
      return _requiredUser(result.user);
    } on AuthFailure {
      rethrow;
    } on GoogleSignInException catch (error) {
      switch (error.code) {
        case GoogleSignInExceptionCode.canceled:
          throw const AuthFailure('Google sign-in was canceled.');
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          throw AuthFailure(
            'Google sign-in is misconfigured. Add the Android/iOS OAuth '
            'client IDs, package name and signing SHA fingerprints, then '
            'enable Google in Firebase. ${error.description ?? ''}',
          );
        default:
          throw AuthFailure(
            'Google sign-in could not complete. ${error.description ?? error}',
          );
      }
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthFailure(_messageForGoogle(error));
    } on Object catch (error) {
      throw AuthFailure(
        'Google sign-in is not configured. Add the Google OAuth client IDs, '
        'register this app in Firebase, and enable Google under '
        'Authentication → Sign-in method. Details: $error',
      );
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await (await _readyAuth()).sendPasswordResetEmail(email: email.trim());
    } on AuthFailure {
      rethrow;
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error));
    } on Object catch (error) {
      throw AuthFailure(
        'Could not send a recovery email. Please try again. Details: $error',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      final auth = await _readyAuth();
      await auth.signOut();
      if (!kIsWeb && _googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } on AuthFailure {
      rethrow;
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error));
    } on Object catch (error) {
      throw AuthFailure('Could not sign out. Please try again. $error');
    }
  }

  static AuthUser? _mapUser(firebase.User? user) =>
      user == null ? null : AuthUser(id: user.uid, email: user.email);

  static AuthUser _requiredUser(firebase.User? user) {
    if (user == null) {
      throw const AuthFailure(
        'Authentication completed without a user profile. Please try again.',
      );
    }
    return AuthUser(id: user.uid, email: user.email);
  }

  static String _messageFor(firebase.FirebaseAuthException error) =>
      switch (error.code) {
        'email-already-in-use' => 'An account already exists for this email.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' => 'Choose a stronger password.',
        'user-disabled' => 'This account is disabled. Contact support.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' => 'Email or password is incorrect.',
        'too-many-requests' => 'Too many attempts. Wait a moment and retry.',
        'network-request-failed' => 'Check your internet connection and retry.',
        'operation-not-allowed' =>
          'Email/Password sign-in is disabled in Firebase Authentication.',
        'configuration-not-found' =>
          'Firebase Authentication is not configured for this app.',
        _ => error.message ?? 'Authentication failed (${error.code}).',
      };

  static String _messageForGoogle(
    firebase.FirebaseAuthException error,
  ) => switch (error.code) {
    'operation-not-allowed' =>
      'Google sign-in is disabled. Enable Google under Firebase Authentication → Sign-in method.',
    'unauthorized-domain' =>
      'This web domain is not authorized in Firebase Authentication.',
    'account-exists-with-different-credential' =>
      'An account already exists with another sign-in method for this email.',
    'network-request-failed' => 'Check your internet connection and retry.',
    _ => error.message ?? 'Google sign-in failed (${error.code}).',
  };
}
