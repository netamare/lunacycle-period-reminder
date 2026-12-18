# Firebase authentication setup

Authentication is backed by Firebase Auth. No Firebase project configuration is
included in this checkout, so the app keeps users on the welcome/auth screens
and shows setup guidance until a real Firebase project is configured.

1. Create or select a Firebase project and add the LunaCycle Android, iOS, and
   web apps with the identifiers used by this project.
2. In **Authentication → Sign-in method**, enable **Email/Password** and
   **Google**. Add the deployed web hosts to **Authorized domains**.
3. For Android, place the matching `google-services.json` in `android/app/`.
   The Google Services Gradle plugin is applied only when that file exists. Add
   the debug and release SHA-1/SHA-256 fingerprints to the Android Firebase
   app. Google sign-in uses the web OAuth client as its server client ID.
4. For iOS and macOS, add the matching `GoogleService-Info.plist` to the Runner
   target and ensure its URL scheme is included. Set the app bundle identifiers
   to match the Firebase apps.
5. For web, pass the Firebase web app values at build/run time:

   ```text
   --dart-define=FIREBASE_API_KEY=...
   --dart-define=FIREBASE_APP_ID=...
   --dart-define=FIREBASE_MESSAGING_SENDER_ID=...
   --dart-define=FIREBASE_PROJECT_ID=...
   --dart-define=FIREBASE_AUTH_DOMAIN=...
   ```

   When needed, provide `GOOGLE_CLIENT_ID` and `GOOGLE_SERVER_CLIENT_ID` dart
   defines for the native Google Sign-In SDKs.

After configuration, rebuild the app. Email/password account creation, login,
Google sign-in and password recovery use Firebase Auth; the dashboard is
available only while Firebase reports an authenticated user.
