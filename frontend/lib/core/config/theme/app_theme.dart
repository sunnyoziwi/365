import 'package:flutter/material.dart';

// =====================================================
// APP THEME — Green Nature
// =====================================================

class AppTheme {
  AppTheme._();

  static const Color primary      = Color(0xFF2D7A4F);
  static const Color primaryLight = Color(0xFF3A9E65);
  static const Color primaryDark  = Color(0xFF1F5C3A);
  static const Color accent       = Color(0xFFF5A623);
  static const Color accentDark   = Color(0xFFE09015);

  // ── Grey scale ──────────────────────────────────────
  static const Color grey50  = Color(0xFFFAFAFA);
  static const Color grey100 = Color(0xFFF5F5F5);
  static const Color grey200 = Color(0xFFEEEEEE);
  static const Color grey300 = Color(0xFFE0E0E0);
  static const Color grey400 = Color(0xFFBDBDBD);
  static const Color grey500 = Color(0xFF9E9E9E);
  static const Color grey600 = Color(0xFF757575);
  static const Color grey700 = Color(0xFF616161);

  // ── Text ────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF111111);
  static const Color textSecondary = Color(0xFF333333);
  static const Color textBody      = Color(0xFF444444);
  static const Color textMuted     = Color(0xFF888888);
  static const Color textDisabled  = Color(0xFFAAAAAA);
  static const Color black87       = Color(0xDD000000);

  // ── Borders ─────────────────────────────────────────
  static const Color borderStrong  = Color(0xFFDDDDDD);
  static const Color borderDefault = Color(0xFFE0E0E0);
  static const Color borderLight   = Color(0xFFEEEEEE);

  // ── Semantic ────────────────────────────────────────
  static const Color link       = Color(0xFF448AFF); // Colors.blueAccent equivalent
  static const Color starRating = Color(0xFFFFC107); // Colors.amber equivalent

  // ── Marker ──────────────────────────────────────────
  static const Color markerSelectedBg    = Color(0xFF111111);
  static const Color markerNormalBorder  = Color(0xFFDDDDDD);
  static const Color markerPriceMuted    = Color(0xFF888888);
  static const Color markerPriceSelected = Color(0xCCFFFFFF);

  // ── Map palette ─────────────────────────────────────
  static const Color mapLand          = Color(0xFFF2EDE5);
  static const Color mapWater         = Color(0xFFC9DDF0);
  static const Color mapWaterLabel    = Color(0xFF8AAFC4);
  static const Color mapHighway       = Color(0xFFEDE9E1);
  static const Color mapHighwayStroke = Color(0xFFDDD9D0);
  static const Color mapRoadLabel     = Color(0xFFAAAAAA);
  static const Color mapAdminLabel    = Color(0xFF888888);

  // ── Itinerary day route colors ──────────────────────
  static const List<Color> dayRouteColors = [
    Color(0xFF4285F4),
    Color(0xFFEA4335),
    Color(0xFF34A853),
    Color(0xFFFFBB00),
    Color(0xFF9C27B0),
    Color(0xFFFF6D00),
    Color(0xFF00BCD4),
  ];

  // ── Light Theme ───────────────────────────────────
  static final ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary:        Color(0xFF2D7A4F),
      onPrimary:      Colors.white,
      secondary:      Color(0xFFF5A623),
      onSecondary:    Colors.white,
      surface:        Colors.white,
      onSurface:      Color(0xFF1A1A1A),
      surfaceVariant: Color(0xFFF5F5F5),
      outline:        Color(0xFFE0E0E0),
    ),
    scaffoldBackgroundColor: Colors.white,
    cardColor: Colors.white,
    canvasColor: AppColors.light.cardBg,
    dividerColor: const Color(0xFFEEEEEE),
    textTheme: const TextTheme(
      headlineLarge:  TextStyle(fontSize: 24, fontWeight: FontWeight.bold,  color: Color(0xFF1A1A1A)),
      headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.bold,  color: Color(0xFF1A1A1A)),
      titleLarge:     TextStyle(fontSize: 17, fontWeight: FontWeight.w600,  color: Color(0xFF1A1A1A)),
      titleMedium:    TextStyle(fontSize: 15, fontWeight: FontWeight.w500,  color: Color(0xFF1A1A1A)),
      bodyLarge:      TextStyle(fontSize: 15, fontWeight: FontWeight.normal,color: Color(0xFF2A2A2A)),
      bodyMedium:     TextStyle(fontSize: 13, fontWeight: FontWeight.normal,color: Color(0xFF555555)),
      bodySmall:      TextStyle(fontSize: 11, fontWeight: FontWeight.normal,color: Color(0xFF888888)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.light.cardBg,
      surfaceTintColor: AppColors.light.cardBg,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.borderLight),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(AppColors.light.cardBg),
        surfaceTintColor: WidgetStatePropertyAll(AppColors.light.cardBg),
        elevation: const WidgetStatePropertyAll(8),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppTheme.borderLight),
          ),
        ),
      ),
    ),
    extensions: const [AppColors.light],
  );

  // ── Dark Theme ────────────────────────────────────
  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary:        Color(0xFF3A9E65),
      onPrimary:      Colors.white,
      secondary:      Color(0xFFF5A623),
      onSecondary:    Colors.white,
      surface:        Color(0xFF141414),
      onSurface:      Color(0xFFF0F0F0),
      surfaceVariant: Color(0xFF1E1E1E),
      outline:        Color(0xFF2E2E2E),
    ),
    scaffoldBackgroundColor: const Color(0xFF0D0D0D),
    cardColor: const Color(0xFF1A1A1A),
    canvasColor: AppColors.dark.cardBg,
    dividerColor: const Color(0xFF2A2A2A),
    textTheme: const TextTheme(
      headlineLarge:  TextStyle(fontSize: 24, fontWeight: FontWeight.bold,  color: Color(0xFFF0F0F0)),
      headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.bold,  color: Color(0xFFF0F0F0)),
      titleLarge:     TextStyle(fontSize: 17, fontWeight: FontWeight.w600,  color: Color(0xFFF0F0F0)),
      titleMedium:    TextStyle(fontSize: 15, fontWeight: FontWeight.w500,  color: Color(0xFFF0F0F0)),
      bodyLarge:      TextStyle(fontSize: 15, fontWeight: FontWeight.normal,color: Color(0xFFE0E0E0)),
      bodyMedium:     TextStyle(fontSize: 13, fontWeight: FontWeight.normal,color: Color(0xFFAAAAAA)),
      bodySmall:      TextStyle(fontSize: 11, fontWeight: FontWeight.normal,color: Color(0xFF777777)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.dark.cardBg,
      surfaceTintColor: AppColors.dark.cardBg,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.dark.cardBorder),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(AppColors.dark.cardBg),
        surfaceTintColor: WidgetStatePropertyAll(AppColors.dark.cardBg),
        elevation: const WidgetStatePropertyAll(8),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: AppColors.dark.cardBorder),
          ),
        ),
      ),
    ),
    extensions: const [AppColors.dark],
  );
}

// =====================================================
// APP COLORS
// =====================================================
class AppColors extends ThemeExtension<AppColors> {
  final Color cardBg;
  final Color cardBorder;
  final Color inputBg;
  final Color sidebarBg;
  final Color sidebarSelected;
  final Color sidebarSelectedText;
  final Color ctaButton;
  final Color ctaButtonText;
  final Color primaryButton;
  final Color overlay;
  final Color starColor;
  final Color tagBg;
  final Color tagText;

  const AppColors({
    required this.cardBg, required this.cardBorder, required this.inputBg,
    required this.sidebarBg, required this.sidebarSelected, required this.sidebarSelectedText,
    required this.ctaButton, required this.ctaButtonText, required this.primaryButton,
    required this.overlay, required this.starColor, required this.tagBg, required this.tagText,
  });

  static const light = AppColors(
    cardBg: Color(0xFFFFFFFF), cardBorder: Color(0xFFEEEEEE), inputBg: Color(0xFFF5F5F5),
    sidebarBg: Color(0xFFFAFAFA), sidebarSelected: Color(0xFFEAF5EE), sidebarSelectedText: Color(0xFF2D7A4F),
    ctaButton: Color(0xFFF5A623), ctaButtonText: Colors.white, primaryButton: Color(0xFF2D7A4F),
    overlay: Color(0x55000000), starColor: Color(0xFFF5A623), tagBg: Color(0xFFF0F0F0), tagText: Color(0xFF666666),
  );

  static const dark = AppColors(
    cardBg: Color(0xFF1A1A1A), cardBorder: Color(0xFF2A2A2A), inputBg: Color(0xFF1E1E1E),
    sidebarBg: Color(0xFF111111), sidebarSelected: Color(0xFF1A3326), sidebarSelectedText: Color(0xFF3A9E65),
    ctaButton: Color(0xFFF5A623), ctaButtonText: Colors.white, primaryButton: Color(0xFF3A9E65),
    overlay: Color(0x77000000), starColor: Color(0xFFF5A623), tagBg: Color(0xFF252525), tagText: Color(0xFFAAAAAA),
  );

  @override
  AppColors copyWith({
    Color? cardBg, Color? cardBorder, Color? inputBg, Color? sidebarBg, Color? sidebarSelected,
    Color? sidebarSelectedText, Color? ctaButton, Color? ctaButtonText, Color? primaryButton,
    Color? overlay, Color? starColor, Color? tagBg, Color? tagText,
  }) => AppColors(
    cardBg: cardBg ?? this.cardBg, cardBorder: cardBorder ?? this.cardBorder, inputBg: inputBg ?? this.inputBg,
    sidebarBg: sidebarBg ?? this.sidebarBg, sidebarSelected: sidebarSelected ?? this.sidebarSelected,
    sidebarSelectedText: sidebarSelectedText ?? this.sidebarSelectedText, ctaButton: ctaButton ?? this.ctaButton,
    ctaButtonText: ctaButtonText ?? this.ctaButtonText, primaryButton: primaryButton ?? this.primaryButton,
    overlay: overlay ?? this.overlay, starColor: starColor ?? this.starColor, tagBg: tagBg ?? this.tagBg,
    tagText: tagText ?? this.tagText,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      cardBg: Color.lerp(cardBg, other.cardBg, t)!, cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      inputBg: Color.lerp(inputBg, other.inputBg, t)!, sidebarBg: Color.lerp(sidebarBg, other.sidebarBg, t)!,
      sidebarSelected: Color.lerp(sidebarSelected, other.sidebarSelected, t)!,
      sidebarSelectedText: Color.lerp(sidebarSelectedText, other.sidebarSelectedText, t)!,
      ctaButton: Color.lerp(ctaButton, other.ctaButton, t)!, ctaButtonText: Color.lerp(ctaButtonText, other.ctaButtonText, t)!,
      primaryButton: Color.lerp(primaryButton, other.primaryButton, t)!, overlay: Color.lerp(overlay, other.overlay, t)!,
      starColor: Color.lerp(starColor, other.starColor, t)!, tagBg: Color.lerp(tagBg, other.tagBg, t)!,
      tagText: Color.lerp(tagText, other.tagText, t)!,
    );
  }
}

// =====================================================
// THEME NOTIFIER
// =====================================================
class ThemeNotifier extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode  => _mode;
  bool get isDark     => _mode == ThemeMode.dark;
  bool get isLight    => _mode == ThemeMode.light;

  void setLight()  { _mode = ThemeMode.light;  notifyListeners(); }
  void setDark()   { _mode = ThemeMode.dark;   notifyListeners(); }
  void setSystem() { _mode = ThemeMode.system; notifyListeners(); }
  void toggle()    { _mode = isDark ? ThemeMode.light : ThemeMode.dark; notifyListeners(); }
}