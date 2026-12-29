import 'package:material_ui/material_ui.dart';

/// The website's "Studio White" look: white, black buttons, green accent, Inter Tight.
class Pal {
  static const ink = Color(0xFF0B0B0C);
  static const body = Color(0xFF2B2B2E);
  static const muted = Color(0xFF55555C);
  static const dim = Color(0xFF6B6B72);
  static const bg = Color(0xFFFFFFFF);
  static const bg2 = Color(0xFFF5F5F3);
  static const line = Color(0xFFEBEBE8);
  static const line2 = Color(0xFFD9D9D4);
  static const green = Color(0xFF15803D);
  static const green2 = Color(0xFF22C55E);
  static const tint = Color(0xFFF0FDF4);
  static const tintLine = Color(0xFFBBF7D0);
  static const red = Color(0xFFB91C1C);
  static const checkA = Color(0xFFFFFFFF);
  static const checkB = Color(0xFFD4D8DE);
}

ThemeData appTheme() {
  const font = 'InterTight';
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: font,
    scaffoldBackgroundColor: Pal.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: Pal.green, primary: Pal.ink, onPrimary: Colors.white, secondary: Pal.green, surface: Pal.bg),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: Pal.body, displayColor: Pal.ink, fontFamily: font),
    appBarTheme: const AppBarTheme(backgroundColor: Pal.bg, foregroundColor: Pal.ink, elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: font, fontSize: 19, fontWeight: FontWeight.w700, color: Pal.ink)),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(backgroundColor: Pal.ink, foregroundColor: Colors.white, minimumSize: const Size(0, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), textStyle: const TextStyle(fontFamily: font, fontSize: 17, fontWeight: FontWeight.w700)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(foregroundColor: Pal.ink, minimumSize: const Size(0, 54), side: const BorderSide(color: Pal.line2, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), textStyle: const TextStyle(fontFamily: font, fontSize: 17, fontWeight: FontWeight.w700)),
    ),
    sliderTheme: const SliderThemeData(activeTrackColor: Pal.ink, inactiveTrackColor: Pal.line2, thumbColor: Pal.ink, overlayColor: Color(0x220B0B0C)),
    switchTheme: SwitchThemeData(trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Pal.green : Pal.line2), thumbColor: const WidgetStatePropertyAll(Colors.white)),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: Pal.ink, contentTextStyle: TextStyle(fontFamily: font, fontSize: 15, color: Colors.white)),
    dividerTheme: const DividerThemeData(color: Pal.line, thickness: 1),
  );
}

/// A white-and-grey checkerboard, the sign for "see-through".
class Checker extends CustomPainter {
  const Checker({this.cell = 12});
  final double cell;
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = Pal.checkA);
    final p = Paint()..color = Pal.checkB;
    for (var y = 0; y * cell < s.height; y++) {
      for (var x = (y % 2); x * cell < s.width; x += 2) {
        c.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), p);
      }
    }
  }

  @override
  bool shouldRepaint(Checker o) => o.cell != cell;
}
