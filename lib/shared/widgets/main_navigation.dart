import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../features/home/screens/dashboard_screen.dart';
import '../../features/products/screens/products_screen.dart';
import '../../features/credit/screens/credit_screen.dart';
import '../../features/reports/screens/reports_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/notes/screens/notes_screen.dart';
import '../../features/appointments/screens/appointments_screen.dart';
import '../../core/services/stream_service.dart';
import '../../features/products/providers/product_provider.dart';
import '../../features/credit/providers/credit_provider.dart';
import '../../features/products/providers/sales_provider.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {

  static const _navItems = [
    _NavItem(0, 'Dashboard', Icons.grid_view),
    _NavItem(1, 'Ürünler', Icons.inventory_2),
    _NavItem(3, 'Raporlar', Icons.bar_chart),
    _NavItem(2, 'Veresiye', Icons.payments),
  ];

  static const _moreItems = [
    _NavItem(4, 'Notlar', Icons.edit_note),
    _NavItem(5, 'Randevular', Icons.calendar_month),
    _NavItem(6, 'Ayarlar', Icons.settings),
  ];

  @override
  void initState() {
    super.initState();
    // SSE servisini başlat ve dinle
    StreamService().connect();
    StreamService().onUpdate.listen((_) {
      if (mounted) {
        // SSE üzerinden invalidate sinyali gelince aktif verileri arka planda tazele
        context.read<ProductProvider>().loadProducts();
        context.read<CreditProvider>().loadCredits();
        context.read<SalesProvider>().loadRecentSales();
        context.read<AppProvider>().syncNow();
      }
    });
  }

  @override
  void dispose() {
    StreamService().dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<AppProvider, AuthProvider>(
      builder: (context, appProvider, authProvider, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 768;
            final isEmployee = authProvider.isEmployee;

            final mainItems = isEmployee
                ? const [_NavItem(0, 'Dashboard', Icons.grid_view), _NavItem(1, 'Ürünler', Icons.inventory_2)]
                : _navItems;
            final moreItems = isEmployee
                ? const [_NavItem(6, 'Ayarlar', Icons.settings)]
                : _moreItems;

            return Scaffold(
              body: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isWide)
                    _Sidebar(
                      mainItems: mainItems,
                      moreItems: moreItems,
                      currentIndex: appProvider.currentIndex,
                      onSelected: appProvider.setCurrentIndex,
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        if (!appProvider.isOnline ||
                            appProvider.pendingSyncCount > 0)
                          _SyncBanner(appProvider: appProvider),
                        Expanded(child: _buildBody(appProvider.currentIndex)),
                      ],
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: isWide
                  ? null
                  : _MobileNav(
                      mainItems: mainItems,
                      moreItems: moreItems,
                      currentIndex: appProvider.currentIndex,
                      onSelected: appProvider.setCurrentIndex,
                    ),
              floatingActionButton: appProvider.statusMessage != null
                  ? Container(
                      margin: const EdgeInsets.only(bottom: 72),
                      child: FloatingActionButton.extended(
                        onPressed: () => appProvider.clearStatusMessage(),
                        backgroundColor:
                            appProvider.isOnline ? AppTheme.successColor : AppTheme.warningColor,
                        icon: Icon(
                          appProvider.isOnline ? Icons.cloud_done : Icons.cloud_off,
                          color: Colors.white,
                        ),
                        label: Text(
                          appProvider.statusMessage!,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    )
                  : null,
            );
          },
        );
      },
    );
  }

  Widget _buildBody(int currentIndex) {
    // IndexedStack mevcut ekran durumlarını (kaydırma, filtre) korur
    return IndexedStack(
      index: currentIndex,
      children: const [
        DashboardScreen(),
        ProductsScreen(),
        CreditScreen(),
        ReportsScreen(),
        NotesScreen(),
        AppointmentsScreen(),
        SettingsScreen(),
      ],
    );
  }
}

class _NavItem {
  final int index;
  final String label;
  final IconData icon;

  const _NavItem(this.index, this.label, this.icon);
}

// Kalici offline / bekleyen senkronizasyon seridi. Gecici status mesajlari FAB
// ile gosterilirken bu serit her zaman gorunur: offline ise kullanici uyarilir,
// cevrimiciyken kuyrukta islem varsa senkronize etme aksiyonu sunar.
class _SyncBanner extends StatelessWidget {
  final AppProvider appProvider;

  const _SyncBanner({required this.appProvider});

  @override
  Widget build(BuildContext context) {
    final offline = !appProvider.isOnline;
    final pending = appProvider.pendingSyncCount;

    return Material(
      color: offline ? AppTheme.warningColor : AppTheme.primaryColor,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter, vertical: 6),
        child: Row(
          children: [
            Icon(
              offline ? Icons.cloud_off : Icons.sync,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: AppTheme.sm),
            Expanded(
              child: Text(
                offline
                    ? (pending > 0
                        ? 'Çevrimdışı — $pending işlem kuyrukta'
                        : 'Çevrimdışı mod — değişiklikler kuyruğa alınıyor')
                    : '$pending işlem senkronize bekliyor',
                style: const TextStyle(color: Colors.white, fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!offline && pending > 0)
              TextButton(
                onPressed: appProvider.syncNow,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.sm),
                ),
                child: const Text('Senkronize Et', style: TextStyle(fontSize: 13)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final List<_NavItem> mainItems;
  final List<_NavItem> moreItems;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  const _Sidebar({
    required this.mainItems,
    required this.moreItems,
    required this.currentIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 256,
      color: AppTheme.surfaceContainerLowest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppTheme.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.md),
            child: Text(
              'Stokya',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          const SizedBox(height: AppTheme.md),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
              children: [
                for (final item in mainItems)
                  _SidebarItem(
                    item: item,
                    isActive: item.index == currentIndex,
                    onTap: () => onSelected(item.index),
                  ),
                const SizedBox(height: AppTheme.base),
                const Divider(),
                const SizedBox(height: AppTheme.base),
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppTheme.gutter,
                    bottom: AppTheme.base,
                  ),
                  child: Text(
                    'Daha Fazla',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppTheme.onSurfaceVariant,
                          fontSize: 12,
                          letterSpacing: 0.8,
                        ),
                  ),
                ),
                for (final item in moreItems)
                  _SidebarItem(
                    item: item,
                    isActive: item.index == currentIndex,
                    onTap: () => onSelected(item.index),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final _NavItem item;
  final bool isActive;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.xs),
      child: Material(
        color: isActive
            ? AppTheme.secondaryContainer.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.gutter,
              vertical: 12,
            ),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 22,
                  color: isActive ? AppTheme.secondary : AppTheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppTheme.sm),
                Text(
                  item.label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: isActive
                            ? AppTheme.secondary
                            : AppTheme.onSurfaceVariant,
                        fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                        letterSpacing: 0.4,
                        fontSize: 13,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileNav extends StatelessWidget {
  final List<_NavItem> mainItems;
  final List<_NavItem> moreItems;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  const _MobileNav({
    required this.mainItems,
    required this.moreItems,
    required this.currentIndex,
    required this.onSelected,
  });

  void _openMore(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppTheme.sm),
              Text(
                'Daha Fazla',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppTheme.sm),
              for (final item in moreItems)
                ListTile(
                  leading: Icon(
                    item.icon,
                    color: item.index == currentIndex
                        ? AppTheme.secondary
                        : AppTheme.onSurfaceVariant,
                  ),
                  title: Text(
                    item.label,
                    style: TextStyle(
                      color: item.index == currentIndex
                          ? AppTheme.secondary
                          : AppTheme.textPrimary,
                      fontWeight:
                          item.index == currentIndex ? FontWeight.bold : null,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    onSelected(item.index);
                  },
                ),
              const SizedBox(height: AppTheme.base),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <NavigationDestination>[
      for (final item in mainItems)
        NavigationDestination(
          icon: Icon(item.icon),
          selectedIcon: Icon(item.icon, fill: 1),
          label: item.label,
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        border: const Border(
          top: BorderSide(color: Color(0x1AC4C6CF)),
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000613),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: mainItems.indexWhere((e) => e.index == currentIndex),
        onDestinationSelected: (i) {
          if (i == mainItems.length) {
            _openMore(context);
          } else {
            onSelected(mainItems[i].index);
          }
        },
        destinations: [
          ...destinations,
          const NavigationDestination(
            icon: Icon(Icons.more_horiz),
            label: 'Daha Fazla',
          ),
        ],
      ),
    );
  }
}
