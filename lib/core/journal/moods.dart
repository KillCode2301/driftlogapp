import 'package:driftlogapp/core/theme/drift_colors.dart';
import 'package:material_ui/material_ui.dart';

/// The eight moods an entry can carry, shown as a small coloured dot.
enum Mood {
  joyful('Joyful', Color(0xFFB07800), Color(0xFFF2C232)),
  proud('Proud', Color(0xFFC95A16), Color(0xFFF08A4B)),
  calm('Calm', Color(0xFF2A8577), Color(0xFF4FBFAE)),
  content('Content', Color(0xFF4A8C3B), Color(0xFF7CC46A)),
  reflective('Reflective', Color(0xFF4F5FBF), Color(0xFF8C99E6)),
  tired('Tired', Color(0xFF857A71), Color(0xFFA89D94)),
  stressed('Stressed', Color(0xFFA23E78), Color(0xFFD46FAE)),
  low('Low', Color(0xFF4A5C8A), Color(0xFF8293C4));

  const Mood(this.label, this._light, this._dark);

  final String label;
  final Color _light;
  final Color _dark;

  /// The dot's colour, or a plain grey for an entry with no mood.
  static Color colorOf(Mood? mood, DriftColors colors) => switch (mood) {
    null => colors.chip,
    final m => colors.isDark ? m._dark : m._light,
  };
}
