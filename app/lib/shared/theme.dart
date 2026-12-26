import 'package:material_ui/material_ui.dart';

const displayFont = 'Sansita';
const bodyFont = 'Atkinson Hyperlegible';
const settle = Cubic(.16, 1, .3, 1);

class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.wallTop,
    required this.wallBottom,
    required this.sun,
    required this.sunStrength,
    required this.ink,
    required this.inkSoft,
    required this.enamel,
    required this.enamelDeep,
    required this.plate,
    required this.plateEdge,
    required this.woodLight,
    required this.wood,
    required this.woodDark,
    required this.shadow,
    required this.skyTop,
    required this.skyLow,
    required this.house,
  });

  static const lateAfternoon = Palette(
    wallTop: Color(0xFFDDE4EA),
    wallBottom: Color(0xFFBAC7D3),
    sun: Color(0xFFFFC25E),
    sunStrength: .62,
    ink: Color(0xFF13233A),
    inkSoft: Color(0xFF34475F),
    enamel: Color(0xFF1F5280),
    enamelDeep: Color(0xFF123556),
    plate: Color(0xFFF2F5F7),
    plateEdge: Color(0xFF93A5B6),
    woodLight: Color(0xFFBC8450),
    wood: Color(0xFF935F37),
    woodDark: Color(0xFF5B3820),
    shadow: Color(0xFF1A2A40),
    skyTop: Color(0xFF6E93B8),
    skyLow: Color(0xFFFFC98A),
    house: Color(0xFFE3E8EC),
  );

  static const nightfall = Palette(
    wallTop: Color(0xFF263A55),
    wallBottom: Color(0xFF131F33),
    sun: Color(0xFFF5A33C),
    sunStrength: .34,
    ink: Color(0xFFEFF4F9),
    inkSoft: Color(0xFFBAC8D7),
    enamel: Color(0xFF2B6496),
    enamelDeep: Color(0xFF17406A),
    plate: Color(0xFF34495F),
    plateEdge: Color(0xFF0E1826),
    woodLight: Color(0xFF98663C),
    wood: Color(0xFF6E4627),
    woodDark: Color(0xFF3E2514),
    shadow: Color(0xFF040A14),
    skyTop: Color(0xFF14233D),
    skyLow: Color(0xFFC9713A),
    house: Color(0xFF5B7088),
  );

  final Color wallTop;
  final Color wallBottom;
  final Color sun;
  final double sunStrength;
  final Color ink;
  final Color inkSoft;
  final Color enamel;
  final Color enamelDeep;
  final Color plate;
  final Color plateEdge;
  final Color woodLight;
  final Color wood;
  final Color woodDark;
  final Color shadow;
  final Color skyTop;
  final Color skyLow;
  final Color house;

  static Palette of(BuildContext context) =>
      Theme.of(context).extension<Palette>()!;

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) =>
      t < .5 || other == null ? this : other;
}

ThemeData buildTheme(Palette palette, Brightness brightness) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: palette.enamel,
        brightness: brightness,
      ).copyWith(
        primary: brightness == Brightness.light
            ? palette.enamel
            : palette.sun,
        onPrimary: brightness == Brightness.light
            ? Colors.white
            : palette.wallBottom,
        surface: palette.wallTop,
        onSurface: palette.ink,
        onSurfaceVariant: palette.inkSoft,
      );
  TextStyle display(double size) => TextStyle(
    fontFamily: displayFont,
    fontWeight: FontWeight.w700,
    fontSize: size,
    height: 1.08,
    color: palette.ink,
  );
  TextStyle body(double size) => TextStyle(
    fontFamily: bodyFont,
    fontSize: size,
    height: 1.4,
    color: palette.ink,
  );
  OutlineInputBorder edge(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(6),
    borderSide: BorderSide(color: color, width: width),
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: bodyFont,
    scaffoldBackgroundColor: palette.wallBottom,
    extensions: [palette],
    textTheme: TextTheme(
      displaySmall: display(38),
      headlineMedium: display(30),
      titleLarge: display(23),
      bodyLarge: body(18),
      bodyMedium: body(16),
      bodySmall: body(15).copyWith(color: palette.inkSoft),
      labelLarge: body(17).copyWith(fontWeight: FontWeight.w700, height: 1.15),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: palette.plate,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: body(16).copyWith(color: palette.inkSoft),
      helperStyle: body(15).copyWith(color: palette.inkSoft),
      helperMaxLines: 3,
      enabledBorder: edge(palette.inkSoft, 1),
      focusedBorder: edge(scheme.primary, 2.5),
      errorBorder: edge(scheme.error, 1.5),
      focusedErrorBorder: edge(scheme.error, 2.5),
    ),
  );
}
