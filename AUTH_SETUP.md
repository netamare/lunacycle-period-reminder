# Supabase authentication setup

LunaCycle uses Supabase Auth for email and password accounts. Supabase settings live in a local `.env` file in the project root:

```text
SUPABASE_URL=https://YOUR_PROJECT.supabase.co
SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

Copy `.env.example` to `.env` and fill in your values. `.env` is ignored by Git, so credentials are not committed. Then run the app normally:

```text
flutter run -d 09956373A9000103
```

`--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...` is still supported as a fallback when no `.env` file is present. The publishable key is intended for client apps; never put a secret or service-role key in the app.

Android's callback is `com.example.lunacycle://auth-callback`, matching `applicationId` in `android/app/build.gradle.kts` and the `VIEW` intent filter in `AndroidManifest.xml`. The app uses this as the default `SUPABASE_AUTH_REDIRECT_URL` for email verification, password recovery, and Google OAuth. Add this exact URL to **Authentication → URL Configuration → Redirect URLs**. It can be overridden at build time with `--dart-define=SUPABASE_AUTH_REDIRECT_URL=...` only if the platform deep-link registration is changed to match.

For Google OAuth, enable the Google provider under **Authentication → Providers** and configure its Google client credentials. The OAuth method launches the provider flow and auth state updates when Supabase returns to the registered callback.

In Supabase Dashboard, open **Authentication → Providers → Email** and enable email/password. Set **Confirm email** on to require verification. Set the **Site URL** and add each app/web callback URL under **Authentication → URL Configuration → Redirect URLs**. Configure SMTP under **Authentication → SMTP Settings** for reliable production verification and password recovery email delivery. For local development, Supabase's default mail service has delivery limits.

New accounts with confirmation enabled are told to verify their address and remain on the registration screen. After clicking the email link, users can log in; unverified accounts cannot enter the dashboard. Password recovery sends Supabase's reset email.

Firebase Core remains a dependency because other project features may use Firebase. Firebase Auth and Google Sign-In are removed.


