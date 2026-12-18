import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dashboard/dashboard_screen.dart';
import 'routing/app_router.dart';

const lunaBackground = Color(0xFFFFF8FB);
const lunaPrimary = Color(0xFFC9A7EB);
const lunaSecondary = Color(0xFFF4BFD0);
const lunaText = Color(0xFF49364F);

class LunaCycleApp extends ConsumerWidget {
  const LunaCycleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'LunaCycle',
    debugShowCheckedModeBanner: false,
    locale: DevicePreview.locale(context),
    builder: DevicePreview.appBuilder,
    routerConfig: ref.watch(appRouterProvider),
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: lunaBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: lunaPrimary,
        primary: lunaPrimary,
        secondary: lunaSecondary,
        surface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: lunaBackground,
        foregroundColor: lunaText,
        elevation: 0,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: lunaText,
        selectionHandleColor: lunaPrimary,
      ),
    ),
  );
}

/// Kept as an independent destination so the existing dashboard and its tabs
/// remain intact while authentication is built separately.
class LunaCycleHome extends StatelessWidget {
  const LunaCycleHome({super.key});

  @override
  Widget build(BuildContext context) => const DashboardScreen();
}
