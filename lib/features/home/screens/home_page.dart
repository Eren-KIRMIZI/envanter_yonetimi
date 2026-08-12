import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/models/user_model.dart';
import '../../../shared/models/product_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../features/auth/screens/login_screen.dart';
import '../services/public_service.dart';
import 'public_product_search_screen.dart';
import 'public_product_detail_screen.dart';
import 'public_business_screen.dart';
import '../../appointments/screens/book_appointment_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<ProductModel> _featuredProducts = [];
  List<UserModel> _businesses = [];
  bool _isLoading = true;

  final List<Map<String, dynamic>> _categories = AppConstants.categoryStyles;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    // Build tamamlandıktan sonra veri yükle
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      // Vitrin kataloğu (public endpoint — auth gerekmez; kullanıcıya özel
      // envanter artık giriş yapılmış ekranlardan geliyor)
      final products = await PublicService.fetchAllProducts();

      // Popüler ürünler (ilk 8 ürün)
      setState(() {
        _featuredProducts = products.take(8).toList();
      });

      // İşletmeleri yükle
      final businesses = await PublicService.fetchBusinesses();

      setState(() {
        _businesses = businesses.take(10).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: const Text(
              'S',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
        ),
        title: const Text(
          'Stokya',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppTheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: AppTheme.onSurfaceVariant),
            onPressed: () {},
          ),
          Consumer<AuthProvider>(
            builder: (context, authProvider, child) {
              if (authProvider.isAuthenticated) {
                return Row(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person_outline, size: 20, color: AppTheme.onSurfaceVariant),
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout, color: AppTheme.primaryColor),
                      tooltip: 'Çıkış Yap',
                      onPressed: () => authProvider.signOut(),
                    ),
                  ],
                );
              } else {
                return IconButton(
                  icon: const Icon(Icons.login, color: AppTheme.primaryColor),
                  tooltip: 'Giriş Yap',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },
                );
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHomeTab(),
          const PublicProductSearchScreen(),
          const BookAppointmentScreen(hideAppBar: true),
        ],
      ),
      bottomNavigationBar: Container(
        height: 75,
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainerLowest,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: const [
            BoxShadow(color: Color(0x08000000), blurRadius: 10, offset: Offset(0, -2))
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(child: _buildNavItem(0, 'Anasayfa', Icons.home_outlined, Icons.home)),
                const Expanded(child: SizedBox()), // Space for center
                Expanded(child: _buildNavItem(2, 'Randevu Al', Icons.calendar_today_outlined, Icons.calendar_today)),
              ],
            ),
            Positioned(
              top: -24,
              child: GestureDetector(
                onTap: () => _tabController.animateTo(1),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.surfaceContainerLowest, width: 4),
                        boxShadow: [
                          BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))
                        ],
                      ),
                      child: const Icon(Icons.search, color: Colors.white, size: 24),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ürün Ara',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: _tabController.index == 1 ? FontWeight.bold : FontWeight.w500,
                        color: _tabController.index == 1 ? AppTheme.textPrimary : AppTheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, String label, IconData iconOutlined, IconData iconFilled) {
    final isSelected = _tabController.index == index;
    return GestureDetector(
      onTap: () => _tabController.animateTo(index),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 3,
            width: 32,
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.primaryColor : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Icon(
            isSelected ? iconFilled : iconOutlined,
            color: isSelected ? AppTheme.primaryColor : AppTheme.outline,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? AppTheme.primaryColor : AppTheme.outline,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero Section (Discover Neighborhood)
          _buildHeroSection(),

          const SizedBox(height: 24),

          // Kategoriler
          _buildCategoriesSection(),

          const SizedBox(height: 24),

          // Popüler Ürünler
          if (_featuredProducts.isNotEmpty) _buildFeaturedProductsSection(),

          const SizedBox(height: 24),

          // İşletmeler
          if (_businesses.isNotEmpty) _buildBusinessesSection(),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          Text(
            'Discover Your Local Neighborhood',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.onSurface,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            'Support local businesses and find unique products right in your district. Solidifying community through shared commerce.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppTheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 24),
          // Arama çubuğu mobilde göster
          LayoutBuilder(builder: (context, constraints) {
            if (constraints.maxWidth > 600) return const SizedBox.shrink();
            return Container(
              constraints: const BoxConstraints(maxWidth: 400),
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                boxShadow: const [BoxShadow(color: AppTheme.shadowSubtle, blurRadius: 4, offset: Offset(0, 2))],
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search local products...',
                  prefixIcon: const Icon(Icons.search, color: AppTheme.onSurfaceVariant),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                onTap: () {
                  _tabController.animateTo(1);
                },
              ),
            );
          }),
        ],
      ),
    );
  }



  Widget _buildCategoriesSection() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWeb = screenWidth > 600;
    final crossAxisCount = isWeb ? 10 : 4;
    final childAspectRatio = isWeb ? 1.1 : 0.85;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            icon: Icons.category,
            title: 'Kategoriler',
            color: AppTheme.primaryColor,
          ),
          const SizedBox(height: AppTheme.gutter),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: childAspectRatio,
              crossAxisSpacing: isWeb ? 8 : 12,
              mainAxisSpacing: isWeb ? 8 : 12,
            ),
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final category = _categories[index];
              return _buildCategoryCard(category, isWeb);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> category, bool isWeb) {
    final gradient = category['gradient'] as List<Color>;
    return InkWell(
      onTap: () {
        _tabController.animateTo(1);
      },
      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          boxShadow: [
            BoxShadow(
              color: (category['color'] as Color).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(isWeb ? 10 : 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                category['icon'] as IconData,
                color: Colors.white,
                size: isWeb ? 32 : 28,
              ),
            ),
            SizedBox(height: isWeb ? 6 : 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                category['name'] as String,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isWeb ? 13 : 11,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedProductsSection() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWeb = screenWidth > 600;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.inventory_2,
            title: 'Freshly Stocked',
            color: AppTheme.primaryColor,
            trailing: TextButton.icon(
              onPressed: () {
                _tabController.animateTo(1);
              },
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: const Text('Tümünü Gör'),
            ),
          ),
          const SizedBox(height: AppTheme.gutter),
          isWeb
              ? GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: AppTheme.gutter,
                    mainAxisSpacing: AppTheme.gutter,
                  ),
                  itemCount: _featuredProducts.length > 8 ? 8 : _featuredProducts.length,
                  itemBuilder: (context, index) {
                    final product = _featuredProducts[index];
                    return _buildProductCard(product, isWeb);
                  },
                )
              : SizedBox(
                  height: 280,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    itemCount: _featuredProducts.length,
                    itemBuilder: (context, index) {
                      final product = _featuredProducts[index];
                      return _buildProductCard(product, isWeb);
                    },
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildProductCard(ProductModel product, bool isWeb) {
    final cardWidth = isWeb ? null : 160.0;
    final isLowStock = product.stock <= product.minStock;

    return Container(
      width: cardWidth,
      margin: EdgeInsets.only(right: isWeb ? 0 : 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: const Color(0x14C4C6CF)),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000613), blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => PublicProductDetailScreen(product: product)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Görsel + favori
            Expanded(
              flex: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: AppTheme.surfaceContainerLow,
                    child: product.imageUrls.isNotEmpty
                        ? (kIsWeb
                            ? Image.network(product.imageUrls.first, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(Icons.image, size: 36, color: AppTheme.outline))
                            : CachedNetworkImage(imageUrl: product.imageUrls.first, fit: BoxFit.cover,
                                placeholder: (_, __) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                errorWidget: (_, __, ___) => const Icon(Icons.image, size: 36, color: AppTheme.outline)))
                        : const Icon(Icons.image, size: 36, color: AppTheme.outline),
                  ),
                  if (isLowStock)
                    Positioned(
                      top: 6, left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: AppTheme.errorColor, borderRadius: BorderRadius.circular(20)),
                        child: const Text('Az Stok', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  Positioned(
                    top: 4, right: 4,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.90),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {},
                        child: const Padding(
                          padding: EdgeInsets.all(5),
                          child: Icon(Icons.favorite_border, size: 15, color: AppTheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Bilgi
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: isWeb ? 13 : 12.5, color: AppTheme.textPrimary, height: 1.2),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(product.brand,
                      style: const TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    // Mağaza rozeti
                    Row(children: [
                      Container(
                        width: 14, height: 14,
                        decoration: BoxDecoration(color: AppTheme.primaryColor, borderRadius: BorderRadius.circular(3)),
                        child: const Icon(Icons.store, size: 9, color: Colors.white),
                      ),
                      const SizedBox(width: 4),
                      const Flexible(
                        child: Text('Stokya Market',
                          style: TextStyle(fontSize: 11, color: AppTheme.primaryColor, fontWeight: FontWeight.w600),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ]),
                    if (product.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(product.description,
                        style: const TextStyle(fontSize: 10, color: AppTheme.onSurfaceVariant),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text('${product.price.toStringAsFixed(2)} ₺',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                            overflow: TextOverflow.ellipsis),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isLowStock
                                ? AppTheme.errorColor.withValues(alpha: 0.10)
                                : AppTheme.primaryColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('${product.stock.toStringAsFixed(0)} ${product.unit}',
                            style: TextStyle(
                              color: isLowStock ? AppTheme.errorColor : AppTheme.primaryColor,
                              fontSize: 10, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessesSection() {
    final isWeb = MediaQuery.of(context).size.width > 600;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.storefront,
            title: 'Featured Neighbors',
            color: AppTheme.primaryColor,
            trailing: _businesses.length > 5
                ? TextButton.icon(
                    onPressed: () {
                      _tabController.animateTo(2);
                    },
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: const Text('Tümünü Gör'),
                  )
                : null,
          ),
          const SizedBox(height: AppTheme.gutter),
          isWeb ? GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 1.5,
              crossAxisSpacing: AppTheme.gutter,
              mainAxisSpacing: AppTheme.gutter,
            ),
            itemCount: _businesses.length > 3 ? 3 : _businesses.length,
            itemBuilder: (context, index) => _buildBusinessCard(_businesses[index]),
          ) : ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _businesses.length > 3 ? 3 : _businesses.length,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.gutter),
              child: _buildBusinessCard(_businesses[index]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessCard(UserModel business) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => PublicBusinessScreen(business: business)),
        );
      },
      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: AppTheme.glassDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainer.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      business.businessName?.isNotEmpty == true ? business.businessName![0].toUpperCase() : 'B',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        business.businessName ?? business.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Row(
                        children: [
                          Icon(Icons.location_on, size: 14, color: AppTheme.onSurfaceVariant),
                          const SizedBox(width: 4),
                          Text('Local District', style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Text(
                'Quality goods and local services available now.',
                style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 14),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.only(top: 16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppTheme.surfaceVariant)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${business.productCount} Products', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 12)),
                  const Icon(Icons.arrow_forward, size: 20, color: AppTheme.primaryColor),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
