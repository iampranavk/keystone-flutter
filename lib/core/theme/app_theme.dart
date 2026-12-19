import 'package:material_ui/material_ui.dart';

/// Single place to customise the app's look. Change the seed to rebrand.
abstract final class AppTheme {
  static const MaterialColor _seed = Colors.indigo;

  static final light = ThemeData(colorSchemeSeed: _seed);

  static final dark = ThemeData(
    colorSchemeSeed: _seed,
    brightness: Brightness.dark,
  );
}
