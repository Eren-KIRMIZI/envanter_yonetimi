import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../shared/models/product_model.dart';
import '../../../shared/models/credit_model.dart';
import '../../../shared/models/sales_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../products/providers/sales_provider.dart';
import '../../credit/providers/credit_provider.dart';
import '../../products/providers/product_provider.dart';
import 'report_cards.dart';

String _getCurrentMonth() {
  final months = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];
  final now = DateTime.now();
  return '${months[now.month - 1]} ${now.year}';
}

/// Düşük stok raporu.
void showLowStockReportSheet(
    BuildContext context, List<ProductModel> products) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: withOpacity(AppTheme.errorColor, 0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.trending_down, color: AppTheme.errorColor),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Düşük Stok Raporu',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${products.length} ürün',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Expanded(
            child: products.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle, size: 64, color: AppTheme.successColor),
                        SizedBox(height: 16),
                        Text('Tüm stok seviyeleri yeterli!'),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: withOpacity(AppTheme.errorColor, 0.1),
                            child: const Icon(Icons.warning, color: AppTheme.errorColor),
                          ),
                          title: Text(product.name),
                          subtitle: Text(
                            'Stok: ${product.stock.toStringAsFixed(0)} / Min: ${product.minStock.toStringAsFixed(0)} ${product.unit}',
                          ),
                          trailing: Text(
                            '₺${product.price.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}

/// Veresiye özeti.
void showCreditSummarySheet(BuildContext context, CreditProvider creditProvider) {
  final activeCredits = creditProvider.activeCredits;
  final overdueCredits = creditProvider.overdueCredits;
  final paidCredits = creditProvider.paidCredits;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: withOpacity(AppTheme.warningColor, 0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.account_balance_wallet, color: AppTheme.warningColor),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Veresiye Özet',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _summaryItem('Aktif', activeCredits.length, AppTheme.warningColor),
                    _summaryItem('Vadesi Geçen', overdueCredits.length, AppTheme.errorColor),
                    _summaryItem('Ödenen', paidCredits.length, AppTheme.successColor),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: AppTheme.primaryColor,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'TOPLAM ALACAK',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                Text(
                  '₺${creditProvider.totalCreditAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              children: [
                if (overdueCredits.isNotEmpty) ...[
                  const Text(
                    'Vadesi Geçenler',
                    style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.errorColor),
                  ),
                  const SizedBox(height: 8),
                  ...overdueCredits.map((credit) => _creditListItem(credit, AppTheme.errorColor)),
                  const SizedBox(height: 16),
                ],
                if (activeCredits.isNotEmpty) ...[
                  const Text(
                    'Aktif Veresiyeler',
                    style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.warningColor),
                  ),
                  const SizedBox(height: 8),
                  ...activeCredits.map((credit) => _creditListItem(credit, AppTheme.warningColor)),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _summaryItem(String label, int count, Color color) {
  return Column(
    children: [
      Text(
        count.toString(),
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
      Text(label, style: TextStyle(color: Colors.grey[600])),
    ],
  );
}

Widget _creditListItem(CreditModel credit, Color color) {
  return Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: withOpacity(color, 0.1),
        child: Icon(Icons.person, color: color),
      ),
      title: Text(credit.customerFullName),
      subtitle: Text(credit.customerPhone),
      trailing: Text(
        '₺${credit.remainingAmount.toStringAsFixed(2)}',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: color,
          fontSize: 16,
        ),
      ),
    ),
  );
}

/// En çok satan ürünler (gerçek satış verisi).
Future<void> showPopularProductsSheet(BuildContext context) async {
  final salesProvider = context.read<SalesProvider>();
  final topProducts = await salesProvider.getTopProducts(days: 30, limit: 20);

  if (!context.mounted) return;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: withOpacity(AppTheme.successColor, 0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.trending_up, color: AppTheme.successColor),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'En Çok Satan Ürünler',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Son 30 gün • satış adedine göre',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${topProducts.length} ürün',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Expanded(
            child: topProducts.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'Henüz satış verisi yok',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: topProducts.length,
                    itemBuilder: (context, index) {
                      final item = topProducts[index];
                      final quantity = (item['quantity'] ?? 0).toDouble();
                      final total = (item['total'] ?? 0.0).toDouble();
                      final name = (item['product_name'] ?? '').toString();
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: index < 3
                                ? withOpacity(AppTheme.successColor, 0.15)
                                : withOpacity(Colors.grey, 0.1),
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: index < 3 ? AppTheme.successColor : Colors.grey,
                              ),
                            ),
                          ),
                          title: Text(name),
                          subtitle: Text('${quantity.toStringAsFixed(0)} adet satıldı'),
                          trailing: Text(
                            '₺${total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.successColor,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}

/// Aylık özet.
void showMonthlySummarySheet(
  BuildContext context,
  ProductProvider productProvider,
  CreditProvider creditProvider,
) {
  final lowStockCount = productProvider.getLowStockProducts().length;
  final totalProducts = productProvider.products.length;
  final totalCreditAmount = creditProvider.totalCreditAmount;
  final activeCredits = creditProvider.activeCredits.length;
  final paidCredits = creditProvider.paidCredits.length;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_month, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Text(
                _getCurrentMonth(),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _summaryCard(
            title: 'Stok Durumu',
            icon: Icons.inventory,
            color: AppTheme.primaryColor,
            items: [
              SummaryItem('Toplam Ürün', totalProducts.toString()),
              SummaryItem('Düşük Stok', lowStockCount.toString()),
            ],
          ),
          const SizedBox(height: 16),
          _summaryCard(
            title: 'Veresiye Durumu',
            icon: Icons.account_balance_wallet,
            color: AppTheme.warningColor,
            items: [
              SummaryItem('Toplam Alacak', '₺${totalCreditAmount.toStringAsFixed(2)}'),
              SummaryItem('Aktif Kayıt', activeCredits.toString()),
              SummaryItem('Ödenen Kayıt', paidCredits.toString()),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kapat'),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _summaryCard({
  required String title,
  required IconData icon,
  required Color color,
  required List<SummaryItem> items,
}) {
  return Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const Divider(),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(item.label),
                    Text(
                      item.value,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              )),
        ],
      ),
    ),
  );
}

/// Satış geçmişi.
void showSalesHistorySheet(
  BuildContext context,
  SalesProvider salesProvider,
  ProductProvider productProvider,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: withOpacity(const Color(0xFF8B5CF6), 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.receipt_long, color: Color(0xFF8B5CF6)),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Satış Geçmişi',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Tüm ürün çıkışları',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _miniSummaryCard(
                          'Toplam Satış',
                          '${salesProvider.sales.length}',
                          Icons.shopping_cart,
                          const Color(0xFF10B981),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _miniSummaryCard(
                          'Toplam Tutar',
                          '₺${salesProvider.totalSalesAmount.toStringAsFixed(2)}',
                          Icons.attach_money,
                          const Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _PaymentTypeBreakdown(sales: salesProvider.sales),
                ],
              ),
            ),
            Expanded(
              child: salesProvider.sales.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long, size: 64, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          Text(
                            'Henüz satış kaydı yok',
                            style: TextStyle(color: Colors.grey[600], fontSize: 16),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: salesProvider.sales.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final sale = salesProvider.sales[index];
                        final product = productProvider.products.firstWhere(
                          (p) => p.id == sale.productId,
                          orElse: () => ProductModel(
                            id: '',
                            name: sale.productName,
                            price: sale.unitPrice,
                            stock: 0,
                            minStock: 0,
                            unit: 'Adet',
                            category: '',
                            barcode: '',
                            sku: '',
                            brand: '',
                            description: '',
                            imageUrls: [],
                            isActive: true,
                            createdAt: DateTime.now(),
                            updatedAt: DateTime.now(),
                            createdBy: '',
                          ),
                        );
                        return _saleCard(
                          sale,
                          product.barcode,
                          onRefund: sale.isRefunded || sale.saleType == 'credit'
                              ? null
                              : () => _confirmRefund(context, sale, salesProvider),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _confirmRefund(
  BuildContext context,
  SalesModel sale,
  SalesProvider salesProvider,
) async {
  final reasonController = TextEditingController();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Satışı İade Et'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${sale.productName} (₺${sale.totalPrice.toStringAsFixed(2)}) satışı iade edilecek ve stok geri yüklenecek.',
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: reasonController,
            decoration: const InputDecoration(
              labelText: 'İade nedeni (opsiyonel)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.errorColor,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('İade Et'),
        ),
      ],
    ),
  );

  if (confirmed == true && context.mounted) {
    final reason = reasonController.text.trim().isEmpty
        ? 'Satış iptali'
        : reasonController.text.trim();
    try {
      await salesProvider.refundSale(sale.id, reason: reason);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${sale.productName} satışı iade edildi, stok geri yüklendi'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('İade başarısız: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
}

class _PaymentTypeBreakdown extends StatelessWidget {
  final List<SalesModel> sales;
  const _PaymentTypeBreakdown({required this.sales});

  @override
  Widget build(BuildContext context) {
    final active = sales.where((s) => !s.isRefunded).toList();
    final cash = active.where((s) => s.saleType == 'cash').fold<double>(0, (s, x) => s + x.totalPrice);
    final card = active.where((s) => s.saleType == 'card').fold<double>(0, (s, x) => s + x.totalPrice);
    final credit = active.where((s) => s.saleType == 'credit').fold<double>(0, (s, x) => s + x.totalPrice);
    final refundedCount = sales.where((s) => s.isRefunded).length;

    Widget item(Color color, String label, double amount) {
      return Expanded(
        child: Column(
          children: [
            Text(
              '₺${amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              item(AppTheme.successColor, 'Nakit', cash),
              item(AppTheme.primaryColor, 'Kart', card),
              item(AppTheme.warningColor, 'Veresiye', credit),
            ],
          ),
          if (refundedCount > 0) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.replay, size: 14, color: Colors.redAccent),
                const SizedBox(width: 4),
                Text(
                  '$refundedCount iade edilmiş satış',
                  style: TextStyle(fontSize: 12, color: Colors.redAccent),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

Widget _miniSummaryCard(String title, String value, IconData icon, Color color) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: withOpacity(color, 0.1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          title,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    ),
  );
}

Widget _saleCard(SalesModel sale, String barcode, {VoidCallback? onRefund}) {
  final dateFormat = DateFormat('dd.MM.yyyy HH:mm');

  Color saleTypeColor;
  String saleTypeText;
  IconData saleTypeIcon;

  switch (sale.saleType) {
    case 'credit':
      saleTypeColor = AppTheme.warningColor;
      saleTypeText = 'Veresiye';
      saleTypeIcon = Icons.credit_card;
      break;
    case 'card':
      saleTypeColor = AppTheme.primaryColor;
      saleTypeText = 'Kart';
      saleTypeIcon = Icons.payment;
      break;
    default:
      saleTypeColor = AppTheme.successColor;
      saleTypeText = 'Nakit';
      saleTypeIcon = Icons.payments;
  }

  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.grey[200]!),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sale.productName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 14, color: Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text(
                        dateFormat.format(sale.saleDate),
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: withOpacity(saleTypeColor, 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(saleTypeIcon, size: 14, color: saleTypeColor),
                  const SizedBox(width: 4),
                  Text(
                    saleTypeText,
                    style: TextStyle(
                      color: saleTypeColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (sale.isRefunded) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red[100]!),
            ),
            child: Row(
              children: [
                const Icon(Icons.replay, size: 16, color: Colors.redAccent),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'İade Edildi',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      if (sale.refundReason != null &&
                          sale.refundReason!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          sale.refundReason!,
                          style: TextStyle(color: Colors.red[400], fontSize: 11),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (barcode.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.qr_code, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  barcode,
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _saleDetail('Miktar', '${sale.quantity.toStringAsFixed(0)}'),
              Container(width: 1, height: 30, color: Colors.grey[300]),
              _saleDetail('Birim Fiyat', '₺${sale.unitPrice.toStringAsFixed(2)}'),
              Container(width: 1, height: 30, color: Colors.grey[300]),
              _saleDetail('Toplam', '₺${sale.totalPrice.toStringAsFixed(2)}', isHighlight: true),
            ],
          ),
        ),
        if (onRefund != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onRefund,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.errorColor,
                side: const BorderSide(color: AppTheme.errorColor),
              ),
              icon: const Icon(Icons.replay, size: 18),
              label: const Text('Satışı İade Et'),
            ),
          ),
        ],
      ],
    ),
  );
}

Widget _saleDetail(String label, String value, {bool isHighlight = false}) {
  return Column(
    children: [
      Text(
        label,
        style: TextStyle(color: Colors.grey[600], fontSize: 11),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: isHighlight ? 16 : 14,
          color: isHighlight ? AppTheme.successColor : Colors.black,
        ),
      ),
    ],
  );
}
