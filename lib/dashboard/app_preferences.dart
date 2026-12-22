import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LunaPalette { pink, lavender, rose }

@immutable
class LunaAppearance {
  const LunaAppearance({
    this.themeMode = ThemeMode.light,
    this.palette = LunaPalette.pink,
    this.textScale = 1,
    this.reduceMotion = false,
    this.showWeeklyReport = true,
    this.showAffirmation = true,
    this.showFertileEstimate = true,
    this.showOvulationEstimate = true,
  });
  final ThemeMode themeMode;
  final LunaPalette palette;
  final double textScale;
  final bool reduceMotion;
  final bool showWeeklyReport;
  final bool showAffirmation;
  final bool showFertileEstimate;
  final bool showOvulationEstimate;

  Color get seed => switch (palette) {
    LunaPalette.pink => const Color(0xFFC98FAC),
    LunaPalette.lavender => const Color(0xFF9E83C1),
    LunaPalette.rose => const Color(0xFFBF718F),
  };

  LunaAppearance copyWith({
    ThemeMode? themeMode,
    LunaPalette? palette,
    double? textScale,
    bool? reduceMotion,
    bool? showWeeklyReport,
    bool? showAffirmation,
    bool? showFertileEstimate,
    bool? showOvulationEstimate,
  }) => LunaAppearance(
    themeMode: themeMode ?? this.themeMode,
    palette: palette ?? this.palette,
    textScale: textScale ?? this.textScale,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    showWeeklyReport: showWeeklyReport ?? this.showWeeklyReport,
    showAffirmation: showAffirmation ?? this.showAffirmation,
    showFertileEstimate: showFertileEstimate ?? this.showFertileEstimate,
    showOvulationEstimate: showOvulationEstimate ?? this.showOvulationEstimate,
  );
}

final lunaAppearanceProvider =
    StateNotifierProvider<LunaAppearanceController, LunaAppearance>(
      (ref) => LunaAppearanceController(),
    );

class LunaAppearanceController extends StateNotifier<LunaAppearance> {
  LunaAppearanceController() : super(const LunaAppearance()) {
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final mode = switch (p.getString('luna_appearance_mode')) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    final palette = switch (p.getString('luna_appearance_palette')) {
      'lavender' => LunaPalette.lavender,
      'rose' => LunaPalette.rose,
      _ => LunaPalette.pink,
    };
    state = LunaAppearance(
      themeMode: mode,
      palette: palette,
      textScale: (p.getDouble('luna_appearance_text_scale') ?? 1).clamp(
        .9,
        1.25,
      ),
      reduceMotion: p.getBool('luna_appearance_reduce_motion') ?? false,
      showWeeklyReport: p.getBool('luna_home_weekly_report') ?? true,
      showAffirmation: p.getBool('luna_home_affirmation') ?? true,
      showFertileEstimate: p.getBool('luna_show_fertile_estimate') ?? true,
      showOvulationEstimate: p.getBool('luna_show_ovulation_estimate') ?? true,
    );
  }

  Future<void> setThemeMode(ThemeMode value) async {
    state = state.copyWith(themeMode: value);
    final stored = switch (value) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    await (await SharedPreferences.getInstance()).setString(
      'luna_appearance_mode',
      stored,
    );
  }

  Future<void> setPalette(LunaPalette value) async {
    state = state.copyWith(palette: value);
    await (await SharedPreferences.getInstance()).setString(
      'luna_appearance_palette',
      value.name,
    );
  }

  Future<void> setTextScale(double value) async {
    final scale = value.clamp(.9, 1.25).toDouble();
    state = state.copyWith(textScale: scale);
    await (await SharedPreferences.getInstance()).setDouble(
      'luna_appearance_text_scale',
      scale,
    );
  }

  Future<void> setReduceMotion(bool value) async {
    state = state.copyWith(reduceMotion: value);
    await (await SharedPreferences.getInstance()).setBool(
      'luna_appearance_reduce_motion',
      value,
    );
  }

  Future<void> setShowWeeklyReport(bool value) async {
    state = state.copyWith(showWeeklyReport: value);
    await (await SharedPreferences.getInstance()).setBool(
      'luna_home_weekly_report',
      value,
    );
  }

  Future<void> setShowAffirmation(bool value) async {
    state = state.copyWith(showAffirmation: value);
    await (await SharedPreferences.getInstance()).setBool(
      'luna_home_affirmation',
      value,
    );
  }

  Future<void> setShowFertileEstimate(bool value) async {
    state = state.copyWith(showFertileEstimate: value);
    await (await SharedPreferences.getInstance()).setBool(
      'luna_show_fertile_estimate',
      value,
    );
  }

  Future<void> setShowOvulationEstimate(bool value) async {
    state = state.copyWith(showOvulationEstimate: value);
    await (await SharedPreferences.getInstance()).setBool(
      'luna_show_ovulation_estimate',
      value,
    );
  }
}

const lunaReminderLabels = <String, String>{
  'period': 'Period reminder',
  'fertile': 'Fertile-window reminder',
  'water': 'Water reminder',
  'sleep': 'Sleep reminder',
  'medication': 'Medication reminder',
  'checkin': 'Daily wellness check-in',
};

final reminderSettingsRevisionProvider = StateProvider<int>((ref) => 0);

/// Selected bottom-navigation tab for the dashboard shell.
final dashboardTabProvider = StateProvider<int>((ref) => 0);
