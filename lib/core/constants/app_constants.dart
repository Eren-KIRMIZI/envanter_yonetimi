import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConstants {
  // App Info
  static const String appName = 'Stokya';
  static const String appVersion = '1.0.0';

  // Colors (Stokya marka paleti: Turuncu + Lacivert)
  static const String primaryColorHex = '#f97316'; // Turuncu (marka)
  static const String navyColorHex = '#1e293b'; // Lacivert
  static const String backgroundColorHex = '#f7f9fb'; // Açık zemin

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

  // Product Categories — TEK KAYNAK.
  // Ekranlardaki kategori listeleri buradan türetilir (isim/ikon/renk/gradyan).
  static const List<Map<String, dynamic>> categoryStyles = [
    {'name': 'Nalburiye', 'icon': Icons.hardware, 'color': Color(0xFF8B5CF6), 'gradient': [Color(0xFF8B5CF6), Color(0xFF7C3AED)]},
    {'name': 'Boya', 'icon': Icons.format_paint, 'color': Color(0xFFEC4899), 'gradient': [Color(0xFFEC4899), Color(0xFFDB2777)]},
    {'name': 'Elektrik', 'icon': Icons.electrical_services, 'color': Color(0xFFF59E0B), 'gradient': [Color(0xFFF59E0B), Color(0xFFD97706)]},
    {'name': 'Tesisat', 'icon': Icons.plumbing, 'color': Color(0xFF3B82F6), 'gradient': [Color(0xFF3B82F6), Color(0xFF2563EB)]},
    {'name': 'Hırdavat', 'icon': Icons.build, 'color': Color(0xFF10B981), 'gradient': [Color(0xFF10B981), Color(0xFF059669)]},
    {'name': 'Bahçe', 'icon': Icons.yard, 'color': Color(0xFF22C55E), 'gradient': [Color(0xFF22C55E), Color(0xFF16A34A)]},
    {'name': 'İnşaat', 'icon': Icons.construction, 'color': Color(0xFFEF4444), 'gradient': [Color(0xFFEF4444), Color(0xFFDC2626)]},
    {'name': 'Otomotiv', 'icon': Icons.directions_car, 'color': Color(0xFF0EA5E9), 'gradient': [Color(0xFF0EA5E9), Color(0xFF0284C7)]},
    {'name': 'Temizlik', 'icon': Icons.cleaning_services, 'color': Color(0xFF14B8A6), 'gradient': [Color(0xFF14B8A6), Color(0xFF0D9488)]},
    {'name': 'Diğer', 'icon': Icons.more_horiz, 'color': Color(0xFF6B7280), 'gradient': [Color(0xFF6B7280), Color(0xFF4B5563)]},
  ];

  static final List<String> productCategories = [
    for (final c in categoryStyles) c['name'] as String,
  ];

  static const String defaultProductCategory = 'Nalburiye';

  // Vitrin (Storefront) URL
  // Derleme sırasında --dart-define=STORE_URL=https://... ile özelleştirilebilir.
  // Web'de varsayılan olarak uygulamanın barındırıldığı origin kullanılır.
  static String get storefrontBaseUrl {
    const fromEnv = String.fromEnvironment('STORE_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (kIsWeb) {
      final uri = Uri.base;
      if (uri.host.isNotEmpty) {
        final port =
            uri.hasPort && uri.port != 80 && uri.port != 443
                ? ':${uri.port}'
                : '';
        return '${uri.scheme}://${uri.host}$port';
      }
    }
    return 'https://stokya.com';
  }

  // İşletme vitrini için QR kodunda kullanılacak link
  static String storefrontUrl(String businessId) =>
      '$storefrontBaseUrl/business/$businessId';

  // Verilen URI'den vitrin işletme id'sini çıkarır.
  // Hem temiz path (/business/42) hem hash (#/business/42) formunu destekler.
  static String? storefrontBusinessIdFromUri(Uri base) {
    String? path;
    if (base.pathSegments.isNotEmpty && base.pathSegments.first.isNotEmpty) {
      path = base.path;
    } else if (base.fragment.isNotEmpty) {
      path = base.fragment;
    }
    if (path == null) return null;
    final segments = path.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty || segments.first != 'business') return null;
    if (segments.length < 2) return null;
    final id = segments[1].trim();
    if (id.isEmpty) return null;
    return id;
  }

  // Settings
  static const String themeKey = 'theme_mode';
  static const String languageKey = 'language_code';
  static const String userRoleKey = 'user_role';
  static const String offlineModeKey = 'offline_mode';
  static const String offlineSyncKey = 'offline_sync';
  static const String productsDefaultViewKey = 'products_default_view';

  // Performance
  static const int maxProductsPerPage = 50;
  static const int barcodeReadTimeout = 1000; // ms
  static const int syncTimeout = 30000; // ms
}
