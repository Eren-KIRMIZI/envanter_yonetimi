import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/services/offline_queue_service.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/models/credit_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/errors/app_exception.dart';
import '../providers/credit_provider.dart';
import '../widgets/add_payment_dialog.dart';
import 'add_credit_screen.dart';
import '../../../shared/utils/export_helper.dart';

class CreditScreen extends StatefulWidget {
  const CreditScreen({super.key});

  @override
  State<CreditScreen> createState() => _CreditScreenState();
}

class _CreditScreenState extends State<CreditScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  int _currentIndex = 0;

  // Tab renkleri ve ikonları
  final List<_TabInfo> _tabs = [
    _TabInfo(
      label: 'Aktif',
      icon: Icons.hourglass_top,
      color: const Color(0xFF3B82F6), // Mavi
    ),
    _TabInfo(
      label: 'Ödenen',
      icon: Icons.check_circle,
      color: const Color(0xFF10B981), // Yeşil
    ),
    _TabInfo(
      label: 'Vadesi Geçen',
      icon: Icons.error,
      color: const Color(0xFFEF4444), // Kırmızı
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() => _currentIndex = _tabController.index);
    });
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CreditProvider>().loadCredits();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
              'Veresiye',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            Text(
              'Müşteri borçlarını takip edin',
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
              final creditProvider = context.read<CreditProvider>();
              final credits = creditProvider.activeCredits; // Aktif veresiyeler
              
              final headers = ['Müşteri', 'Telefon', 'Toplam', 'Ödenen', 'Kalan'];
              final data = credits.map((c) => [
                c.customerFullName,
                c.customerPhone,
                '${c.totalAmount.toStringAsFixed(2)} TL',
                '${c.paidAmount.toStringAsFixed(2)} TL',
                '${c.remainingAmount.toStringAsFixed(2)} TL',
              ]).toList();
              
              if (value == 'pdf') {
                final path = await ExportHelper.exportToPdf(
                  title: 'Aktif Veresiye Raporu', 
                  headers: [headers], 
                  data: data,
                );
                if (context.mounted && path != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF Kaydedildi: $path')));
                }
              } else if (value == 'excel') {
                final path = await ExportHelper.exportToExcel(
                  title: 'Aktif Veresiye Raporu', 
                  headers: headers, 
                  data: data,
                );
                if (context.mounted && path != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Excel Kaydedildi: $path')));
                }
              }
            },
            itemBuilder: (popupContext) => [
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
          Consumer<AuthProvider>(
            builder: (context, authProvider, child) {
              if (!authProvider.isAdmin) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(right: AppTheme.base),
                child: IconButton.filled(
                  tooltip: 'Yeni Veresiye',
                  icon: const Icon(Icons.add),
                  onPressed: _navigateToAddCredit,
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<CreditProvider>(
        builder: (context, creditProvider, child) {
          return Column(
            children: [
              // Özet istatistikler (Bento Grid)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.gutter,
                  AppTheme.base,
                  AppTheme.gutter,
                  0,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 700;
                    return Wrap(
                      spacing: AppTheme.gutter,
                      runSpacing: AppTheme.gutter,
                      children: [
                        SizedBox(
                          width: isWide ? (constraints.maxWidth - AppTheme.gutter * 2) / 3 : constraints.maxWidth,
                          child: _buildTotalDebtCard(creditProvider),
                        ),
                        SizedBox(
                          width: isWide ? (constraints.maxWidth - AppTheme.gutter * 2) / 3 : constraints.maxWidth,
                          child: _buildCollectedCard(creditProvider),
                        ),
                        SizedBox(
                          width: isWide ? (constraints.maxWidth - AppTheme.gutter * 2) / 3 : constraints.maxWidth,
                          child: _buildQuickActionsCard(),
                        ),
                      ],
                    );
                  }
                ),
              ),

              // Segmentli filtre çipleri
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.gutter,
                  AppTheme.gutter,
                  AppTheme.gutter,
                  AppTheme.base,
                ),
                child: Row(
                  children: List.generate(_tabs.length, (index) {
                    final tab = _tabs[index];
                    final isSelected = _currentIndex == index;
                    final count = _getTabCount(creditProvider, index);
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => _tabController.animateTo(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.secondaryContainer
                                : AppTheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.secondaryContainer
                                  : const Color(0xFFC4C6CF),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                tab.icon,
                                color: isSelected
                                    ? AppTheme.onSecondaryContainer
                                    : AppTheme.onSurfaceVariant,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                tab.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isSelected
                                      ? AppTheme.onSecondaryContainer
                                      : AppTheme.textPrimary,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                              if (count > 0) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.35)
                                        : AppTheme.surfaceVariant,
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusFull,
                                    ),
                                  ),
                                  child: Text(
                                    count.toString(),
                                    style: TextStyle(
                                      color: isSelected
                                          ? AppTheme.onSecondaryContainer
                                          : AppTheme.textSecondary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              // İçerik
              Expanded(
                child: creditProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : creditProvider.errorMessage != null
                        ? _buildErrorState(creditProvider)
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              _buildCreditList(creditProvider.activeCredits, 0),
                              _buildCreditList(creditProvider.paidCredits, 1),
                              _buildCreditList(creditProvider.overdueCredits, 2),
                            ],
                          ),
              ),
            ],
          );
        },
      ),
    );
  }

  int _getTabCount(CreditProvider provider, int index) {
    switch (index) {
      case 0:
        return provider.activeCredits.length;
      case 1:
        return provider.paidCredits.length;
      case 2:
        return provider.overdueCredits.length;
      default:
        return 0;
    }
  }

  Widget _buildTotalDebtCard(CreditProvider provider) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: AppTheme.glassDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.receipt_long, color: AppTheme.onSurfaceVariant, size: 20),
              const SizedBox(width: 8),
              Text('TOPLAM ALACAK', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppTheme.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: AppTheme.md),
          Text('₺${provider.totalCreditAmount.toStringAsFixed(0)}', style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('${provider.activeCreditCount} aktif hesap', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.onSurfaceVariant)),
        ],
      ),
    );
  }

  Widget _buildCollectedCard(CreditProvider provider) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: AppTheme.glassDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.price_check, color: AppTheme.onSurfaceVariant, size: 20),
              const SizedBox(width: 8),
              Text('GECİKEN', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppTheme.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: AppTheme.md),
          Text('${provider.overdueCredits.length} Kayıt', style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold, color: AppTheme.errorColor)),
          const SizedBox(height: 8),
          Text('Ödeme bekliyor', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.onSurfaceVariant)),
        ],
      ),
    );
  }

  Widget _buildQuickActionsCard() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        gradient: AppTheme.gradientCta,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: const [BoxShadow(color: AppTheme.shadowOrange, blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hızlı İşlemler', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('Yeni veresiye veya rapor', style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _navigateToAddCredit,
            icon: const Icon(Icons.add_circle, color: AppTheme.primaryColor),
            label: const Text('Yeni Veresiye', style: TextStyle(color: AppTheme.primaryColor)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.surfaceContainerLowest,
              minimumSize: const Size(double.infinity, 40),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(CreditProvider provider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.errorColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.error_outline, size: 48, color: AppTheme.errorColor),
          ),
          const SizedBox(height: 16),
          Text(provider.errorMessage!),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => provider.loadCredits(),
            child: const Text('Tekrar Dene'),
          ),
        ],
      ),
    );
  }

  void _navigateToAddCredit() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddCreditScreen()),
    );
  }

  Widget _buildCreditList(List<CreditModel> credits, int tabIndex) {
    if (credits.isEmpty) {
      return _buildEmptyState(tabIndex);
    }

    return RefreshIndicator(
      onRefresh: () => context.read<CreditProvider>().loadCredits(),
      color: _tabs[tabIndex].color,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: credits.length,
        itemBuilder: (context, index) {
          return _buildCreditCard(credits[index], tabIndex);
        },
      ),
    );
  }

  Widget _buildEmptyState(int tabIndex) {
    final tab = _tabs[tabIndex];
    final messages = [
      'Aktif veresiye kaydı yok',
      'Ödenmiş veresiye kaydı yok',
      'Vadesi geçen kayıt yok 🎉',
    ];

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: tab.color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(tab.icon, size: 48, color: tab.color),
          ),
          const SizedBox(height: 16),
          Text(
            messages[tabIndex],
            style: TextStyle(
              fontSize: 16,
              color: tab.color,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          if (tabIndex == 0)
            Consumer<AuthProvider>(
              builder: (context, authProvider, child) {
                if (authProvider.isAdmin) {
                  return ElevatedButton.icon(
                    onPressed: _navigateToAddCredit,
                    icon: const Icon(Icons.add),
                    label: const Text('İlk Veresiyeyi Ekle'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tab.color,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
        ],
      ),
    );
  }

    Widget _buildCreditCard(CreditModel credit, int tabIndex) {
    final tab = _tabs[tabIndex];
    final progress = credit.totalAmount > 0
        ? credit.paidAmount / credit.totalAmount
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.glassDecoration(radius: AppTheme.radiusXl),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.navyColor, Color(0xFF00335C)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                credit.customerName[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          // Başlıktaki uzun isimler için tek satır ve ellipsis eklendi
          title: Text(
            credit.customerFullName,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.phone, size: 14, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  // Telefon numarası tek satır yapıldı
                  Expanded(
                    child: Text(
                      credit.customerPhone,
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: tab.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '₺${credit.remainingAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: tab.color,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '/ ₺${credit.totalAmount.toStringAsFixed(2)}',
                      style: TextStyle(color: Colors.grey[500], fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (tabIndex != 1) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(tab.color),
                    minHeight: 6,
                  ),
                ),
              ],
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Tarih tek satır olarak sınırlandı
              Text(
                _formatDate(credit.createdAt),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (credit.dueDate != null) ...[
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: tabIndex == 2 ? AppTheme.errorColor.withValues(alpha: 0.1) : Colors.grey[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Vade: ${_formatDate(credit.dueDate!)}',
                    style: TextStyle(
                      fontSize: 10,
                      color: tabIndex == 2 ? AppTheme.errorColor : Colors.grey[600],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerLow,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(AppTheme.radiusXl),
                  bottomRight: Radius.circular(AppTheme.radiusXl),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Borç Özeti
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryBox(
                          'Toplam',
                          credit.totalAmount,
                          tab.color,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSummaryBox(
                          'Ödenen',
                          credit.paidAmount,
                          AppTheme.successColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildSummaryBox(
                          'Kalan',
                          credit.remainingAmount,
                          AppTheme.errorColor,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  // Ürünler
                  if (credit.items.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(Icons.shopping_basket, size: 16, color: tab.color),
                        const SizedBox(width: 8),
                        Text(
                          'Ürünler',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: tab.color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...credit.items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: tab.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(item.productName)),
                          Text(
                            '${item.quantity.toStringAsFixed(0)} ${item.unit} x ₺${item.unitPrice.toStringAsFixed(2)}',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    )),
                    const Divider(height: 24),
                  ],

                  // Ödeme Geçmişi
                  if (credit.payments.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(Icons.history, size: 16, color: AppTheme.successColor),
                        const SizedBox(width: 8),
                        const Text(
                          'Ödeme Geçmişi',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.successColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...credit.payments.map((payment) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Icon(
                            _getPaymentMethodIcon(payment.method),
                            size: 14,
                            color: AppTheme.successColor,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '₺${payment.amount.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          Text(
                            _formatDate(payment.date),
                            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    )),
                    const Divider(height: 24),
                  ],

                  // Notlar
                  if (credit.notes.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(Icons.note, size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 8),
                        Text(
                          'Not: ${credit.notes}',
                          style: TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Action Buttons
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, child) {
                      if (!authProvider.isAdmin) return const SizedBox.shrink();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              if (tabIndex != 1) ...[
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _showPaymentDialog(credit),
                                    icon: const Icon(Icons.payment, size: 18),
                                    label: const Text('Ödeme Al'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.successColor,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _confirmDelete(credit),
                                  icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                                  label: const Text('Sil', style: TextStyle(color: Colors.red)),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: Colors.red),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (credit.customerPhone.isNotEmpty &&
                              credit.remainingAmount > 0) ...[
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () => _shareViaWhatsApp(credit),
                              icon: const Icon(Icons.chat, size: 18, color: Color(0xFF25D366)),
                              label: const Text(
                                'WhatsApp ile Hatırlat',
                                style: TextStyle(color: Color(0xFF25D366)),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF25D366)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryBox(String label, double amount, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: color.withValues(alpha: 0.8),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '₺${amount.toStringAsFixed(2)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareViaWhatsApp(CreditModel credit) async {
    final phone = credit.customerPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (phone.isEmpty) return;

    final lastPayment = credit.payments.isNotEmpty
        ? credit.payments.reduce(
            (a, b) => a.date.isAfter(b.date) ? a : b,
          )
        : null;

    final itemLines = credit.items
        .map((item) => '• ${item.productName}: '
            '${item.quantity.toStringAsFixed(0)} ${item.unit} '
            'x ₺${item.unitPrice.toStringAsFixed(2)}')
        .join('\n');

    final dueLine = credit.dueDate != null
        ? '\nVade Tarihi: ${_formatDate(credit.dueDate!)}'
        : '';

    final lastPaymentLine = lastPayment != null
        ? '\nSon Ödeme: ₺${lastPayment.amount.toStringAsFixed(2)} '
            '(${_formatDate(lastPayment.date)})'
        : '';

    final message = [
      'Merhaba ${credit.customerFullName},',
      '',
      'Veresiye borç durumunuzu hatırlatmak isteriz:',
      '',
      'Toplam Borç: ₺${credit.totalAmount.toStringAsFixed(2)}',
      'Ödenen: ₺${credit.paidAmount.toStringAsFixed(2)}',
      'Kalan Borç: ₺${credit.remainingAmount.toStringAsFixed(2)}',
      dueLine,
      lastPaymentLine,
      '',
      if (itemLines.isNotEmpty) itemLines,
      '',
      'Bilgi için bizimle iletişime geçebilirsiniz.',
      'Stokya',
    ].where((line) => line.isNotEmpty).join('\n');

    final uri = Uri.parse(
      'https://wa.me/$phone?text=${Uri.encodeComponent(message)}',
    );

    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('WhatsApp açılamadı'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppErrors.message(e)),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  IconData _getPaymentMethodIcon(String method) {
    switch (method) {
      case 'card':
        return Icons.credit_card;
      case 'transfer':
        return Icons.account_balance;
      default:
        return Icons.payments;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  Future<void> _showPaymentDialog(CreditModel credit) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AddPaymentDialog(
        maxAmount: credit.remainingAmount,
        customerName: credit.customerFullName,
      ),
    );

    if (result != null && mounted) {
      try {
        final authProvider = context.read<AuthProvider>();
        await context.read<CreditProvider>().addPayment(
          creditId: credit.id,
          amount: result['amount'] as double,
          method: result['method'] as String,
          notes: result['notes'] as String,
          receivedBy: authProvider.currentUser?.id ?? '',
          clientOpId: OfflineQueueService.newOperationId(),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ödeme kaydedildi'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppErrors.message(e)),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  void _confirmDelete(CreditModel credit) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.delete, color: AppTheme.errorColor),
            ),
            const SizedBox(width: 12),
            const Text('Veresiyeyi Sil'),
          ],
        ),
        content: Text(
          '${credit.customerFullName} müşterisine ait veresiye kaydını silmek istediğinizden emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await context.read<CreditProvider>().deleteCredit(credit.id);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Veresiye kaydı silindi'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppErrors.message(e)),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }
}

// Tab Bilgisi
class _TabInfo {
  final String label;
  final IconData icon;
  final Color color;

  _TabInfo({
    required this.label,
    required this.icon,
    required this.color,
  });
}
