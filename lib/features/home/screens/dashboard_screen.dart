import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/app_provider.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../core/theme/app_theme.dart';
import '../services/dashboard_service.dart';
import '../../products/providers/product_provider.dart';
import '../../products/providers/sales_provider.dart';
import '../../products/providers/favorites_provider.dart';
import '../../credit/providers/credit_provider.dart';
import '../../products/screens/add_product_screen.dart';
import '../../products/screens/product_detail_screen.dart';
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

  double _num(Map? map, String key) {
    if (map == null) return 0;
    final v = map[key];
    return v is num ? v.toDouble() : 0;
  }

  // Sıralama/kritik stok satırlarından ürün detayına git
  void _openProduct(Map<String, dynamic> item) {
    final rawId = (item['product_id'] ?? item['id']).toString();
    if (rawId.isEmpty || rawId == 'null') return;
    final products = context.read<ProductProvider>().products;
    final match = products.where((p) => p.id == rawId).toList();
    if (match.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(product: match.first),
      ),
    );
  }

  double get _todayProfit => _num(_summary['today'], 'profit');
  int get _todayCount => (_summary['today']?['count'] as int?) ?? 0;
  double get _todayAmount => _num(_summary['today'], 'amount');
  double get _monthAmount => _num(_summary['month'], 'amount');
  double get _monthProfit => _num(_summary['month'], 'profit');
  double get _lastMonthAmount => _num(_summary['lastMonth'], 'amount');
  double get _stockValue => _num(_summary, 'stockValue');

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
    final isWide = AppTheme.isWide(context);
    return Scaffold(
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: _loadData,
        child: _isLoading
            ? _buildSkeleton()
            : Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: AppTheme.containerMaxWidth),
                  child: ListView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? AppTheme.md : AppTheme.gutter,
                      vertical: isWide ? AppTheme.md : AppTheme.sm,
                    ),
                    children: [
                      _buildHeader(),
                      const SizedBox(height: AppTheme.md),
                      _buildHeroCard(),
                      const SizedBox(height: AppTheme.sm),
                      _buildBentoGrid(),
                      const SizedBox(height: AppTheme.md),
                      _buildQuickActions(),
                      const SizedBox(height: AppTheme.md),
                      _buildTrendCard(),
                      const SizedBox(height: AppTheme.md),
                      _buildMonthComparison(),
                      const SizedBox(height: AppTheme.md),
                      _buildCriticalStock(),
                      if (_topProducts.isNotEmpty) ...[
                        const SizedBox(height: AppTheme.md),
                        _buildRankingList(
                          title: 'En Çok Satanlar',
                          icon: Icons.emoji_events,
                          items: _topProducts,
                          subtitleOf: (item) =>
                              '${_num(item, 'quantity').toStringAsFixed(0)} adet • ₺${_num(item, 'total').toStringAsFixed(2)}',
                          onItemTap: _openProduct,
                        ),
                      ],
                      if (_topProfitProducts.isNotEmpty) ...[
                        const SizedBox(height: AppTheme.md),
                        _buildRankingList(
                          title: 'En Kârlılar',
                          icon: Icons.trending_up,
                          items: _topProfitProducts,
                          subtitleOf: (item) =>
                              '₺${_num(item, 'profit').toStringAsFixed(2)} kâr • ${_num(item, 'quantity').toStringAsFixed(0)} adet',
                          accent: AppTheme.successColor,
                          onItemTap: _openProduct,
                        ),
                      ],
                      if (_slowProducts.isNotEmpty) ...[
                        const SizedBox(height: AppTheme.md),
                        _buildRankingList(
                          title: '30 Gündür Satılmayan',
                          icon: Icons.schedule,
                          items: _slowProducts,
                          subtitleOf: (item) =>
                              'Stok: ${_num(item, 'stock').toStringAsFixed(0)} ${item['unit']}',
                          accent: Colors.grey,
                          onItemTap: _openProduct,
                        ),
                      ],
                      if (_topCustomers.isNotEmpty) ...[
                        const SizedBox(height: AppTheme.md),
                        _buildRankingList(
                          title: 'En Çok Borçlu Müşteriler',
                          icon: Icons.person,
                          items: _topCustomers,
                          subtitleOf: (item) =>
                              '${item['customer_phone'] ?? ''}'.trim(),
                          trailingOf: (item) => Text(
                            '₺${_num(item, 'remaining_amount').toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.warningColor,
                            ),
                          ),
                          accent: AppTheme.warningColor,
                          onItemTap: (item) => _goTo(2),
                        ),
                      ],
                      const SizedBox(height: AppTheme.md),
                      _buildFavoritesSection(),
                      const SizedBox(height: AppTheme.lg),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  // MARK: - Yükleme iskeleti (skeleton)

  Widget _buildSkeleton() {
    final isWide = AppTheme.isWide(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppTheme.containerMaxWidth),
        child: SkeletonPulse(
          child: ListView(
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? AppTheme.md : AppTheme.gutter,
              vertical: isWide ? AppTheme.md : AppTheme.sm,
            ),
            children: [
              // Header
              const Row(
                children: [
                  SkeletonBox(width: 44, height: 44, radius: AppTheme.radiusFull),
                  SizedBox(width: AppTheme.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(
                          height: 12,
                          width: 90,
                          radius: AppTheme.radiusLg,
                        ),
                        SizedBox(height: 6),
                        SkeletonBox(
                          height: 16,
                          width: 160,
                          radius: AppTheme.radiusLg,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.md),
              // Hero kart
              const SkeletonBox(height: 170),
              const SizedBox(height: AppTheme.sm),
              // Bento grid (2x2)
              const Row(
                children: [
                  Expanded(child: SkeletonBox(height: 92)),
                  SizedBox(width: AppTheme.sm),
                  Expanded(child: SkeletonBox(height: 92)),
                ],
              ),
              const SizedBox(height: AppTheme.sm),
              const Row(
                children: [
                  Expanded(child: SkeletonBox(height: 92)),
                  SizedBox(width: AppTheme.sm),
                  Expanded(child: SkeletonBox(height: 92)),
                ],
              ),
              const SizedBox(height: AppTheme.md),
              // Hızlı işlemler
              const Row(
                children: [
                  Expanded(child: SkeletonBox(height: 88)),
                  SizedBox(width: AppTheme.sm),
                  Expanded(child: SkeletonBox(height: 88)),
                  SizedBox(width: AppTheme.sm),
                  Expanded(child: SkeletonBox(height: 88)),
                ],
              ),
              const SizedBox(height: AppTheme.md),
              // Trend kartı
              const SkeletonBox(height: 240),
              const SizedBox(height: AppTheme.md),
              // Ay karşılaştırma kartı
              const SkeletonBox(height: 150),
            ],
          ),
        ),
      ),
    );
  }

  // MARK: - Header (avatar + karşılama + tarih + bildirim)

  Widget _buildHeader() {
    final user = Provider.of<AuthProvider>(context).currentUser;
    final businessName = (user?.businessName ?? user?.name ?? '').isNotEmpty
        ? (user?.businessName ?? user?.name)!
        : 'İşletmem';
    final hasAlerts = _lowStock.isNotEmpty;
    final today = DateFormat("d MMMM yyyy", 'tr').format(DateTime.now());

    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: AppTheme.shadowOrange,
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Text(
              businessName.isNotEmpty ? businessName[0].toUpperCase() : 'S',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppTheme.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hoş geldiniz',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
              ),
              Text(
                businessName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
              ),
              Text(
                today,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.outline,
                      fontSize: 12,
                    ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {},
          tooltip: 'Bildirimler',
          style: IconButton.styleFrom(
            backgroundColor: AppTheme.surfaceContainerLow,
            foregroundColor: AppTheme.onSurfaceVariant,
          ),
          icon: Stack(
            children: [
              const Icon(Icons.notifications_outlined),
              if (hasAlerts)
                Positioned(
                  right: 1,
                  top: 1,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppTheme.errorColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // MARK: - Hero (aylık kâr)

  Widget _buildHeroCard() {
    final change = _lastMonthAmount > 0
        ? ((_monthAmount - _lastMonthAmount) / _lastMonthAmount) * 100
        : (_monthAmount > 0 ? 100.0 : 0.0);
    final isUp = change >= 0;

    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.gradientOrange,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: const [
          BoxShadow(
            color: AppTheme.shadowOrange,
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // dekoratif çizgi grafiği
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 96,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _HeroWavePainter(
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppTheme.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aylık Kâr',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: AppTheme.base),
                Text(
                  '₺${NumberFormat.decimalPattern('tr').format(_monthProfit)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: AppTheme.md),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppTheme.sm, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isUp ? Icons.arrow_upward : Icons.arrow_downward,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '%${change.toStringAsFixed(1)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'geçen aya göre',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // MARK: - Bento grid (2x2 / 4'lü, tıklanabilir KPI kartları)

  void _goTo(int index) {
    // Employee rolü yalnızca kendi sekmesine yönlendirilir (Raporlar gizli).
    final isEmployee = Provider.of<AuthProvider>(context, listen: false).isEmployee;
    if (isEmployee && index != 0 && index != 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bu bölüm yalnızca yönetici içindir.')),
      );
      return;
    }
    context.read<AppProvider>().setCurrentIndex(index);
  }

  Widget _buildBentoGrid() {
    final isWide = AppTheme.isWide(context);

    final monthChange = _lastMonthAmount > 0
        ? ((_monthAmount - _lastMonthAmount) / _lastMonthAmount) * 100
        : (_monthAmount > 0 ? 100.0 : 0.0);

    final overdue = Provider.of<CreditProvider>(context).overdueCredits.length;
    final totalDebt = Provider.of<CreditProvider>(context).totalCreditAmount;

    final cards = [
      _BentoCard(
        icon: Icons.show_chart,
        accent: AppTheme.primaryColor,
        label: 'Bugünkü Ciro ($_todayCount satış)',
        value: '₺${_compact(_todayAmount)}',
        onTap: () => _goTo(3),
      ),
      _BentoCard(
        icon: Icons.account_balance_wallet,
        accent: AppTheme.tertiary,
        label: 'Aylık Kâr (${monthChange >= 0 ? '+' : ''}${monthChange.toStringAsFixed(1)}%)',
        value: '₺${_compact(_monthProfit)}',
        onTap: () => _goTo(3),
      ),
      _BentoCard(
        icon: Icons.inventory_2,
        accent: AppTheme.onTertiaryContainer,
        label: 'Stok Değeri',
        value: '₺${_compact(_stockValue)}',
        onTap: () => _goTo(1),
      ),
      _BentoCard(
        icon: Icons.payments_outlined,
        accent: AppTheme.errorColor,
        label: overdue > 0 ? 'Açık Veresiye ($overdue geciken)' : 'Açık Veresiye',
        value: '₺${_compact(totalDebt)}',
        onTap: () => _goTo(4),
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: AppTheme.gutter),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: AppTheme.sm),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: AppTheme.sm),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: AppTheme.sm),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }

  // MARK: - Hızlı işlemler

  Widget _buildQuickActions() {
    return Row(
      children: [
        _quickAction(
          icon: Icons.add_box,
          label: 'Ürün Ekle',
          color: AppTheme.secondaryContainer,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddProductScreen()),
          ),
        ),
        const SizedBox(width: AppTheme.sm),
        _quickAction(
          icon: Icons.qr_code_scanner,
          label: 'Barkod Tara',
          color: AppTheme.primaryContainer,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ScannerScreen()),
          ),
        ),
        const SizedBox(width: AppTheme.sm),
        _quickAction(
          icon: Icons.payments,
          label: 'Veresiye',
          color: AppTheme.successColor,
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
      child: Material(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              border: Border.all(color: const Color(0x1AC4C6CF)),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 26),
                const SizedBox(height: AppTheme.base),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // MARK: - Satış trendi

  Widget _buildTrendCard() {
    final maxTotal = _dailySales.fold<double>(
      0,
      (m, r) => (r['total'] ?? 0).toDouble() > m
          ? (r['total'] ?? 0).toDouble()
          : m,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            icon: Icons.bar_chart,
            title: 'Satış Trendi',
            color: AppTheme.secondaryContainer,
          ),
          const SizedBox(height: AppTheme.sm),
          // Segmentli kontrol (mockup segmented control)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            ),
            child: Row(
              children: [
                _trendSegment('Bugün', 1),
                _trendSegment('Hafta', 7),
                _trendSegment('Ay', 30),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.md),
          SizedBox(
            height: 160,
            child: _dailySales.isEmpty
                ? Center(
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
                      final isToday =
                          date != null && date.day == DateTime.now().day;
                      return Expanded(
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 4),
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
                                  color: isToday
                                      ? AppTheme.secondaryContainer
                                      : AppTheme.primaryContainer
                                          .withValues(alpha: 0.25),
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
              padding: const EdgeInsets.only(top: AppTheme.base),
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

  Widget _trendSegment(String label, int days) {
    final selected = _trendDays == days;
    return Expanded(
      child: GestureDetector(
        onTap: () => _changeTrend(days),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppTheme.surfaceContainerLowest : Colors.transparent,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x0A000613),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected
                    ? AppTheme.secondary
                    : AppTheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // MARK: - Bu ay vs geçen ay

  Widget _buildMonthComparison() {
    final change = _lastMonthAmount > 0
        ? ((_monthAmount - _lastMonthAmount) / _lastMonthAmount) * 100
        : (_monthAmount > 0 ? 100.0 : 0.0);
    final isUp = change >= 0;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            icon: Icons.calendar_month,
            title: 'Bu Ay vs Geçen Ay',
            color: AppTheme.primaryContainer,
          ),
          const SizedBox(height: AppTheme.md),
          Row(
            children: [
              Expanded(
                child: _compareColumn(
                  label: 'Bu Ay',
                  amount: _monthAmount,
                  profit: _monthProfit,
                  color: AppTheme.secondaryContainer,
                ),
              ),
              Container(
                width: 1,
                height: 60,
                color: const Color(0x1AC4C6CF),
              ),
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
          const SizedBox(height: AppTheme.sm),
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
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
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
            color: AppTheme.navyDarkColor,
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

  // MARK: - Kritik stok

  Widget _buildCriticalStock() {
    if (_lowStock.isEmpty) return const SizedBox.shrink();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            icon: Icons.warning_amber,
            title: 'Kritik Stoklar',
            color: AppTheme.errorColor,
          ),
          const SizedBox(height: AppTheme.base),
          ..._lowStock.take(5).map((low) {
            final name = (low['name'] ?? '').toString();
            final stock = _num(low, 'stock');
            final minStock = _num(low, 'min_stock');
            final sold30 = _num(low, 'sold_30');
            final unit = (low['unit'] ?? 'adet').toString();
            final daysText = _daysLeftEstimate(stock, sold30);
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              onTap: () => _openProduct(low),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.errorContainer,
                  borderRadius: BorderRadius.circular(AppTheme.base),
                ),
                child: const Icon(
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
          }),
        ],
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

  // MARK: - Sıralama listeleri

  Widget _buildRankingList({
    required String title,
    required List<Map<String, dynamic>> items,
    required String Function(Map<String, dynamic>) subtitleOf,
    Widget Function(Map<String, dynamic>)? trailingOf,
    void Function(Map<String, dynamic>)? onItemTap,
    Color accent = AppTheme.primaryColor,
    IconData icon = Icons.emoji_events,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: icon,
            title: title,
            color: accent,
          ),
          const SizedBox(height: AppTheme.base),
          ...List.generate(items.length, (index) {
            final item = items[index];
            final name = (item['product_name'] ?? item['name'] ?? '').toString();
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              onTap: onItemTap == null ? null : () => onItemTap(item),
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
        ],
      ),
    );
  }

  // MARK: - Sık kullanılanlar

  Widget _buildFavoritesSection() {
    final favoritesProvider = Provider.of<FavoritesProvider>(context);
    final products = Provider.of<ProductProvider>(context).products;
    final favProducts =
        products.where((p) => favoritesProvider.isFavorite(p.id)).toList();
    if (favProducts.isEmpty) return const SizedBox.shrink();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            icon: Icons.star,
            title: 'Sık Kullandıklarım',
            color: AppTheme.warningColor,
          ),
          const SizedBox(height: AppTheme.base),
          ...favProducts.take(5).map((p) {
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProductDetailScreen(product: p),
                ),
              ),
              leading: CircleAvatar(
                radius: 18,
                backgroundColor:
                    AppTheme.secondaryContainer.withValues(alpha: 0.15),
                child: Text(
                  p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.secondary,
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
                  color: AppTheme.navyDarkColor,
                ),
              ),
            );
          }),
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

class _BentoCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _BentoCard({
    required this.icon,
    required this.accent,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tappable = onTap != null;
    return Material(
      color: AppTheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        child: Container(
          padding: const EdgeInsets.all(AppTheme.sm),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            border: Border.all(color: const Color(0x1AC4C6CF)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000613),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    ),
                    child: Icon(icon, size: 18, color: accent),
                  ),
                  const SizedBox(width: AppTheme.base),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                    ),
                  ),
                  if (tappable)
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppTheme.onSurfaceVariant
                          .withValues(alpha: 0.6),
                    ),
                ],
              ),
              const SizedBox(height: AppTheme.base),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hero kartın altındaki dekoratif dalga çizgisi
class _HeroWavePainter extends CustomPainter {
  final Color color;

  _HeroWavePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.5)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.1,
        size.width * 0.5,
        size.height * 0.5,
      )
      ..quadraticBezierTo(
        size.width * 0.75,
        size.height * 0.9,
        size.width,
        size.height * 0.4,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HeroWavePainter oldDelegate) => oldDelegate.color != color;
}
