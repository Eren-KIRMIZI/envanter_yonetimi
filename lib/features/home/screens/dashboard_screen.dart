import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/models/product_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../products/providers/product_provider.dart';
import '../../products/providers/sales_provider.dart';
import '../../products/providers/favorites_provider.dart';
import '../../credit/providers/credit_provider.dart';
import '../../products/screens/add_product_screen.dart';
import '../../credit/screens/add_credit_screen.dart';
import '../../scanner/screens/scanner_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _dailySales = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    try {
      final productProvider =
          Provider.of<ProductProvider>(context, listen: false);
      final creditProvider = Provider.of<CreditProvider>(context, listen: false);
      final salesProvider = Provider.of<SalesProvider>(context, listen: false);
      final favoritesProvider =
          Provider.of<FavoritesProvider>(context, listen: false);

      await Future.wait([
        productProvider.loadProducts(),
        creditProvider.loadCredits(),
        favoritesProvider.loadFavorites(),
      ]);
      _dailySales = await salesProvider.getDailySales(days: 7);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 6) return 'İyi geceler';
    if (hour < 12) return 'Günaydın';
    if (hour < 18) return 'İyi günler';
    return 'İyi akşamlar';
  }

  List<ProductModel> get _criticalStock {
    final products = Provider.of<ProductProvider>(context).products;
    return products.where((p) => p.stock <= p.minStock).toList()
      ..sort((a, b) => (a.stock / a.minStock).compareTo(b.stock / b.minStock));
  }

  double get _creditTotal {
    return Provider.of<CreditProvider>(context).totalCreditAmount;
  }

  double get _todaySales {
    if (_dailySales.isEmpty) return 0;
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final row = _dailySales.lastWhere(
      (r) => r['day'] == today,
      orElse: () => {'total': 0.0},
    );
    return (row['total'] ?? 0).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceColor,
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: _loadData,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildGreeting(),
        const SizedBox(height: 20),
        _buildStatsGrid(),
        const SizedBox(height: 20),
        _buildQuickActions(),
        const SizedBox(height: 20),
        _buildDailyChart(),
        const SizedBox(height: 20),
        _buildCriticalStock(),
        const SizedBox(height: 20),
        _buildFavoritesSection(),
      ],
    );
  }

  Widget _buildGreeting() {
    final user = Provider.of<AuthProvider>(context).currentUser;
    final name = (user?.name ?? '').isNotEmpty
        ? user!.name.split(' ').first
        : 'İşletme Sahibi';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppTheme.primaryColor,
              child: const Icon(Icons.storefront, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_greeting(), $name 👋',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.navyColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'İşletmenizin bugünkü durumu',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsGrid() {
    final products = Provider.of<ProductProvider>(context).products;
    return Row(
      children: [
        _statCard(
          icon: Icons.inventory_2,
          color: AppTheme.primaryColor,
          label: 'Toplam Ürün',
          value: NumberFormat.decimalPattern('tr').format(products.length),
        ),
        const SizedBox(width: 12),
        _statCard(
          icon: Icons.account_balance_wallet,
          color: AppTheme.navyColor,
          label: 'Veresiye',
          value: '₺${NumberFormat.decimalPattern('tr').format(_creditTotal)}',
        ),
        const SizedBox(width: 12),
        _statCard(
          icon: Icons.point_of_sale,
          color: AppTheme.successColor,
          label: 'Bugünkü Satış',
          value: '₺${NumberFormat.decimalPattern('tr').format(_todaySales)}',
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.navyColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        _quickAction(
          icon: Icons.add_box,
          label: 'Ürün',
          color: AppTheme.primaryColor,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddProductScreen()),
          ),
        ),
        const SizedBox(width: 12),
        _quickAction(
          icon: Icons.qr_code_scanner,
          label: 'Barkod Tara',
          color: AppTheme.navyColor,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ScannerScreen()),
          ),
        ),
        const SizedBox(width: 12),
        _quickAction(
          icon: Icons.payments,
          label: 'Veresiye',
          color: AppTheme.successColor,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddCreditScreen()),
          ),
        ),
        const SizedBox(width: 12),
        _quickAction(
          icon: Icons.person_add,
          label: 'Müşteri',
          color: const Color(0xFF8B5CF6),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddCreditScreen()),
          ),
        ),
      ],
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDailyChart() {
    final maxTotal = _dailySales.fold<double>(
      0,
      (m, r) => (r['total'] ?? 0).toDouble() > m
          ? (r['total'] ?? 0).toDouble()
          : m,
    );
    return _sectionCard(
      title: '📊 Son 7 Gün Satış',
      child: SizedBox(
        height: 160,
        child: _dailySales.isEmpty
            ? const Center(
                child: Text(
                  'Henüz satış kaydı yok',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: _dailySales.map((row) {
                  final total = (row['total'] ?? 0).toDouble();
                  final dayStr = row['day'].toString();
                  final date = DateTime.tryParse(dayStr);
                  final height = maxTotal == 0
                      ? 0.0
                      : (total / maxTotal) * 120;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            total > 0 ? '₺${_compact(total)}' : '',
                            style: const TextStyle(
                              fontSize: 9,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: height,
                            decoration: BoxDecoration(
                              color: date != null &&
                                      date.weekday == DateTime.now().weekday &&
                                      date.day == DateTime.now().day
                                  ? AppTheme.primaryColor
                                  : AppTheme.navyColor.withOpacity(0.25),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            date == null
                                ? '?'
                                : DateFormat.E('tr').format(date),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
      ),
    );
  }

  String _compact(double value) {
    if (value >= 1000) {
      final k = value / 1000;
      return '${k.toStringAsFixed(k >= 10 ? 0 : 1)}k';
    }
    return value.toStringAsFixed(0);
  }

  Widget _buildCriticalStock() {
    final critical = _criticalStock;
    if (critical.isEmpty) return const SizedBox.shrink();
    return _sectionCard(
      title: '⚠️ Kritik Stoklar',
      child: Column(
        children: critical.take(5).map((p) {
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.warning_amber,
                color: AppTheme.errorColor,
                size: 20,
              ),
            ),
            title: Text(
              p.name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Minimum: ${p.minStock.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 11),
            ),
            trailing: Text(
              '${p.stock.toStringAsFixed(0)} ${p.unit}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.errorColor,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFavoritesSection() {
    final favoritesProvider =
        Provider.of<FavoritesProvider>(context);
    final products = Provider.of<ProductProvider>(context).products;
    final favProducts = products
        .where((p) => favoritesProvider.isFavorite(p.id))
        .toList();
    if (favProducts.isEmpty) return const SizedBox.shrink();
    return _sectionCard(
      title: '⭐ Sık Kullandıklarım',
      child: Column(
        children: favProducts.take(5).map((p) {
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
              child: Text(
                p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
            title: Text(
              p.name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: Text(
              '₺${p.price.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTheme.navyColor,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.navyColor,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
