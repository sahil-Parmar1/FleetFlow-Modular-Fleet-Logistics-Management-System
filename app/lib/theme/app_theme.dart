import 'package:flutter/material.dart';

/// FleetFlow design system: professional, high-contrast, fleet/logistics feel.
class AppTheme {
  AppTheme._();

  static const Color primary = Color(0xFF0D47A1);
  static const Color primaryLight = Color(0xFF1565C0);
  static const Color primaryDark = Color(0xFF002171);
  static const Color accent = Color(0xFF00BFA5);
  static const Color surfaceVariant = Color(0xFFE3F2FD);
  static const Color background = Color(0xFFF5F7FA);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF1A1D21);
  static const Color onSurfaceVariant = Color(0xFF5C636A);
  static const Color outline = Color(0xFFB0BEC5);

  /// Status colors for vehicles, drivers, trips
  static const Color statusAvailable = Color(0xFF2E7D32);
  static const Color statusOnTrip = Color(0xFF1565C0);
  static const Color statusInShop = Color(0xFFE65100);
  static const Color statusOutOfService = Color(0xFFC62828);
  static const Color statusDraft = Color(0xFF546E7A);
  static const Color statusCompleted = Color(0xFF2E7D32);
  static const Color statusCancelled = Color(0xFFC62828);
  static const Color statusSuspended = Color(0xFFC62828);
  static const Color statusExpired = Color(0xFFC62828);

  static Color statusColor(String status) {
    switch (status) {
      case 'available':
      case 'off_duty':
      case 'on_duty':
        return statusAvailable;
      case 'on_trip':
      case 'dispatched':
      case 'in_progress':
        return statusOnTrip;
      case 'in_shop':
      case 'scheduled':
        return statusInShop;
      case 'out_of_service':
      case 'cancelled':
      case 'suspended':
        return statusOutOfService;
      case 'completed':
      case 'delivered':
        return statusCompleted;
      case 'draft':
      case 'pending':
        return statusDraft;
      case 'expired':
        return statusExpired;
      default:
        return statusDraft;
    }
  }

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 16;
  static const double spacingLg = 24;
  static const double spacingXl = 32;

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: surfaceVariant,
        secondary: accent,
        surface: cardBg,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        outline: outline,
        error: const Color(0xFFC62828),
        onError: Colors.white,
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: primary,
        foregroundColor: onPrimary,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: onPrimary,
          letterSpacing: 0.2,
        ),
        iconTheme: IconThemeData(color: onPrimary, size: 24),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border:
            OutlineInputBorder(borderRadius: BorderRadius.circular(radiusMd)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: outline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: Color(0xFFC62828)),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: const TextStyle(color: onSurfaceVariant),
        hintStyle: const TextStyle(color: onSurfaceVariant),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusMd)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusMd)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusMd)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 8,
        height: 70,
        backgroundColor: cardBg,
        indicatorColor: surfaceVariant,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: primary);
          }
          return const TextStyle(fontSize: 12, color: onSurfaceVariant);
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSm)),
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
      textTheme: _textTheme,
      dividerTheme: const DividerThemeData(color: outline, thickness: 1),
    );
  }

  static const TextTheme _textTheme = TextTheme(
    headlineMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: onSurface,
        letterSpacing: -0.3),
    headlineSmall:
        TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: onSurface),
    titleLarge:
        TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: onSurface),
    titleMedium:
        TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: onSurface),
    titleSmall:
        TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: onSurface),
    bodyLarge: TextStyle(fontSize: 16, color: onSurface, height: 1.4),
    bodyMedium: TextStyle(fontSize: 14, color: onSurface, height: 1.4),
    bodySmall: TextStyle(fontSize: 12, color: onSurfaceVariant, height: 1.3),
    labelLarge:
        TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: onSurface),
  );
}
