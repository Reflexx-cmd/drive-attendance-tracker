import 'dart:async' show unawaited;
import 'dart:ui' show Brightness, PlatformDispatcher;

import 'package:flutter/widgets.dart' show GlobalKey, ValueNotifier;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/theme_fade.dart';

const _key = 'themeMode';

/// Current appearance. Saved on this phone only, never in the Drive backup.
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);

SharedPreferences? _prefs;

ThemeMode parseThemeMode(String? name) => switch (name) {
  'light' => ThemeMode.light,
  'dark' => ThemeMode.dark,
  _ => ThemeMode.system,
};

/// Call once before runApp.
void loadThemeMode(SharedPreferences prefs) {
  _prefs = prefs;
  themeMode.value = parseThemeMode(prefs.getString(_key));
}

/// The fade layer around the app. Set in `app.dart`.
final themeFadeKey = GlobalKey<ThemeFadeState>();

Brightness _brightnessOf(ThemeMode mode) => switch (mode) {
  ThemeMode.light => Brightness.light,
  ThemeMode.dark => Brightness.dark,
  ThemeMode.system => PlatformDispatcher.instance.platformBrightness,
};

/// Applies the mode and saves it on this phone. When the look really
/// changes, the screen cross-fades instead of jumping.
void setThemeMode(ThemeMode mode) {
  unawaited(_prefs?.setString(_key, mode.name));
  final old = themeMode.value;
  if (old == mode) return;
  final fade = themeFadeKey.currentState;
  if (fade == null || _brightnessOf(old) == _brightnessOf(mode)) {
    themeMode.value = mode;
    return;
  }
  unawaited(fade.run(() => themeMode.value = mode));
}
