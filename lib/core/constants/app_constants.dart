class AppConstants {
  // App Info
  static const String appName = 'Stokya';
  static const String appVersion = '1.0.0';

  // Colors (Stokya marka paleti: Turuncu + Lacivert)
  static const String primaryColorHex = '#f97316'; // Turuncu
  static const String navyColorHex = '#1e293b'; // Lacivert
  static const String backgroundColorHex = '#ffffff'; // Beyaz

  // User Roles
  static const String adminRole = 'admin';
  static const String employeeRole = 'employee';

  // Product Units
  static const List<String> productUnits = [
    'adet',
    'kg',
    'litre',
    'metre',
    'm²',
    'm³',
  ];

  // Product Categories (tek kaynak; ekranlardaki listeler buradan türetilir)
  static const List<String> productCategories = [
    'Nalburiye',
    'Boya',
    'Elektrik',
    'Tesisat',
    'Hırdavat',
    'Bahçe',
    'İnşaat',
    'Otomotiv',
    'Temizlik',
    'Diğer',
  ];

  static const String defaultProductCategory = 'Nalburiye';

  // Settings
  static const String themeKey = 'theme_mode';
  static const String languageKey = 'language_code';
  static const String userRoleKey = 'user_role';
  static const String offlineModeKey = 'offline_mode';

  // Performance
  static const int maxProductsPerPage = 50;
  static const int barcodeReadTimeout = 1000; // ms
  static const int syncTimeout = 30000; // ms
}
