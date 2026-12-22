import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/device_preview_config.dart';
import 'dashboard/dashboard_screen.dart';
import 'dashboard/app_preferences.dart';
import 'routing/app_router.dart';

const lunaBackground = Color(0xFFFFF8FB);
const lunaPrimary = Color(0xFFC9A7EB);
const lunaSecondary = Color(0xFFF4BFD0);
const lunaText = Color(0xFF49364F);

class LunaCycleApp extends ConsumerWidget {
  const LunaCycleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(lunaAppearanceProvider);
    final theme = _lunaTheme(appearance.seed);
    final darkTheme = _lunaTheme(appearance.seed, dark: true);
    return MaterialApp.router(
      title: 'LunaCycle',
      debugShowCheckedModeBanner: false,
      locale: kEnableDevicePreview ? DevicePreview.locale(context) : null,
      builder: (context, child) {
        final body = TickerMode(
          enabled: !appearance.reduceMotion,
          child: MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(appearance.textScale)),
            child: child ?? const SizedBox.shrink(),
          ),
        );
        // Use the real device dimensions unless preview is explicitly enabled.
        return kEnableDevicePreview
            ? DevicePreview.appBuilder(context, body)
            : body;
      },
      routerConfig: ref.watch(appRouterProvider),
      theme: theme,
      darkTheme: darkTheme,
      themeMode: appearance.themeMode,
    );
  }
}

ThemeData _lunaTheme(Color seed, {bool dark = false}) => ThemeData(
  useMaterial3: true,
  brightness: dark ? Brightness.dark : Brightness.light,
  scaffoldBackgroundColor: dark ? const Color(0xFF211B29) : lunaBackground,
  colorScheme: ColorScheme.fromSeed(
    seedColor: seed,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: seed,
    secondary: dark ? const Color(0xFFCC9EB8) : lunaSecondary,
    surface: dark ? const Color(0xFF302738) : Colors.white,
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: dark ? const Color(0xFF211B29) : lunaBackground,
    foregroundColor: dark ? const Color(0xFFF7EDF8) : lunaText,
    elevation: 0,
  ),
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: lunaText,
    selectionHandleColor: lunaPrimary,
  ),
);

/// Kept as an independent destination so the existing dashboard and its tabs
/// remain intact while authentication is built separately.
class LunaCycleHome extends StatelessWidget {
  const LunaCycleHome({super.key});

  @override
  Widget build(BuildContext context) => const DashboardScreen();
}
