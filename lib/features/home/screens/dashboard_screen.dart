import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../services/dashboard_service.dart';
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
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _dailySales = [];
  int _trendDays = 7;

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

      final summary = await DashboardService.fetchSummary();
      final dailySales = await salesProvider.getDailySales(days: _trendDays);

      if (mounted) {
        setState(() {
          _summary = summary;
          _dailySales = dailySales;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changeTrend(int days) async {
    setState(() => _trendDays = days);
    final salesProvider = Provider.of<SalesProvider>(context, listen: false);
    final dailySales = await salesProvider.getDailySales(days: days);
    if (mounted) setState(() => _dailySales = dailySales);
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 6) return 'İyi geceler';
    if (hour < 12) return 'Günaydın';
    if (hour < 18) return 'İyi günler';
    return 'İyi akşamlar';
  }

  double _num(Map? map, String key) {
    if (map == null) return 0;
    final v = map[key];
    return v is num ? v.toDouble() : 0;
  }

  double get _todayAmount => _num(_summary['today'], 'amount');
  double get _todayProfit => _num(_summary['today'], 'profit');
  int get _todayCount => (_summary['today']?['count'] as int?) ?? 0;
  double get _stockValue => (_summary['stockValue'] as num?)?.toDouble() ?? 0;
  double get _monthAmount => _num(_summary['month'], 'amount');
  double get _monthProfit => _num(_summary['month'], 'profit');
  double get _lastMonthAmount => _num(_summary['lastMonth'], 'amount');

  List<Map<String, dynamic>> get _lowStock =>
      (_summary['lowStock'] as List? ?? []).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get _topProducts =>
      (_summary['topProducts'] as List? ?? []).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get _topProfitProducts =>
      (_summary['topProfitProducts'] as List? ?? [])
          .cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get _slowProducts =>
      (_summary['slowProducts'] as List? ?? []).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get _topCustomers =>
      (_summary['topCustomers'] as List? ?? []).cast<Map<String, dynamic>>();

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
        _buildKpiRow(),
        const SizedBox(height: 20),
        _buildMonthComparison(),
        const SizedBox(height: 20),
        _buildQuickActions(),
        const SizedBox(height: 20),
        _buildTrendCard(),
        const SizedBox(height: 20),
        _buildCriticalStock(),
        if (_topProducts.isNotEmpty) ...[
          const SizedBox(height: 20),
          _buildRankingList(
            title: '🏆 En Çok Satan 5',
            items: _topProducts,
            subtitleOf: (item) =>
                '${_num(item, 'quantity').toStringAsFixed(0)} adet • ₺${_num(item, 'total').toStringAsFixed(2)}',
          ),
        ],
        if (_topProfitProducts.isNotEmpty) ...[
          const SizedBox(height: 20),
          _buildRankingList(
            title: '💰 En Kârlı 5',
            items: _topProfitProducts,
            subtitleOf: (item) =>
                '₺${_num(item, 'profit').toStringAsFixed(2)} kâr • ${_num(item, 'quantity').toStringAsFixed(0)} adet',
            accent: AppTheme.successColor,
          ),
        ],
        if (_slowProducts.isNotEmpty) ...[
          const SizedBox(height: 20),
          _buildRankingList(
            title: '💤 30 Gündür Satılmayan',
            items: _slowProducts,
            subtitleOf: (item) =>
                'Stok: ${_num(item, 'stock').toStringAsFixed(0)} ${item['unit']}',
            accent: Colors.grey,
            icon: Icons.schedule,
          ),
        ],
        if (_topCustomers.isNotEmpty) ...[
          const SizedBox(height: 20),
          _buildRankingList(
            title: '👥 En Çok Borçlu Müşteriler',
            items: _topCustomers,
            subtitleOf: (item) => '${item['customer_phone'] ?? ''}'.trim(),
            trailingOf: (item) => Text(
              '₺${_num(item, 'remaining_amount').toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.warningColor,
              ),
            ),
            accent: AppTheme.warningColor,
            icon: Icons.person,
          ),
        ],
        const SizedBox(height: 20),
        _buildFavoritesSection(),
      ],
    );
  }

  // MARK: - Greeting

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

  // MARK: - KPI (Ciro / Kâr / Stok Değeri)

  Widget _buildKpiRow() {
    return Row(
      children: [
        _statCard(
          icon: Icons.point_of_sale,
          color: AppTheme.primaryColor,
          label: 'Bugünkü Ciro',
          value: '₺${_compact(_todayAmount)}',
        ),
        const SizedBox(width: 12),
        _statCard(
          icon: Icons.trending_up,
          color: AppTheme.successColor,
          label: 'Bugünkü Kâr',
          value: '₺${_compact(_todayProfit)}',
        ),
        const SizedBox(width: 12),
        _statCard(
          icon: Icons.inventory_2,
          color: AppTheme.navyColor,
          label: 'Stok Değeri',
          value: '₺${_compact(_stockValue)}',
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
              color: Colors.black.withValues(alpha: 0.05),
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
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 15,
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

  // MARK: - Bu Ay vs Geçen Ay

  Widget _buildMonthComparison() {
    final change = _lastMonthAmount > 0
        ? ((_monthAmount - _lastMonthAmount) / _lastMonthAmount) * 100
        : (_monthAmount > 0 ? 100.0 : 0.0);
    final isUp = change >= 0;
    return _sectionCard(
      title: '📅 Bu Ay vs Geçen Ay',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _compareColumn(
                  label: 'Bu Ay',
                  amount: _monthAmount,
                  profit: _monthProfit,
                  color: AppTheme.primaryColor,
                ),
              ),
              Container(width: 1, height: 60, color: Colors.grey[200]),
              Expanded(
                child: _compareColumn(
                  label: 'Geçen Ay',
                  amount: _lastMonthAmount,
                  profit: null,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isUp ? Icons.arrow_upward : Icons.arrow_downward,
                size: 16,
                color: isUp ? AppTheme.successColor : AppTheme.errorColor,
              ),
              const SizedBox(width: 4),
              Text(
                '${isUp ? '+' : ''}${change.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isUp ? AppTheme.successColor : AppTheme.errorColor,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'ciroya göre',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _compareColumn({
    required String label,
    required double amount,
    required double? profit,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '₺${NumberFormat.decimalPattern('tr').format(amount)}',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.navyColor,
          ),
        ),
        if (profit != null) ...[
          const SizedBox(height: 2),
          Text(
            'Kâr: ₺${NumberFormat.decimalPattern('tr').format(profit)}',
            style: const TextStyle(fontSize: 12, color: AppTheme.successColor),
          ),
        ],
      ],
    );
  }

  // MARK: - Hızlı İşlemler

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
                color: Colors.black.withValues(alpha: 0.05),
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

  // MARK: - Satış Trendi

  Widget _buildTrendCard() {
    final maxTotal = _dailySales.fold<double>(
      0,
      (m, r) => (r['total'] ?? 0).toDouble() > m
          ? (r['total'] ?? 0).toDouble()
          : m,
    );
    final title = _trendDays == 1
        ? 'Bugünkü Satış'
        : _trendDays == 7
            ? 'Son 7 Gün Satış'
            : 'Son 30 Gün Satış';

    return _sectionCard(
      title: '📊 $title',
      child: Column(
        children: [
          SizedBox(
            height: 32,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _trendChip('Bugün', 1),
                const SizedBox(width: 8),
                _trendChip('Hafta', 7),
                const SizedBox(width: 8),
                _trendChip('Ay', 30),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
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
                                          date.day == DateTime.now().day
                                      ? AppTheme.primaryColor
                                      : AppTheme.navyColor.withValues(alpha: 0.25),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                date == null
                                    ? '?'
                                    : _trendDays == 1
                                        ? 'Bugün'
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
          if (_todayCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Bugün $_todayCount satış • kâr ₺${_todayProfit.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _trendChip(String label, int days) {
    final selected = _trendDays == days;
    return InkWell(
      onTap: () => _changeTrend(days),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  // MARK: - Kritik Stok

  Widget _buildCriticalStock() {
    if (_lowStock.isEmpty) return const SizedBox.shrink();
    return _sectionCard(
      title: '⚠️ Kritik Stoklar',
      child: Column(
        children: _lowStock.take(5).map((low) {
          final name = (low['name'] ?? '').toString();
          final stock = _num(low, 'stock');
          final minStock = _num(low, 'min_stock');
          final sold30 = _num(low, 'sold_30');
          final unit = (low['unit'] ?? 'adet').toString();
          final daysText = _daysLeftEstimate(stock, sold30);
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.warning_amber,
                color: AppTheme.errorColor,
                size: 20,
              ),
            ),
            title: Text(
              name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Minimum: ${minStock.toStringAsFixed(0)} • $daysText',
              style: const TextStyle(fontSize: 11),
            ),
            trailing: Text(
              '${stock.toStringAsFixed(0)} $unit',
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

  String _daysLeftEstimate(double stock, double sold30) {
    if (sold30 <= 0) return 'satış verisi yok';
    final dailyAvg = sold30 / 30;
    final days = (stock / dailyAvg).round();
    if (days <= 0) return 'stok bitti!';
    return '~$days gün yeter';
  }

  // MARK: - Sıralama Listeleri

  Widget _buildRankingList({
    required String title,
    required List<Map<String, dynamic>> items,
    required String Function(Map<String, dynamic>) subtitleOf,
    Widget Function(Map<String, dynamic>)? trailingOf,
    Color accent = AppTheme.primaryColor,
    IconData icon = Icons.emoji_events,
  }) {
    return _sectionCard(
      title: title,
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final name = (item['product_name'] ?? item['name'] ?? '').toString();
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 18,
              backgroundColor: index < 3
                  ? accent.withValues(alpha: 0.15)
                  : Colors.grey.withValues(alpha: 0.1),
              child: index < 3
                  ? Icon(icon, size: 18, color: accent)
                  : Text(
                      '${index + 1}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
            ),
            title: Text(
              name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              subtitleOf(item),
              style: const TextStyle(fontSize: 11),
            ),
            trailing: trailingOf?.call(item),
          );
        }),
      ),
    );
  }

  // MARK: - Sık Kullandıklarım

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
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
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

  // MARK: - Yardımcılar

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
            color: Colors.black.withValues(alpha: 0.05),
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

  String _compact(double value) {
    if (value >= 1000) {
      final k = value / 1000;
      return '${k.toStringAsFixed(k >= 10 ? 0 : 1)}k';
    }
    return value.toStringAsFixed(0);
  }
}
