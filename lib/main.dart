import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'features/appointments/providers/appointment_provider.dart';
import 'shared/providers/auth_provider.dart';
import 'shared/providers/app_provider.dart';
import 'features/products/providers/product_provider.dart';
import 'features/products/providers/favorites_provider.dart';
import 'features/credit/providers/credit_provider.dart';
import 'features/notes/providers/notes_provider.dart';
import 'features/products/providers/sales_provider.dart';

import 'features/home/screens/home_page.dart';
import 'features/home/screens/storefront_screen.dart';
import 'shared/widgets/main_navigation.dart';
import 'shared/widgets/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Temiz path URL'leri: https://stokya.com/business/{id} (QR/link derin linki)
  usePathUrlStrategy();

  // Türkçe locale verilerini başlat
  await initializeDateFormatting('tr_TR', null);

  runApp(const StokyaApp());
}

class StokyaApp extends StatefulWidget {
  const StokyaApp({super.key});

  @override
  State<StokyaApp> createState() => _StokyaAppState();
}

class _StokyaAppState extends State<StokyaApp> {
  // Web'de /business/:id path'inden gelen QR/link derin linki.
  // Varsa uygulama açılışında doğrudan o işletmenin vitrini gösterilir.
  final String? _storefrontBusinessId = kIsWeb
      ? AppConstants.storefrontBusinessIdFromUri(Uri.base)
      : null;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ChangeNotifierProvider(create: (_) => CreditProvider()),
        ChangeNotifierProvider(create: (_) => NotesProvider()),
        ChangeNotifierProvider(create: (_) => SalesProvider()),
        ChangeNotifierProvider(create: (_) => AppointmentProvider()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            // Oturum geri yüklenirken splash göster
            if (authProvider.isRestoring) {
              return const SplashScreen();
            }
            // QR/link ile gelen ziyaretçi: doğrudan işletme vitrini
            final storefrontId = _storefrontBusinessId;
            if (storefrontId != null) {
              return StorefrontScreen(businessId: storefrontId);
            }
            // Auth durumuna göre yönlendirme
            if (authProvider.isAuthenticated) {
              return const MainNavigation();
            } else {
              return const HomePage();
            }
          },
        ),
      ),
    );
  }
}
