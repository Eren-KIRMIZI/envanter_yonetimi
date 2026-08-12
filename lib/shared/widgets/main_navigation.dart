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
import 'dart:ui';

/// Stokya App Shell — masaüstünde sidebar, mobilde alt navigasyon + drawer.
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  static const _navItems = [
    _NavItem(0, 'Ana Sayfa', Icons.dashboard_outlined, Icons.dashboard),
    _NavItem(1, 'Ürünler', Icons.inventory_2_outlined, Icons.inventory_2),
    _NavItem(2, 'Veresiye', Icons.payments_outlined, Icons.payments),
    _NavItem(3, 'Raporlar', Icons.bar_chart, Icons.bar_chart),
  ];

  static const _moreItems = [
    _NavItem(4, 'Notlar', Icons.edit_note_outlined, Icons.edit_note),
    _NavItem(5, 'Randevular', Icons.calendar_month_outlined, Icons.calendar_month),
    _NavItem(6, 'Ayarlar', Icons.settings_outlined, Icons.settings),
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
        context.read<SalesProvider>().loadAllSales();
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
            final isWide = constraints.maxWidth >= AppTheme.base * 96; // 768px
            final isEmployee = authProvider.isEmployee;

            final mainItems = isEmployee
                ? const [
                    _NavItem(0, 'Ana Sayfa', Icons.dashboard_outlined, Icons.dashboard),
                    _NavItem(1, 'Ürünler', Icons.inventory_2_outlined, Icons.inventory_2),
                  ]
                : _navItems;
            final moreItems = isEmployee
                ? const [
                    _NavItem(6, 'Ayarlar', Icons.settings_outlined, Icons.settings),
                  ]
                : _moreItems;

            return Scaffold(
              backgroundColor: AppTheme.backgroundColor,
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
                        if (isWide)
                          const SizedBox.shrink()
                        else
                          _MobileTopBar(
                            onOpenMenu: () => _openMobileMenu(
                              context,
                              mainItems,
                              moreItems,
                              appProvider,
                            ),
                          ),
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
                        backgroundColor: appProvider.isOnline
                            ? AppTheme.successColor
                            : AppTheme.warningColor,
                        icon: Icon(
                          appProvider.isOnline
                              ? Icons.cloud_done
                              : Icons.cloud_off,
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

  void _openMobileMenu(
    BuildContext context,
    List<_NavItem> mainItems,
    List<_NavItem> moreItems,
    AppProvider appProvider,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppTheme.gutter, AppTheme.gutter, AppTheme.gutter, 0),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: AppTheme.gradientCta,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'S',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.sm),
                    Text(
                      'Menü',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.sm),
              for (final item in [...mainItems, ...moreItems])
                ListTile(
                  dense: true,
                  leading: Icon(
                    item.index == appProvider.currentIndex
                        ? item.selectedIcon
                        : item.icon,
                    color: item.index == appProvider.currentIndex
                        ? AppTheme.primaryColor
                        : AppTheme.onSurfaceVariant,
                  ),
                  title: Text(
                    item.label,
                    style: TextStyle(
                      color: item.index == appProvider.currentIndex
                          ? AppTheme.textPrimary
                          : AppTheme.onSurfaceVariant,
                      fontWeight: item.index == appProvider.currentIndex
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    appProvider.setCurrentIndex(item.index);
                  },
                ),
              const SizedBox(height: AppTheme.base),
            ],
          ),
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
  final IconData selectedIcon;

  const _NavItem(this.index, this.label, this.icon, this.selectedIcon);
}

// Kalici offline / bekleyen senkronizasyon seridi. Gecici status mesajlari FAB
// ile gosterilirken bu serit her zaman gorunur: offline ise kullanici uyarilir,
// cevrimiciken kuyrukta islem varsa senkronize etme aksiyonu sunar.
class _SyncBanner extends StatelessWidget {
  final AppProvider appProvider;

  const _SyncBanner({required this.appProvider});

  @override
  Widget build(BuildContext context) {
    final offline = !appProvider.isOnline;
    final pending = appProvider.pendingSyncCount;

    return Material(
      color: offline ? AppTheme.warningColor : AppTheme.primary,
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

/// Mobil üst bar: marka + menü butonu.
class _MobileTopBar extends StatelessWidget {
  final VoidCallback onOpenMenu;

  const _MobileTopBar({required this.onOpenMenu});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      elevation: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor.withValues(alpha: 0.85),
              border: const Border(bottom: BorderSide(color: AppTheme.outlineVariant)),
              boxShadow: const [
                BoxShadow(
                  color: AppTheme.shadowSubtle,
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: AppTheme.gradientCta,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Text(
                  'S',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.sm),
            const Text(
              'Stokya',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.navyColor,
                letterSpacing: -0.3,
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Menü',
              onPressed: onOpenMenu,
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.surfaceContainer,
              ),
              icon: const Icon(Icons.menu, color: AppTheme.onSurfaceVariant),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}

/// Masaüstü / geniş ekran kenar çubuğu.
class _Sidebar extends StatefulWidget {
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
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  bool _collapsed = false;

  @override
  Widget build(BuildContext context) {
    final collapsed = _collapsed;
    final width = collapsed ? 76.0 : 256.0;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          width: width,
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor.withValues(alpha: 0.85),
            border: const Border(
              right: BorderSide(color: AppTheme.outlineVariant),
            ),
            boxShadow: const [
              BoxShadow(
                color: AppTheme.shadowMedium,
                blurRadius: 8,
                offset: Offset(2, 0),
              ),
            ],
          ),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Marka başlığı
          Padding(
            padding: EdgeInsets.fromLTRB(
              collapsed ? 0 : AppTheme.gutter,
              AppTheme.md,
              collapsed ? 0 : AppTheme.gutter,
              AppTheme.gutter,
            ),
            child: Row(
              mainAxisAlignment:
                  collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: AppTheme.gradientCta,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: AppTheme.shadowOrange,
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      'S',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ),
                if (!collapsed) ...[
                  const SizedBox(width: AppTheme.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Stokya',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navyColor,
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          'İşletme Yönetimi',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.onSurfaceVariant,
                                fontSize: 11,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Daralt / genişlet
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: collapsed ? 0 : AppTheme.gutter,
              vertical: AppTheme.xs,
            ),
            child: IconButton(
              tooltip: collapsed ? 'Menüyü genişlet' : 'Menüyü daralt',
              onPressed: () => setState(() => _collapsed = !_collapsed),
              icon: const Icon(
                Icons.menu_open,
                color: AppTheme.onSurfaceVariant,
              ),
            ),
          ),

          // Navigasyon
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: collapsed ? AppTheme.base : AppTheme.sm,
              ),
              children: [
                for (final item in widget.mainItems)
                  _SidebarItem(
                    item: item,
                    collapsed: collapsed,
                    isActive: item.index == widget.currentIndex,
                    onTap: () => widget.onSelected(item.index),
                  ),
                if (widget.moreItems.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.base),
                  if (!collapsed)
                    Padding(
                      padding: const EdgeInsets.only(
                        left: AppTheme.gutter,
                        bottom: AppTheme.base,
                      ),
                      child: Text(
                        'Daha Fazla',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppTheme.onSurfaceVariant,
                              fontSize: 11,
                              letterSpacing: 1.0,
                            ),
                      ),
                    ),
                  for (final item in widget.moreItems)
                    _SidebarItem(
                      item: item,
                      collapsed: collapsed,
                      isActive: item.index == widget.currentIndex,
                      onTap: () => widget.onSelected(item.index),
                    ),
                ],
              ],
            ),
          ),

          // Alt bölüm: kullanıcı + çıkış
          Container(
            padding: EdgeInsets.all(collapsed ? AppTheme.base : AppTheme.sm),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceContainerLow,
              border: Border(top: BorderSide(color: AppTheme.dividerColor)),
            ),
            child: _SidebarUserFooter(
              collapsed: collapsed,
            ),
          ),
        ],
      ),
    )));
  }
}

/// Kullanıcı kartı + çıkış (sidebar altında).
class _SidebarUserFooter extends StatelessWidget {
  final bool collapsed;

  const _SidebarUserFooter({required this.collapsed});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).currentUser;
    final displayName = user?.name ?? 'Kullanıcı';
    final business = user?.businessName ?? '';
    final roleLabel = user?.role == 'admin' ? 'Yönetici' : 'Personel';
    final initials = displayName.isNotEmpty
        ? displayName
            .split(' ')
            .take(2)
            .map((p) => p.isNotEmpty ? p[0].toUpperCase() : '')
            .join()
        : 'S';

    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment:
                  collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainer.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                if (!collapsed) ...[
                  const SizedBox(width: AppTheme.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Text(
                          business.isEmpty ? roleLabel : '$business • $roleLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                              ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Çıkış Yap',
                    onPressed: () => _confirmSignOut(context),
                    icon: const Icon(
                        Icons.logout,
                        size: 20,
                        color: AppTheme.errorColor,
                      ),
                    ),
                  ],
              ],
            ),
            if (collapsed) ...[
              const SizedBox(height: 16),
              IconButton(
                tooltip: 'Çıkış Yap',
                onPressed: () => _confirmSignOut(context),
                icon: const Icon(
                  Icons.logout,
                  size: 22,
                  color: AppTheme.errorColor,
                ),
              ),
            ],
            if (!collapsed)
              Padding(
                padding: const EdgeInsets.only(top: AppTheme.base),
                child: OutlinedButton.icon(
                  onPressed: () => _confirmSignOut(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.errorColor,
                    side: const BorderSide(color: AppTheme.errorColor),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('Çıkış Yap'),
                ),
              ),
          ],
        );
      },
    );
  }

  void _confirmSignOut(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Çıkış Yap'),
        content: const Text('Oturumunuzu kapatmak istediğinizden emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Vazgeç'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await Provider.of<AuthProvider>(context, listen: false).signOut();
            },
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final _NavItem item;
  final bool isActive;
  final bool collapsed;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.item,
    required this.isActive,
    required this.collapsed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.xs),
      child: Material(
        color: isActive
            ? AppTheme.primaryContainer.withValues(alpha: 0.12)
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
                  isActive ? item.selectedIcon : item.icon,
                  size: 22,
                  color: isActive
                      ? AppTheme.primaryColor
                      : AppTheme.onSurfaceVariant,
                ),
                if (!collapsed) ...[
                  const SizedBox(width: AppTheme.sm),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: isActive
                                ? AppTheme.textPrimary
                                : AppTheme.onSurfaceVariant,
                            fontWeight: isActive
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                    ),
                  ),
                ],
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
      backgroundColor: AppTheme.surfaceContainerLowest,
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
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppTheme.sm),
              for (final item in moreItems)
                ListTile(
                  leading: Icon(
                    item.index == currentIndex ? item.selectedIcon : item.icon,
                    color: item.index == currentIndex
                        ? AppTheme.primaryColor
                        : AppTheme.onSurfaceVariant,
                  ),
                  title: Text(
                    item.label,
                    style: TextStyle(
                      color: item.index == currentIndex
                          ? AppTheme.primaryColor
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
          selectedIcon: Icon(item.selectedIcon),
          label: item.label,
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        border: const Border(top: BorderSide(color: AppTheme.dividerColor)),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: const [
          BoxShadow(
            color: AppTheme.shadowMedium,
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
