import 'package:flutter_dotenv/flutter_dotenv.dart';

class SupabaseConfigException implements Exception {
  const SupabaseConfigException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Reads Supabase settings from `.env` first, then from `--dart-define`
/// values so existing build commands keep working.
class SupabaseConfig {
  const SupabaseConfig({
    required this.url,
    required this.publishableKey,
    required this.authRedirectUrl,
  });

  final String url;
  final String publishableKey;
  final String authRedirectUrl;

  static const defaultAuthRedirectUrl =
      'com.example.lunacycle://auth-callback';

  static String _read(String name) {
    final fromEnvFile = dotenv.maybeGet(name)?.trim();
    if (fromEnvFile != null && fromEnvFile.isNotEmpty) return fromEnvFile;
    return switch (name) {
      'SUPABASE_URL' => const String.fromEnvironment('SUPABASE_URL'),
      'SUPABASE_PUBLISHABLE_KEY' => const String.fromEnvironment(
        'SUPABASE_PUBLISHABLE_KEY',
      ),
      'SUPABASE_AUTH_REDIRECT_URL' => const String.fromEnvironment(
        'SUPABASE_AUTH_REDIRECT_URL',
        defaultValue: defaultAuthRedirectUrl,
      ),
      _ => '',
    };
  }

  /// Auth callback URL used by Google OAuth and email links.
  static String get redirectUrl => _read('SUPABASE_AUTH_REDIRECT_URL');

  /// Loads and validates Supabase settings. Throws [SupabaseConfigException]
  /// with a clear message when settings are missing or invalid.
  static SupabaseConfig load() {
    return validate(
      url: _read('SUPABASE_URL'),
      publishableKey: _read('SUPABASE_PUBLISHABLE_KEY'),
      authRedirectUrl: redirectUrl,
    );
  }

  static SupabaseConfig validate({
    required String url,
    required String publishableKey,
    String authRedirectUrl = defaultAuthRedirectUrl,
  }) {
    final cleanUrl = url.trim();
    final cleanKey = publishableKey.trim();
    final cleanRedirect = authRedirectUrl.trim();

    if (cleanUrl.isEmpty || cleanKey.isEmpty) {
      throw const SupabaseConfigException(
        'Supabase is not configured. Copy .env.example to .env in the project root, '
        'then set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY.',
      );
    }
    if (cleanUrl.contains('YOUR_') ||
        cleanKey.contains('YOUR_') ||
        cleanKey.toLowerCase().contains('your_')) {
      throw const SupabaseConfigException(
        'Supabase configuration still contains placeholder values. '
        'Put your real project URL and publishable key in .env.',
      );
    }
    final uri = Uri.tryParse(cleanUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        !cleanUrl.startsWith('https://')) {
      throw const SupabaseConfigException(
        'SUPABASE_URL in .env is not valid. Use your project URL, '
        'for example https://your-project.supabase.co.',
      );
    }
    if (cleanKey.startsWith('sb_secret_') ||
        cleanKey.contains('service_role')) {
      throw const SupabaseConfigException(
        'SUPABASE_PUBLISHABLE_KEY must be the publishable key, '
        'not a secret or service-role key.',
      );
    }
    return SupabaseConfig(
      url: cleanUrl,
      publishableKey: cleanKey,
      authRedirectUrl: cleanRedirect.isEmpty
          ? defaultAuthRedirectUrl
          : cleanRedirect,
    );
  }
}
