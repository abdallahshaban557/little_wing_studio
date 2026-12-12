/// "1969 Electric Lady / Royal Albert Hall" visual design system for Little
/// Wing Studio: warm vinyl obsidian surfaces, Marshall gold & Fender amber
/// accents, valve-cyan articulation highlights, and high-contrast tablature
/// typography.
library;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/guitar_note.dart';
import '../../../domain/models/video_annotation.dart';

abstract final class StudioColors {
  // Editorial cinema dark surfaces
  static const Color obsidian = Color(0xFF0A0B0E);
  static const Color stageBlack = Color(0xFF0D0E12);
  static const Color console = Color(0xFF14161A);
  static const Color consoleRaised = Color(0xFF1C1F25);
  static const Color consoleBorder = Color(0xFF282C34);
  static const Color fretboardGraphite = Color(0xFF181A1E);
  static const Color tabSurface = Color(0xFF111317);

  // Warm archival music-book cream editorial card palette
  static const Color editorialCream = Color(0xFFF5F1E8);
  static const Color editorialDivider = Color(0xFFDFD8C8);
  static const Color editorialInk = Color(0xFF1B1A17);
  static const Color editorialMuted = Color(0xFF726B5F);
  static const Color editorialTerracotta = Color(0xFFB85A3A);

  // Musical voice accents
  static const Color amberGold = Color(0xFFE8A849);
  static const Color amberGlow = Color(0xFFF6C36C);
  static const Color thumbMint = Color(0xFF9CD8C4);
  static const Color valveCyan = Color(0xFF63C5D8);
  static const Color overdriveCrimson = Color(0xFFD9644A);
  static const Color harmonicViolet = Color(0xFFA78BFA);
  static const Color emeraldPocket = Color(0xFF6BD4A2);

  static const Color ivory = Color(0xFFF2EFE9);
  static const Color parchment = Color(0xFFA6AAB3);
  static const Color mutedSlate = Color(0xFF6E7480);

  // Fretboard hardware tones
  static const Color rosewoodDark = Color(0xFF181A1E);
  static const Color rosewoodMid = Color(0xFF1D2026);
  static const Color fretWire = Color(0xFF3A3F4A);
  static const Color nutBone = Color(0xFFDDD6C7);
  static const Color inlayPearl = Color(0xFF4F5561);

  static Color categoryColor(AnnotationCategory category) => switch (category) {
    AnnotationCategory.voicing => amberGold,
    AnnotationCategory.articulation => valveCyan,
    AnnotationCategory.phrasing => emeraldPocket,
    AnnotationCategory.tone => harmonicViolet,
    AnnotationCategory.liveVariation => overdriveCrimson,
  };

  static Color techniqueColor(
    GuitarTechnique technique, {
    bool isAccent = false,
  }) {
    return switch (technique) {
      GuitarTechnique.thumbBass => overdriveCrimson,
      GuitarTechnique.bendQuarter => const Color(0xFFFF8A65),
      GuitarTechnique.bendHalf ||
      GuitarTechnique.bendFull ||
      GuitarTechnique.bendOneHalf ||
      GuitarTechnique.bendAndRelease ||
      GuitarTechnique.preBendRelease => overdriveCrimson,
      GuitarTechnique.hammerOn ||
      GuitarTechnique.pullOff ||
      GuitarTechnique.graceHammer ||
      GuitarTechnique.gracePull => valveCyan,
      GuitarTechnique.slideUp ||
      GuitarTechnique.slideDown ||
      GuitarTechnique.graceSlideIn => amberGlow,
      GuitarTechnique.harmonic => harmonicViolet,
      GuitarTechnique.vibrato => emeraldPocket,
      GuitarTechnique.deadMute ||
      GuitarTechnique.ghostNote ||
      GuitarTechnique.rake => parchment,
      GuitarTechnique.normal => isAccent ? amberGold : const Color(0xFFD69A42),
    };
  }
}

abstract final class StudioTheme {
  static const String monoFamily = 'monospace';
  static const String serifFamily = 'Georgia';

  static ThemeData darkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: StudioColors.obsidian,
      colorScheme: const ColorScheme.dark(
        primary: StudioColors.amberGold,
        onPrimary: StudioColors.obsidian,
        secondary: StudioColors.valveCyan,
        onSecondary: StudioColors.obsidian,
        surface: StudioColors.console,
        onSurface: StudioColors.ivory,
        error: StudioColors.overdriveCrimson,
        outline: StudioColors.consoleBorder,
      ),
      cardTheme: CardThemeData(
        color: StudioColors.console,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: StudioColors.consoleBorder),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: StudioColors.consoleBorder,
        thickness: 1,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: StudioColors.amberGold,
        inactiveTrackColor: StudioColors.consoleBorder,
        thumbColor: StudioColors.amberGlow,
        overlayColor: StudioColors.amberGold.withValues(alpha: 0.18),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: StudioColors.consoleRaised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: StudioColors.consoleBorder),
        ),
        textStyle: const TextStyle(color: StudioColors.ivory, fontSize: 12),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: StudioColors.ivory,
        displayColor: StudioColors.ivory,
      ),
    );
  }
}
