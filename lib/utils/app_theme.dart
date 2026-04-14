import 'package:flutter/material.dart';

/// Konstanta desain dan warna tema aplikasi Smart Room Monitor.
abstract class AppColors {
  // ─── Primary palette (deep teal-blue) ───────────────────────────────────
  static const Color primary = Color(0xFF0D7377);
  static const Color primaryLight = Color(0xFF14A085);
  static const Color primaryDark = Color(0xFF0A5266);

  // ─── Background (dark mode) ───────────────────────────────────────────────
  static const Color background = Color(0xFF0F1923);
  static const Color surface = Color(0xFF1A2735);
  static const Color surfaceVariant = Color(0xFF243447);
  static const Color cardBg = Color(0xFF1E3048);

  // ─── Accent colors ────────────────────────────────────────────────────────
  static const Color accentGreen = Color(0xFF00D4AA);
  static const Color accentOrange = Color(0xFFFF8C42);
  static const Color accentBlue = Color(0xFF4FC3F7);
  static const Color accentPurple = Color(0xFFAB8BFF);
  static const Color accentPink = Color(0xFFFF6B9D);
  static const Color accentYellow = Color(0xFFFFD166);

  // ─── Text ─────────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFF0F4F8);
  static const Color textSecondary = Color(0xFFABB8C3);
  static const Color textHint = Color(0xFF6B7E8D);

  // ─── Status ───────────────────────────────────────────────────────────────
  static const Color online = Color(0xFF00D4AA);
  static const Color offline = Color(0xFF6B7E8D);
  static const Color error = Color(0xFFFF6B6B);
  static const Color warning = Color(0xFFFFD166);
  static const Color cached = Color(0xFFFFAA4C);

  // ─── Divider ──────────────────────────────────────────────────────────────
  static const Color divider = Color(0xFF2A3D52);

  /// Mengembalikan warna accent berdasarkan index sensor untuk variasi visual.
  static Color accentForIndex(int index) {
    const accents = [
      accentOrange,
      accentBlue,
      accentGreen,
      accentYellow,
      accentPurple,
      accentPink,
    ];
    return accents[index % accents.length];
  }
}

/// Konstanta radius, spacing, dan typography.
abstract class AppStyle {
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;

  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;

  /// BoxDecoration kartu dengan gradient glassmorphism subtle.
  static BoxDecoration cardDecoration({
    Color? color,
    double radius = radiusLg,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: color ?? AppColors.cardBg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? AppColors.divider,
        width: 1,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x33000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    );
  }
}
