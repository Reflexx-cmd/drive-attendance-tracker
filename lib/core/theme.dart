import 'package:flutter/widgets.dart' show FontFeature;
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Spacing scale. Use only these values.
abstract final class Space {
  static const double xs = 4, s = 8, m = 16, l = 24;
}

/// Attendance health. Always shown with an icon and a label, never color alone.
enum Health { none, safe, edge, risk }

extension HealthStyle on Health {
  /// WCAG AA-compliant semantic colors in both Light and Dark modes.
  Color color(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (this) {
      Health.none => Theme.of(context).colorScheme.onSurfaceVariant,
      Health.safe => dark ? const Color(0xFF34D399) : const Color(0xFF047857),
      Health.edge => dark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      Health.risk => dark ? const Color(0xFFF87171) : const Color(0xFFB91C1C),
    };
  }

  IconData get icon => switch (this) {
    Health.none => Icons.remove_circle_outline,
    Health.safe => Icons.check_circle_outline,
    Health.edge => Icons.warning_amber_rounded,
    Health.risk => Icons.error_outline,
  };
}

/// Background and text color for a session type. Lecture, Lab and Tutorial
/// have fixed tones. Any other type gets a stable tone from its name.
({Color bg, Color fg}) typeTone(BuildContext context, String type) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  const light = [
    (bg: Color(0xFFE2E8F0), fg: Color(0xFF1E293B)), // slate
    (bg: Color(0xFFFEF3C7), fg: Color(0xFF78350F)), // amber
    (bg: Color(0xFFCCFBF1), fg: Color(0xFF115E59)), // teal
    (bg: Color(0xFFFFE4E6), fg: Color(0xFF881337)), // rose
    (bg: Color(0xFFECFCCB), fg: Color(0xFF365314)), // lime
    (bg: Color(0xFFE0F2FE), fg: Color(0xFF0C4A6E)), // sky
  ];
  const night = [
    (bg: Color(0xFF1E293B), fg: Color(0xFFE2E8F0)),
    (bg: Color(0xFF451A03), fg: Color(0xFFFDE68A)),
    (bg: Color(0xFF134E4A), fg: Color(0xFF99F6E4)),
    (bg: Color(0xFF4C0519), fg: Color(0xFFFECDD3)),
    (bg: Color(0xFF1A2E05), fg: Color(0xFFD9F99D)),
    (bg: Color(0xFF082F49), fg: Color(0xFFBAE6FD)),
  ];
  final index = switch (type) {
    'Lecture' => 0,
    'Lab' => 1,
    'Tutorial' => 2,
    _ => 3 + type.codeUnits.fold<int>(0, (a, b) => a + b) % 3,
  };
  return (dark ? night : light)[index];
}

/// Digits keep a fixed width so percentages and times never jitter.
const tabularFigures = [FontFeature.tabularFigures()];

/// Set to false in tests so no font is fetched from the network.
bool useWebFonts = true;

String? _cachedMonoFamily;

String _monoFamily() {
  if (!useWebFonts) return 'monospace';
  return _cachedMonoFamily ??= GoogleFonts.jetBrainsMono().fontFamily ?? 'monospace';
}

/// Mono style for labels, times and numbers (JetBrains Mono).
/// Uses a cached font family so scrolling lists never re-resolve GoogleFonts.
TextStyle monoStyle({
  double size = 11,
  FontWeight weight = FontWeight.w500,
  Color? color,
  double? letterSpacing,
  double? height,
  TextDecoration? decoration,
}) => TextStyle(
  fontFamily: _monoFamily(),
  fontSize: size,
  fontWeight: weight,
  color: color,
  letterSpacing: letterSpacing,
  height: height,
  decoration: decoration,
  fontFeatures: tabularFigures,
);

/// Minimalist high-contrast neutral surface hierarchy (Linear / Things 3 inspired).
/// Flat cards with hairline borders, zero Material blue or purple gradients.
ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final card = dark ? const Color(0xFF141820) : Colors.white;
  final subtle = dark ? const Color(0xFF1D222D) : const Color(0xFFF1F3F5);
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF111827),
    brightness: brightness,
  ).copyWith(
    primary: dark ? const Color(0xFFF3F4F6) : const Color(0xFF111827),
    onPrimary: dark ? const Color(0xFF0B0E14) : Colors.white,
    primaryContainer: dark ? const Color(0xFF232A36) : const Color(0xFFEAEEF2),
    onPrimaryContainer: dark
        ? const Color(0xFFF3F4F6)
        : const Color(0xFF111827),
    surface: dark ? const Color(0xFF0B0E14) : const Color(0xFFF8F9FA),
    onSurface: dark ? const Color(0xFFF3F4F6) : const Color(0xFF111827),
    onSurfaceVariant: dark ? const Color(0xFF9CA3AF) : const Color(0xFF4B5563),
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: card,
    surfaceContainerLow: card,
    surfaceContainer: card,
    surfaceContainerHigh: card,
    surfaceContainerHighest: subtle,
    outline: dark ? const Color(0xFF4B5563) : const Color(0xFF9CA3AF),
    outlineVariant: dark ? const Color(0xFF252B36) : const Color(0xFFE5E7EB),
    error: dark ? const Color(0xFFF87171) : const Color(0xFFB91C1C),
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
  );
  final text = (useWebFonts
          ? GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
          : base.textTheme)
      .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  return base.copyWith(
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: Space.s),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      space: 1,
      thickness: 1,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      elevation: 0,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final on = states.contains(WidgetState.selected);
        return monoStyle(
          size: 10,
          weight: on ? FontWeight.w700 : FontWeight.w500,
          color: on ? scheme.onSurface : scheme.onSurfaceVariant,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 21,
          color: states.contains(WidgetState.selected)
              ? scheme.onSurface
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    badgeTheme: BadgeThemeData(
      backgroundColor: scheme.primary,
      textColor: scheme.onPrimary,
      textStyle: monoStyle(size: 9, weight: FontWeight.w600),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 0,
      shape: shape,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      indicatorColor: scheme.primaryContainer,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: shape,
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF232A36) : const Color(0xFF111827),
      contentTextStyle: TextStyle(
        color: dark ? const Color(0xFFF3F4F6) : Colors.white,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(showDragHandle: true),
  );
}
