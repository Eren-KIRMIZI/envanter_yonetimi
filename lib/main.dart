import 'package:flutter/material.dart';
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
import 'shared/widgets/main_navigation.dart';
import 'shared/widgets/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Türkçe locale verilerini başlat
  await initializeDateFormatting('tr_TR', null);

  runApp(const StokyaApp());
}

class StokyaApp extends StatelessWidget {
  const StokyaApp({super.key});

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
