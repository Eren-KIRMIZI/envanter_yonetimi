import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:stokya/main.dart' as app;

// Uygulama boot smoke testi: gerçek cihaz/emulator üzerinde
// uygulamanın hatasız açılıp ana ekrana (giriş yapmamış ziyaretçi)
// yönlendirdiğini doğrular.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('uygulama başlar ve giriş ekranına yönlendirir', (tester) async {
    app.main();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull, reason: 'uygulama hatasız başlamalı');

    // Oturum yoksa ziyaretçi olarak giriş ekranına düşer.
    expect(find.byType(Scaffold), findsWidgets);
    expect(find.byTooltip('Giriş Yap'), findsOneWidget);
  });
}
