/// "1969 Electric Lady / Royal Albert Hall" visual design system for Little
/// Wing Studio: warm vinyl obsidian surfaces, Marshall gold & Fender amber
/// accents, valve-cyan articulation highlights, and high-contrast tablature
/// typography.
library;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/guitar_note.dart';
import '../../../domain/models/video_annotation.dart';

abstract final class StudioColors {
  static const Color obsidian = Color(0xFF0B0A0E);
  static const Color console = Color(0xFF141219);
  static const Color consoleRaised = Color(0xFF1C1923);
  static const Color consoleBorder = Color(0xFF2D2838);

  static const Color amberGold = Color(0xFFE8A849);
  static const Color amberGlow = Color(0xFFFFC971);
  static const Color valveCyan = Color(0xFF56C2D6);
  static const Color overdriveCrimson = Color(0xFFE05A47);
  static const Color harmonicViolet = Color(0xFFA78BFA);
  static const Color emeraldPocket = Color(0xFF4ADE80);

  static const Color ivory = Color(0xFFF4EFE6);
  static const Color parchment = Color(0xFFB3AA9B);
  static const Color mutedSlate = Color(0xFF777080);

  // Vintage 1968 maple / rosewood fretboard tones
  static const Color rosewoodDark = Color(0xFF221614);
  static const Color rosewoodMid = Color(0xFF33211D);
  static const Color fretWire = Color(0xFFB5A996);
  static const Color nutBone = Color(0xFFE6DCC8);
  static const Color inlayPearl = Color(0x44EAE1D0);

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
