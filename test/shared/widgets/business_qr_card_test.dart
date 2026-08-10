import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stokya/shared/widgets/business_qr_card.dart';

const _url = 'https://stokya.com/business/42';
const _name = 'Test Kıraathanesi';

void main() {
  setUp(() {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        if (call.method == 'canLaunch') return true;
        if (call.method == 'launch') return true;
        return null;
      },
    );
  });

  Widget build() {
    return MaterialApp(
      home: Scaffold(
        body: BusinessQrCard(businessName: _name, storefrontUrl: _url),
      ),
    );
  }

  testWidgets('işletme adı, url ve QR kod render edilir', (tester) async {
    await tester.pumpWidget(build());

    expect(find.text(_name), findsOneWidget);
    expect(find.text(_url), findsOneWidget);
    expect(find.byType(BarcodeWidget), findsOneWidget);
    expect(find.text('Kopyala'), findsOneWidget);
    expect(find.text("WhatsApp'ta Paylaş"), findsOneWidget);
  });

  testWidgets('Kopyala butonu vitrin linkini panoya kopyalar', (tester) async {
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });

    await tester.pumpWidget(build());
    await tester.tap(find.text('Kopyala'));
    await tester.pump();

    expect(copied, _url);
    expect(find.text('Vitrin linki kopyalandı'), findsOneWidget);
  });

  testWidgets('WhatsApp paylaş butonu tıklanabilir ve hata vermez', (tester) async {
    await tester.pumpWidget(build());
    await tester.tap(find.text("WhatsApp'ta Paylaş"));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
