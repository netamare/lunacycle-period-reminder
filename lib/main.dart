import 'dart:io';

import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'config/device_preview_config.dart';
import 'config/supabase_config.dart';
import 'config/supabase_config_error_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Use the native Android photo picker for profile pictures.
  if (Platform.isAndroid) {
    // ignore: invalid_use_of_visible_for_testing_member
    final pickerPlatform = ImagePicker.platform;
    if (pickerPlatform is ImagePickerAndroid) {
      pickerPlatform.useAndroidPhotoPicker = true;
    }
  }
  // Load local configuration first so normal `flutter run` needs no defines.
  try {
    await dotenv.load(fileName: '.env', isOptional: true);
  } on Object {
    // Missing or unreadable .env is reported by SupabaseConfig.load() below.
  }
  String? configError;
  try {
    final config = SupabaseConfig.load();
    await Supabase.initialize(
      url: config.url,
      publishableKey: config.publishableKey,
    );
  } on SupabaseConfigException catch (error) {
    configError = error.message;
  } on Object catch (error) {
    configError =
        'Supabase could not initialize. Check your internet connection and '
        '.env configuration. Details: $error';
  }
  if (configError != null) {
    runApp(LunaCycleConfigErrorApp(message: configError));
    return;
  }
  const app = ProviderScope(child: LunaCycleApp());
  runApp(
    kEnableDevicePreview
        ? DevicePreview(enabled: true, builder: (_) => app)
        : app,
  );
}
