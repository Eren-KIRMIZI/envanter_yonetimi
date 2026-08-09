import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../products/providers/product_provider.dart';
import '../../products/providers/sales_provider.dart';
import '../../credit/providers/credit_provider.dart';
import '../widgets/report_cards.dart';
import '../widgets/report_sheets.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  @override
  void initState() {
    super.initState();
    // Verileri yükle
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadProducts();
      context.read<CreditProvider>().loadCredits();
      context.read<SalesProvider>().loadAllSales();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Raporlar')),
      body: Consumer2<ProductProvider, CreditProvider>(
        builder: (context, productProvider, creditProvider, child) {
          final lowStockProducts = productProvider.getLowStockProducts();
          final totalCreditAmount = creditProvider.totalCreditAmount;
          final activeCreditCount = creditProvider.activeCreditCount;

          final items = <Map<String, dynamic>>[
            {
              'title': 'Düşük Stok',
              'icon': Icons.trending_down,
              'color': AppTheme.errorColor,
              'subtitle': '${lowStockProducts.length} ürün',
              'onTap': () => showLowStockReportSheet(context, lowStockProducts),
            },
            {
              'title': 'Veresiye Toplam',
              'icon': Icons.account_balance_wallet,
              'color': AppTheme.warningColor,
              'subtitle': '₺${totalCreditAmount.toStringAsFixed(2)} ($activeCreditCount kayıt)',
              'onTap': () => showCreditSummarySheet(context, creditProvider),
            },
            {
              'title': 'En Çok Satan',
              'icon': Icons.trending_up,
              'color': AppTheme.successColor,
              'subtitle': 'Son 30 gün',
              'onTap': () => showPopularProductsSheet(context),
            },
            {
              'title': 'Aylık Özet',
              'icon': Icons.calendar_month,
              'color': AppTheme.primaryColor,
              'subtitle': _getCurrentMonth(),
              'onTap': () => showMonthlySummarySheet(
                  context, productProvider, creditProvider),
            },
            {
              'title': 'Satış Geçmişi',
              'icon': Icons.receipt_long,
              'color': const Color(0xFF8B5CF6),
              'subtitle': 'Detaylı ürün çıkışı',
              'onTap': () => showSalesHistorySheet(
                  context, context.read<SalesProvider>(), productProvider),
            },
          ];

          return RefreshIndicator(
            onRefresh: () async {
              await productProvider.loadProducts();
              await creditProvider.loadCredits();
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) {
                final it = items[index];
                return ReportCard(
                  title: it['title'] as String,
                  icon: it['icon'] as IconData,
                  color: it['color'] as Color,
                  subtitle: it['subtitle'] as String,
                  onTap: it['onTap'] as VoidCallback,
                );
              },
            ),
          );
        },
      ),
    );
  }

  String _getCurrentMonth() {
    final months = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    final now = DateTime.now();
    return '${months[now.month - 1]} ${now.year}';
  }
}
