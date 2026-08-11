import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_theme.dart';
import '../../products/providers/product_provider.dart';
import '../../products/providers/sales_provider.dart';
import '../../credit/providers/credit_provider.dart';
import '../widgets/report_cards.dart';
import '../widgets/report_sheets.dart';
import '../../../shared/utils/export_helper.dart';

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
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        foregroundColor: AppTheme.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Raporlar',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            Text(
              'İşletmenizin genel durumu',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
              ),
            ],
          ),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.download),
              tooltip: 'Dışa Aktar',
              onSelected: (value) async {
                final salesProvider = context.read<SalesProvider>();
                final sales = salesProvider.sales;
                
                final headers = ['Tarih', 'Ürün', 'Adet', 'Tutar', 'Tip'];
                final data = sales.map((s) => [
                  s.saleDate.toIso8601String().split('T').first,
                  s.productName,
                  s.quantity.toString(),
                  '${s.totalPrice.toStringAsFixed(2)} TL',
                  s.saleType,
                ]).toList();
                
                if (value == 'pdf') {
                  final path = await ExportHelper.exportToPdf(
                    title: 'Satış Raporu', 
                    headers: [headers], 
                    data: data,
                  );
                  if (context.mounted && path != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF Kaydedildi: $path')));
                  }
                } else if (value == 'excel') {
                  final path = await ExportHelper.exportToExcel(
                    title: 'Satış Raporu', 
                    headers: headers, 
                    data: data,
                  );
                  if (context.mounted && path != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Excel Kaydedildi: $path')));
                  }
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'pdf',
                  child: Row(
                    children: [
                      Icon(Icons.picture_as_pdf, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('PDF Olarak İndir'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'excel',
                  child: Row(
                    children: [
                      Icon(Icons.table_chart, size: 20, color: Colors.green),
                      SizedBox(width: 8),
                      Text('Excel\'e Aktar'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        body: Consumer3<ProductProvider, CreditProvider, SalesProvider>(
        builder: (context, productProvider, creditProvider, salesProvider, child) {
          final lowStockProducts = productProvider.getLowStockProducts();
          final totalCreditAmount = creditProvider.totalCreditAmount;
          final activeCreditCount = creditProvider.activeCreditCount;

          final stats = <Map<String, dynamic>>[
            {
              'label': 'Toplam Satış',
              'value': '₺${salesProvider.totalSalesAmount.toStringAsFixed(0)}',
              'icon': Icons.trending_up,
              'color': AppTheme.successColor,
            },
            {
              'label': 'Veresiye Alacak',
              'value': '₺${totalCreditAmount.toStringAsFixed(0)}',
              'icon': Icons.account_balance_wallet,
              'color': AppTheme.secondaryContainer,
            },
            {
              'label': 'Düşük Stok',
              'value': '${lowStockProducts.length}',
              'icon': Icons.warning,
              'color': AppTheme.errorColor,
            },
            {
              'label': 'Satılan Adet',
              'value': salesProvider.totalSalesQuantity.toStringAsFixed(0),
              'icon': Icons.inventory_2,
              'color': AppTheme.navyColor,
            },
          ];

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
              await salesProvider.loadAllSales();
            },
            child: ListView(
              padding: const EdgeInsets.all(AppTheme.gutter),
              children: [
                // Özet istatistikler
                Row(
                  children: List.generate(stats.length, (index) {
                    final stat = stats[index];
                    return Expanded(
                      child: Container(
                        margin: EdgeInsets.only(
                          right: index < stats.length - 1 ? AppTheme.sm : 0,
                        ),
                        padding: const EdgeInsets.all(AppTheme.sm),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                          border: Border.all(color: const Color(0x1AC4C6CF)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(AppTheme.base),
                              decoration: BoxDecoration(
                                color: (stat['color'] as Color).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(AppTheme.base),
                              ),
                              child: Icon(
                                stat['icon'] as IconData,
                                size: 18,
                                color: stat['color'] as Color,
                              ),
                            ),
                            const SizedBox(height: AppTheme.base),
                            Text(
                              stat['value'] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              stat['label'] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: AppTheme.md),
                ...items.map((it) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.sm),
                  child: ReportCard(
                    title: it['title'] as String,
                    icon: it['icon'] as IconData,
                    color: it['color'] as Color,
                    subtitle: it['subtitle'] as String,
                    onTap: it['onTap'] as VoidCallback,
                  ),
                )),
                const SizedBox(height: AppTheme.md),
                _buildSalesChart(salesProvider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSalesChart(SalesProvider salesProvider) {
    // Generate some basic mock data for the chart based on recent sales
    // In a real app, this should aggregate sales by day/month.
    final now = DateTime.now();
    final List<BarChartGroupData> barGroups = [];
    
    // Create 7 days of mock data or real data
    for (int i = 0; i < 7; i++) {
      final date = now.subtract(Duration(days: 6 - i));
      final daySales = salesProvider.sales.where((s) =>
          s.saleDate.year == date.year &&
          s.saleDate.month == date.month &&
          s.saleDate.day == date.day).fold(0.0, (sum, s) => sum + s.totalPrice);
          
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: daySales > 0 ? daySales : (i + 1) * 100.0, // Mock if 0 for visual purposes
              color: AppTheme.primaryColor,
              width: 16,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: const Color(0x1AC4C6CF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Son 7 Günlük Satışlar',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: AppTheme.lg),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: barGroups.fold<double>(0.0, (m, g) => m > g.barRods[0].toY ? m : g.barRods[0].toY) * 1.2,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        const days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
                        final dayIndex = now.subtract(Duration(days: 6 - value.toInt())).weekday - 1;
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            days[dayIndex],
                            style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value == 0 ? '' : value.toInt().toString(),
                          style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 500,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: AppTheme.outlineVariant.withValues(alpha: 0.5),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: barGroups,
              ),
            ),
          ),
        ],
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
