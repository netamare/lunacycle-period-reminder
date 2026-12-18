import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

void main() {
  runApp(
    DevicePreview(
      enabled: kDebugMode,
      builder: (_) => const ProviderScope(child: LunaCycleApp()),
    ),
  );
}
