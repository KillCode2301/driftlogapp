import 'package:driftlogapp/core/theme/drift_colors.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static final light = _build(DriftColors.light);
  static final dark = _build(DriftColors.dark);

  static ThemeData _build(DriftColors c) {
    final scheme = ColorScheme(
      brightness: c.brightness,
      primary: c.ink,
      onPrimary: c.paper,
      secondary: c.ink,
      onSecondary: c.paper,
      error: c.danger,
      onError: c.paper,
      surface: c.paper,
      onSurface: c.ink,
      outline: c.chip,
      outlineVariant: c.line,
      surfaceTint: Colors.transparent,
    );
    return ThemeData(
      colorScheme: scheme,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: c.paper,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: [c],
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.ink,
        selectionColor: c.ink.withValues(alpha: 0.18),
        selectionHandleColor: c.ink,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.card,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: 0.35),
        menuPadding: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.line),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: c.line),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}
