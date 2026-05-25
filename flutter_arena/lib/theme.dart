import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens del design system Arena. Mapeados 1:1 desde el `.pen`.
class ArenaTokens {
  // Brand
  static const Color primary = Color(0xFFE0561F);
  static const Color primaryPress = Color(0xFFC4481A);
  static const Color primaryTint = Color(0xFFF4E0D2);
  static const Color ocre = Color(0xFFA6753A);
  static const Color ocreTint = Color(0xFFEFE3CC);

  // Neutrales
  static const Color bg = Color(0xFFF1ECE3);
  static const Color surface = Color(0xFFFBF9F5);
  static const Color carbon = Color(0xFF1E1A16);
  static const Color ink = Color(0xFF221C16);
  static const Color textSec = Color(0xFF6F675B);
  static const Color textFaint = Color(0xFFA39B8B);
  static const Color border = Color(0xFFE5DDCF);
  static const Color inset = Color(0xFFEDE7DB);

  // States
  static const Color success = Color(0xFF3C8C5A);
  static const Color danger = Color(0xFFD1402C);
  static const Color info = Color(0xFF3F7E8C);

  // Radii
  static const double rBtn = 14;
  static const double rCard = 18;       // del diseño real (era 20)
  static const double rCardLg = 20;     // textarea card
  static const double rChip = 999;
  static const double rInput = 14;

  // Shadows
  static const List<BoxShadow> shadowPrimaryGlow = [
    BoxShadow(
      color: Color(0x5CE0561F),  // #E0561F5C
      blurRadius: 22,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> shadowCardSoft = [
    BoxShadow(
      color: Color(0x0D221C16),  // #221C160D — 5% alpha
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> shadowCardSelected = [
    BoxShadow(
      color: Color(0x10221C16),  // #221C1610 — 6% alpha
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> shadowSegmentedActive = [
    BoxShadow(
      color: Color(0x12221C16),  // 7% alpha
      blurRadius: 10,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> shadowHero = [
    BoxShadow(
      color: Color(0x12221C16),
      blurRadius: 28,
      offset: Offset(0, 12),
    ),
  ];
}

/// Construye el ThemeData con Plus Jakarta Sans cargado vía google_fonts.
ThemeData buildArenaTheme() {
  final base = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: ArenaTokens.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: ArenaTokens.primary,
      primary: ArenaTokens.primary,
      surface: ArenaTokens.surface,
      brightness: Brightness.light,
    ),
  );

  return base.copyWith(
    textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: ArenaTokens.ink,
      displayColor: ArenaTokens.ink,
    ),
  );
}

/// Helpers para crear TextStyles con Plus Jakarta Sans + el peso indicado.
class ArenaText {
  static TextStyle _base({
    required double size,
    required FontWeight weight,
    required Color color,
    double? height,
    double? letterSpacing,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  // Títulos de pantalla (h1)
  static TextStyle h1({Color color = ArenaTokens.ink}) =>
      _base(size: 28, weight: FontWeight.w800, color: color, height: 1.1, letterSpacing: -0.5);

  // Subtítulo de pantalla
  static TextStyle subtitle({Color color = ArenaTokens.textSec}) =>
      _base(size: 14, weight: FontWeight.w500, color: color, height: 1.45);

  // Label de sección ("Sexo", "Edad", etc.)
  static TextStyle label({Color color = ArenaTokens.ink}) =>
      _base(size: 14, weight: FontWeight.w700, color: color);

  // Título de card (15px weight 800)
  static TextStyle cardTitle({Color color = ArenaTokens.ink, double size = 15}) =>
      _base(size: size, weight: FontWeight.w800, color: color);

  // Descripción de card (13px weight 600)
  static TextStyle cardDesc({Color color = ArenaTokens.textSec}) =>
      _base(size: 13, weight: FontWeight.w600, color: color, height: 1.35);

  // Valor numérico grande (20px weight 800)
  static TextStyle bigNumber({Color color = ArenaTokens.ink}) =>
      _base(size: 20, weight: FontWeight.w800, color: color);

  // Label encima del número (12px weight 700 color secondary)
  static TextStyle numberLabel() =>
      _base(size: 12, weight: FontWeight.w700, color: ArenaTokens.textSec);

  // Botón primario
  static TextStyle button() =>
      _base(size: 16, weight: FontWeight.w700, color: Colors.white);

  // Input placeholder/value
  static TextStyle input({Color color = ArenaTokens.ink}) =>
      _base(size: 16, weight: FontWeight.w600, color: color);

  // Eyebrow (ej. "PASO 1 DE 4")
  static TextStyle eyebrow({Color color = ArenaTokens.textSec}) =>
      _base(size: 11, weight: FontWeight.w700, color: color, letterSpacing: 1.7);

  // Chip text dentro de card (13px weight 700)
  static TextStyle chipLabel({
    Color color = ArenaTokens.ink,
    double size = 13,
    FontWeight weight = FontWeight.w700,
  }) =>
      _base(size: size, weight: weight, color: color);
}
