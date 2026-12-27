import 'package:driftlogapp/core/theme/drift_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Shorthand for the tokens and the two typefaces: Inter for the interface,
/// Literata for anything that was written.
extension DriftContext on BuildContext {
  DriftColors get colors => Theme.of(this).extension<DriftColors>()!;

  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  /// [size] and [line] are the pixel sizes used by the web app.
  TextStyle sans(
    double size, {
    double? line,
    Color? color,
    FontWeight weight = FontWeight.w400,
    double spacing = 0,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      height: (line ?? size * 1.5) / size,
      leadingDistribution: TextLeadingDistribution.even,
      color: color ?? colors.ink,
      fontWeight: weight,
      letterSpacing: spacing * size,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  TextStyle serif(
    double size, {
    double? line,
    Color? color,
    FontWeight weight = FontWeight.w400,
    double spacing = 0,
    bool italic = false,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: 'Literata',
      fontSize: size,
      height: (line ?? size * 1.5) / size,
      leadingDistribution: TextLeadingDistribution.even,
      color: color ?? colors.ink,
      fontWeight: weight,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      letterSpacing: spacing * size,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  /// Small spaced capitals used for section labels. Uppercase the text itself.
  TextStyle cap([double size = 11]) =>
      sans(size, color: colors.faint, weight: FontWeight.w500, spacing: 0.08);
}
