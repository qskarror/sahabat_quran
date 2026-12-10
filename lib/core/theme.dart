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
    primary: dark ? const Color(0xFF6FCFA6) : AppColors.emerald,
    secondary: AppColors.gold,
    surface: dark ? AppColors.nightSurface : Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? AppColors.nightGreen : AppColors.ivory,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? AppColors.nightGreen : AppColors.ivory,
      foregroundColor: dark ? Colors.white : AppColors.emeraldDeep,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: dark ? AppColors.nightSurface : Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: dark ? Colors.white10 : AppColors.gold.withValues(alpha: 0.25)),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      isDense: true,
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

/// Kotak header hijau zamrud berornamen.
class OrnamentHeader extends StatelessWidget {
  const OrnamentHeader({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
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
          Padding(padding: const EdgeInsets.all(20), child: child),
        ]),
      ),
    );
  }
}

String fmtNum(double v, {int digits = 1}) {
  if ((v - v.roundToDouble()).abs() < 1e-9) return v.round().toString();
  return v.toStringAsFixed(digits).replaceAll('.', ',');
}
