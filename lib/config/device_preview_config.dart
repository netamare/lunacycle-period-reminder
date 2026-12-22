import 'package:flutter/foundation.dart';

/// Device Preview is OFF by default so the app always uses the real device
/// screen. It can be turned on only in local debug builds with:
/// `flutter run --dart-define=ENABLE_DEVICE_PREVIEW=true`
const bool kEnableDevicePreview =
    kDebugMode && bool.fromEnvironment('ENABLE_DEVICE_PREVIEW');
