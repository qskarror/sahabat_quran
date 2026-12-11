import 'dart:math' as math;

import 'package:flutter/material.dart';

class AppColors {
  static const emerald = Color(0xFF0F6B4F);
  static const emeraldDeep = Color(0xFF0A4A37);
  static const ivory = Color(0xFFFBF7EE);
  static const gold = Color(0xFFC9A227);
  static const nightGreen = Color(0xFF0B231C);
  static const nightSurface = Color(0xFF12332A);
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.emerald,
    brightness: b,
  ).copyWith(
    primary: dark ? const Color(0xFF6FD3A8) : AppColors.emerald,
    secondary: AppColors.gold,
    surface: dark ? AppColors.nightSurface : Colors.white,
    surfaceContainerHighest: dark ? const Color(0xFF1A3D33) : const Color(0xFFF1ECE0),
  );
  final radius = BorderRadius.circular(20);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: b);
  return base.copyWith(
    scaffoldBackgroundColor: dark ? AppColors.nightGreen : AppColors.ivory,
    textTheme: base.textTheme.apply(fontFamily: 'Jakarta'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Jakarta'),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? AppColors.nightGreen : AppColors.ivory,
      foregroundColor: dark ? Colors.white : AppColors.emeraldDeep,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Jakarta',
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: dark ? Colors.white : AppColors.emeraldDeep,
      ),
    ),
    cardTheme: CardThemeData(
      color: dark ? AppColors.nightSurface : Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shadowColor: Colors.black12,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
            color: dark ? Colors.white10 : const Color(0xFFEDE6D3)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? AppColors.nightSurface : Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.gold.withValues(alpha: 0.25),
      height: 68,
      labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(fontFamily: 'Jakarta', fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: dark ? AppColors.nightSurface : Colors.white,
      indicatorColor: AppColors.gold.withValues(alpha: 0.25),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF173A30) : Colors.white,
      isDense: true,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: dark ? Colors.white24 : const Color(0xFFE3DAC4))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: dark ? Colors.white24 : const Color(0xFFE3DAC4))),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? AppColors.nightSurface : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    listTileTheme: const ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
    ),
  );
}

/// Ornamen geometris sederhana (pola bintang 8 sudut) untuk header.
class GeometricPattern extends CustomPainter {
  GeometricPattern(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const cell = 44.0;
    for (double y = 0; y < size.height + cell; y += cell) {
      for (double x = 0; x < size.width + cell; x += cell) {
        _star(canvas, Offset(x, y), cell * 0.38, p);
      }
    }
  }

  void _star(Canvas c, Offset o, double r, Paint p) {
    for (var k = 0; k < 2; k++) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = (math.pi / 2) * i + (k * math.pi / 4);
        final pt = o + Offset(math.cos(a) * r, math.sin(a) * r);
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      c.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant GeometricPattern old) => old.color != color;
}

/// Satu bintang 8 sudut (rub el hizb) di tengah kotak.
class StarOrnament extends CustomPainter {
  StarOrnament(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final o = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final fill = Paint()..color = color.withValues(alpha: 0.18);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (var k = 0; k < 2; k++) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = (math.pi / 2) * i + k * math.pi / 4;
        final pt = o + Offset(math.cos(a) * r, math.sin(a) * r);
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, line);
    }
    canvas.drawCircle(o, r * 0.28, line);
  }

  @override
  bool shouldRepaint(covariant StarOrnament old) => old.color != color;
}

/// Kotak header hijau zamrud berornamen.
class OrnamentHeader extends StatelessWidget {
  const OrnamentHeader({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
              color: AppColors.emeraldDeep.withValues(alpha: 0.25),
              blurRadius: 24,
              offset: const Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.emerald, AppColors.emeraldDeep],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(children: [
          Positioned.fill(
            child: CustomPaint(
                painter: GeometricPattern(AppColors.gold.withValues(alpha: 0.18))),
          ),
          Padding(padding: const EdgeInsets.all(22), child: child),
        ]),
      ),
      ),
    );
  }
}

String fmtNum(double v, {int digits = 1}) {
  if ((v - v.roundToDouble()).abs() < 1e-9) return v.round().toString();
  return v.toStringAsFixed(digits).replaceAll('.', ',');
}
