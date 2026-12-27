import 'package:material_ui/material_ui.dart';

/// Driftlog's design tokens, matching the web app: paper, ink and greys, with
/// red for destructive actions. Letters add a wax-seal red, deep reflections a
/// cream paper with an indigo ribbon, and moods one small dot of colour.
@immutable
class DriftColors extends ThemeExtension<DriftColors> {
  const DriftColors({
    required this.brightness,
    required this.paper,
    required this.card,
    required this.ink,
    required this.ink2,
    required this.muted,
    required this.faint,
    required this.line,
    required this.field,
    required this.chip,
    required this.accentSoft,
    required this.danger,
    required this.dangerSoft,
    required this.tag,
    required this.skeleton,
    required this.letterSeal,
    required this.letterSealHeart,
    required this.letterAccent,
    required this.letterCard,
    required this.letterFlap,
    required this.letterPocket,
    required this.letterLine,
    required this.letterWash,
    required this.letterChipBg,
    required this.letterChip,
    required this.deepBg,
    required this.deepBand,
    required this.deepLine,
    required this.deepInk,
    required this.deepInk2,
    required this.deepMuted,
    required this.deepFaint,
    required this.deepAccent,
    required this.deepRibbon,
    required this.deepRibbonEdge,
    required this.deepMark,
    required this.deepChip,
    required this.deepChipAccentBg,
    required this.deepChipAccent,
    required this.deepShadow,
  });

  final Brightness brightness;
  final Color paper;
  final Color card;
  final Color ink;
  final Color ink2;
  final Color muted;
  final Color faint;
  final Color line;
  final Color field;
  final Color chip;
  final Color accentSoft;
  final Color danger;
  final Color dangerSoft;
  final Color tag;
  final Color skeleton;

  final Color letterSeal;
  final Color letterSealHeart;
  final Color letterAccent;
  final Color letterCard;
  final Color letterFlap;
  final Color letterPocket;
  final Color letterLine;
  final Color letterWash;
  final Color letterChipBg;
  final Color letterChip;

  final Color deepBg;
  final Color deepBand;
  final Color deepLine;
  final Color deepInk;
  final Color deepInk2;
  final Color deepMuted;
  final Color deepFaint;
  final Color deepAccent;
  final Color deepRibbon;
  final Color deepRibbonEdge;
  final Color deepMark;
  final Color deepChip;
  final Color deepChipAccentBg;
  final Color deepChipAccent;
  final Color deepShadow;

  bool get isDark => brightness == Brightness.dark;

  static const light = DriftColors(
    brightness: Brightness.light,
    paper: Color(0xFFFAFAFA),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF0F0F0F),
    ink2: Color(0xFF262626),
    muted: Color(0xFF525252),
    faint: Color(0xFF737373),
    line: Color(0xFFECECEC),
    field: Color(0xFFE0E0E0),
    chip: Color(0xFFD4D4D4),
    accentSoft: Color(0xFFF0F0F0),
    danger: Color(0xFFB42318),
    dangerSoft: Color(0xFFFDECEA),
    tag: Color(0xFFF0F0F0),
    skeleton: Color(0xFFEDEDED),
    letterSeal: Color(0xFFB3262D),
    letterSealHeart: Color(0xFFFFF4EC),
    letterAccent: Color(0xFF9E2A2B),
    letterCard: Color(0xFFFFFDF9),
    letterFlap: Color(0xFFF1E6DD),
    letterPocket: Color(0xFFF7EEE6),
    letterLine: Color(0xFFE4D4C6),
    letterWash: Color(0x12B3262D),
    letterChipBg: Color(0xFFF8E3E1),
    letterChip: Color(0xFF9E2A2B),
    deepBg: Color(0xFFF7F2E7),
    deepBand: Color(0xFFEBE2CD),
    deepLine: Color(0xFFE2D7BF),
    deepInk: Color(0xFF1D1A14),
    deepInk2: Color(0xFF3A352B),
    deepMuted: Color(0xFF554D3D),
    deepFaint: Color(0xFF6A6250),
    deepAccent: Color(0xFF36458A),
    deepRibbon: Color(0xFF36458A),
    deepRibbonEdge: Color(0xFF232F66),
    deepMark: Color(0x2936458A),
    deepChip: Color(0xFFECE5D4),
    deepChipAccentBg: Color(0xFFE0E2F0),
    deepChipAccent: Color(0xFF36458A),
    deepShadow: Color(0x383C2D0F),
  );

  static const dark = DriftColors(
    brightness: Brightness.dark,
    paper: Color(0xFF0A0A0A),
    card: Color(0xFF151515),
    ink: Color(0xFFF5F5F5),
    ink2: Color(0xFFDCDCDC),
    muted: Color(0xFFA3A3A3),
    faint: Color(0xFF8A8A8A),
    line: Color(0xFF232323),
    field: Color(0xFF2E2E2E),
    chip: Color(0xFF3A3A3A),
    accentSoft: Color(0xFF1F1F1F),
    danger: Color(0xFFF97066),
    dangerSoft: Color(0xFF2A1512),
    tag: Color(0xFF1F1F1F),
    skeleton: Color(0xFF1A1A1A),
    letterSeal: Color(0xFFC9443F),
    letterSealHeart: Color(0xFFFFF1EC),
    letterAccent: Color(0xFFF08A85),
    letterCard: Color(0xFF1B1817),
    letterFlap: Color(0xFF2B2321),
    letterPocket: Color(0xFF231D1B),
    letterLine: Color(0xFF3D312C),
    letterWash: Color(0x1CD2464B),
    letterChipBg: Color(0xFF3A1D1E),
    letterChip: Color(0xFFF4A5A0),
    deepBg: Color(0xFF1C1915),
    deepBand: Color(0xFF2A251D),
    deepLine: Color(0xFF352F25),
    deepInk: Color(0xFFF1EBDF),
    deepInk2: Color(0xFFD8D0C0),
    deepMuted: Color(0xFFBDB39F),
    deepFaint: Color(0xFFA0977F),
    deepAccent: Color(0xFFAEB8EE),
    deepRibbon: Color(0xFF5566BD),
    deepRibbonEdge: Color(0xFF38458F),
    deepMark: Color(0x388C99E6),
    deepChip: Color(0xFF29241C),
    deepChipAccentBg: Color(0xFF262B4A),
    deepChipAccent: Color(0xFFB9C2F2),
    deepShadow: Color(0x99000000),
  );

  /// The same tokens with ink and greys in the cream paper's warm shades.
  DriftColors get onDeepPaper => copyWith(
    paper: deepBg,
    ink: deepInk,
    ink2: deepInk2,
    muted: deepMuted,
    faint: deepFaint,
    line: deepLine,
    tag: deepChip,
  );

  @override
  DriftColors copyWith({
    Color? paper,
    Color? ink,
    Color? ink2,
    Color? muted,
    Color? faint,
    Color? line,
    Color? tag,
  }) {
    return DriftColors(
      brightness: brightness,
      paper: paper ?? this.paper,
      card: card,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      line: line ?? this.line,
      field: field,
      chip: chip,
      accentSoft: accentSoft,
      danger: danger,
      dangerSoft: dangerSoft,
      tag: tag ?? this.tag,
      skeleton: skeleton,
      letterSeal: letterSeal,
      letterSealHeart: letterSealHeart,
      letterAccent: letterAccent,
      letterCard: letterCard,
      letterFlap: letterFlap,
      letterPocket: letterPocket,
      letterLine: letterLine,
      letterWash: letterWash,
      letterChipBg: letterChipBg,
      letterChip: letterChip,
      deepBg: deepBg,
      deepBand: deepBand,
      deepLine: deepLine,
      deepInk: deepInk,
      deepInk2: deepInk2,
      deepMuted: deepMuted,
      deepFaint: deepFaint,
      deepAccent: deepAccent,
      deepRibbon: deepRibbon,
      deepRibbonEdge: deepRibbonEdge,
      deepMark: deepMark,
      deepChip: deepChip,
      deepChipAccentBg: deepChipAccentBg,
      deepChipAccent: deepChipAccent,
      deepShadow: deepShadow,
    );
  }

  /// Themes switch at once, as on the web, so there is nothing to blend.
  @override
  DriftColors lerp(DriftColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
