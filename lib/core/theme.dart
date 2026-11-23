import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models/analysis.dart';
import 'brand.dart';
import '../data/models/session.dart';

/// Brand and semantic colours that Material's scheme doesn't cover.
@immutable
class EchoColors extends ThemeExtension<EchoColors> {
  const EchoColors({
    required this.modes,
    required this.markers,
    required this.success,
    required this.warning,
    required this.streak,
    required this.waveform,
    required this.waveformPlayed,
  });

  final Map<PracticeMode, Color> modes;
  final Map<MarkerType, Color> markers;
  final Color success;
  final Color warning;
  final Color streak;
  final Color waveform;
  final Color waveformPlayed;

  Color mode(PracticeMode m) => modes[m]!;
  Color marker(MarkerType t) => markers[t]!;

  static const light = EchoColors(
    modes: {
      PracticeMode.pronunciation: Color(0xFF0D9488),
      PracticeMode.pacing: Color(0xFF2563EB),
      PracticeMode.eli5: Color(0xFFD97706),
      PracticeMode.journal: Color(0xFFE11D48),
      PracticeMode.reading: Color(0xFF0E7490),
    },
    markers: {
      MarkerType.filler: Color(0xFFF59E0B),
      MarkerType.pause: Color(0xFF38BDF8),
      MarkerType.freeze: Color(0xFF0369A1),
      MarkerType.backtrack: Color(0xFFEC4899),
      MarkerType.mumble: Color(0xFFA855F7),
      MarkerType.rushed: Color(0xFFEF4444),
      MarkerType.missed: Color(0xFF64748B),
      MarkerType.swapped: Color(0xFFF97316),
      MarkerType.jargon: Color(0xFF10B981),
    },
    success: Color(0xFF16A34A),
    warning: Color(0xFFD97706),
    streak: Color(0xFFF97316),
    waveform: Color(0xFFD3D2DE),
    waveformPlayed: Color(0xFF4F46C8),
  );

  static const dark = EchoColors(
    modes: {
      PracticeMode.pronunciation: Color(0xFF2DD4BF),
      PracticeMode.pacing: Color(0xFF60A5FA),
      PracticeMode.eli5: Color(0xFFFBBF24),
      PracticeMode.journal: Color(0xFFFB7185),
      PracticeMode.reading: Color(0xFF22D3EE),
    },
    markers: {
      MarkerType.filler: Color(0xFFFBBF24),
      MarkerType.pause: Color(0xFF7DD3FC),
      MarkerType.freeze: Color(0xFF0EA5E9),
      MarkerType.backtrack: Color(0xFFF472B6),
      MarkerType.mumble: Color(0xFFC084FC),
      MarkerType.rushed: Color(0xFFF87171),
      MarkerType.missed: Color(0xFF94A3B8),
      MarkerType.swapped: Color(0xFFFB923C),
      MarkerType.jargon: Color(0xFF34D399),
    },
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    streak: Color(0xFFFB923C),
    waveform: Color(0xFF343446),
    waveformPlayed: Color(0xFFA5A0F2),
  );

  @override
  EchoColors copyWith() => this;

  @override
  EchoColors lerp(ThemeExtension<EchoColors>? other, double t) =>
      t < 0.5 ? this : (other as EchoColors? ?? this);
}

extension EchoThemeContext on BuildContext {
  EchoColors get echo => Theme.of(this).extension<EchoColors>()!;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}

class AppTheme {
  /// Brand indigo (matches the app icon).
  static const seed = Brand.indigo;

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    // Fidelity keeps the accent close to the brand indigo; the default
    // variant desaturates it into a dusty purple.
    final base = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final scheme = base.copyWith(
      // Light mode: a vivid indigo between the icon's gradient stops (fidelity
      // alone lands near navy). Dark mode keeps fidelity's lavender.
      primary: isDark ? null : const Color(0xFF4A42B5),
      // Fidelity makes the light container tone dark; keep it a pale tint so
      // selected chips and highlighted cards stay readable.
      primaryContainer: isDark ? null : const Color(0xFFE5E2FB),
      onPrimaryContainer: isDark ? null : const Color(0xFF1F1A57),
      // Slightly cool neutrals that sit well with indigo.
      surface: isDark ? Brand.ink : Brand.paper,
      surfaceContainerLowest: isDark ? const Color(0xFF0B0B12) : Colors.white,
      surfaceContainerLow: isDark ? const Color(0xFF16161F) : const Color(0xFFFFFFFF),
      surfaceContainer: isDark ? const Color(0xFF1C1C26) : const Color(0xFFF1F0F6),
      surfaceContainerHigh: isDark ? const Color(0xFF23232E) : const Color(0xFFE8E7F0),
      outlineVariant: isDark ? const Color(0xFF2C2C3A) : const Color(0xFFE3E2EC),
    );

    // Start from the platform's typography (keeps Roboto / SF / Segoe UI),
    // then tune sizes and weights by merging, so font families survive.
    final typography = Typography.material2021(platform: defaultTargetPlatform);
    final baseText = isDark ? typography.white : typography.black;
    final textTheme = baseText
        .merge(const TextTheme(
          displaySmall: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -0.8, height: 1.15),
          headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.6, height: 1.2),
          headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.3, height: 1.25),
          titleLarge: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.2),
          titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.1),
          titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(fontSize: 16, height: 1.5),
          bodyMedium: TextStyle(fontSize: 14, height: 1.45),
          labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.1),
        ))
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      extensions: [isDark ? EchoColors.dark : EchoColors.light],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        height: 68,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        labelType: NavigationRailLabelType.all,
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}

/// Icons per practice mode and marker type.
class EchoIcons {
  static IconData mode(PracticeMode m) => switch (m) {
    PracticeMode.pronunciation => Icons.record_voice_over_rounded,
    PracticeMode.pacing => Icons.graphic_eq_rounded,
    PracticeMode.eli5 => Icons.lightbulb_rounded,
    PracticeMode.journal => Icons.auto_stories_rounded,
    PracticeMode.reading => Icons.chrome_reader_mode_rounded,
  };

  static IconData marker(MarkerType t) => switch (t) {
    MarkerType.filler => Icons.chat_bubble_outline_rounded,
    MarkerType.pause => Icons.pause_rounded,
    MarkerType.freeze => Icons.ac_unit_rounded,
    MarkerType.backtrack => Icons.undo_rounded,
    MarkerType.mumble => Icons.blur_on_rounded,
    MarkerType.rushed => Icons.fast_forward_rounded,
    MarkerType.missed => Icons.remove_circle_outline_rounded,
    MarkerType.swapped => Icons.swap_horiz_rounded,
    MarkerType.jargon => Icons.school_outlined,
  };

  static IconData tip(TipKind k) => switch (k) {
    TipKind.recovery => Icons.healing_rounded,
    TipKind.filler => Icons.chat_bubble_outline_rounded,
    TipKind.pace => Icons.speed_rounded,
    TipKind.clarity => Icons.hearing_rounded,
    TipKind.pronunciation => Icons.record_voice_over_rounded,
    TipKind.jargon => Icons.school_outlined,
    TipKind.structure => Icons.account_tree_outlined,
    TipKind.praise => Icons.emoji_events_outlined,
  };
}
