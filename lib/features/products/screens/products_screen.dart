import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/services/offline_queue_service.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/widgets/barcode_scanner_page.dart';
import '../../../shared/widgets/usb_barcode_listener.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/models/product_model.dart';
import '../providers/product_provider.dart';
import '../providers/sales_provider.dart';
import '../providers/favorites_provider.dart';
import 'add_product_screen.dart';
import 'product_detail_screen.dart';
import 'product_import_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen>
    with UsbBarcodeHandler {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;
  List<ProductModel> _filteredProducts = [];
  String _selectedCategory = 'Tümü';
  bool _isSearchActive = false;
  bool _isGridView = true;
  bool _lowStockOnly = false;
  List<String> _recentSearches = [];

  // Kategori seçenekleri ('Tümü' ekran özelidir; gerisi AppConstants tek kaynağı)
  final List<Map<String, dynamic>> _categories = [
    {'name': 'Tümü', 'icon': Icons.apps, 'color': const Color(0xFF6366F1)},
    ...AppConstants.categoryStyles,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false).loadProducts();
    });
    _loadRecentSearches();
    _loadDefaultView();
  }

  Future<void> _loadDefaultView() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final view = prefs.getString(AppConstants.productsDefaultViewKey);
      if (mounted && view != null) {
        setState(() => _isGridView = view != 'list');
      }
    } catch (e) {
      // Silent fail
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  void onUsbBarcodeReceived(String barcode) {
    setState(() {
      _searchController.text = barcode;
    });
    _onSearchChanged(barcode);
    showBarcodeSuccess(barcode);
  }

  @override
  Widget build(BuildContext context) {
    return UsbBarcodeListener(
      onBarcodeScanned: handleUsbBarcode,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Consumer<ProductProvider>(
          builder: (context, productProvider, child) {
            return CustomScrollView(
              slivers: [
                // Custom App Bar
                _buildSliverAppBar(productProvider),

                // Search Bar
                SliverToBoxAdapter(
                  child: _buildSearchBar(),
                ),

                // Recent Searches
                SliverToBoxAdapter(
                  child: _buildRecentSearches(),
                ),

                // Category Filter
                SliverToBoxAdapter(
                  child: _buildCategoryFilter(),
                ),

                // Products
                if (productProvider.isLoading)
                  _buildProductsSkeleton()
                else if (productProvider.errorMessage != null)
                  SliverFillRemaining(
                    child: _buildErrorState(productProvider),
                  )
                else
                  _buildProductsGrid(productProvider),
              ],
            );
          },
        ),
        floatingActionButton: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            if (!authProvider.isAdmin) return const SizedBox.shrink();

            return FloatingActionButton(
              onPressed: () => _navigateToAddProduct(),
              tooltip: 'Ürün Ekle',
              child: const Icon(Icons.add, size: 28),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(ProductProvider productProvider) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    return SliverAppBar(
      floating: true,
      pinned: true,
      backgroundColor: AppTheme.backgroundColor,
      surfaceTintColor: Colors.transparent,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ürünler',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          Text(
            '${productProvider.products.length} ürün',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.onSurfaceVariant,
                  fontSize: 13,
                ),
          ),
        ],
      ),
      actions: [
        // Kritik Stok Filtresi
        IconButton(
          tooltip: 'Sadece kritik stok',
          style: IconButton.styleFrom(
            backgroundColor: _lowStockOnly
                ? AppTheme.warningColor.withValues(alpha: 0.15)
                : AppTheme.surfaceContainer,
          ),
          icon: Icon(
            Icons.warning_amber,
            color: _lowStockOnly
                ? AppTheme.warningColor
                : AppTheme.onSurfaceVariant,
          ),
          onPressed: () {
            setState(() => _lowStockOnly = !_lowStockOnly);
            _updateFilteredProducts();
          },
        ),
        const SizedBox(width: 4),
        // Grid/List Toggle
        IconButton(
          tooltip: _isGridView ? 'Liste görünümü' : 'Grid görünümü',
          style: IconButton.styleFrom(
            backgroundColor: AppTheme.surfaceContainer,
          ),
          icon: Icon(
            _isGridView ? Icons.view_list : Icons.grid_view,
            color: AppTheme.onSurfaceVariant,
          ),
          onPressed: () {
            setState(() => _isGridView = !_isGridView);
          },
        ),
        const SizedBox(width: 4),
        // Refresh
        IconButton(
          tooltip: 'Yenile',
          style: IconButton.styleFrom(
            backgroundColor: AppTheme.surfaceContainer,
          ),
          icon: const Icon(Icons.refresh, color: AppTheme.onSurfaceVariant),
          onPressed: () => productProvider.loadProducts(),
        ),
        const SizedBox(width: 4),
        if (authProvider.isAdmin)
          IconButton(
            tooltip: 'Toplu Ürün Yükle',
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.surfaceContainer,
            ),
            icon: const Icon(Icons.upload_file, color: AppTheme.onSurfaceVariant),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProductImportScreen()),
              );
              if (result == true) {
                productProvider.loadProducts();
              }
            },
          ),
        const SizedBox(width: AppTheme.base),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(AppTheme.gutter, AppTheme.sm, AppTheme.gutter, AppTheme.sm),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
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
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Ürün adı, marka veya barkod ara...',
          hintStyle: const TextStyle(color: AppTheme.outline, fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: AppTheme.onSurfaceVariant),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // USB Icon
              Tooltip(
                message: 'USB Barkod Destekli',
                child: Icon(
                  Icons.usb,
                  color: AppTheme.primaryColor.withValues(alpha: 0.5),
                  size: 20,
                ),
              ),
              const SizedBox(width: 4),
              // Camera Scan
              IconButton(
                icon: const Icon(Icons.qr_code_scanner, color: AppTheme.primaryColor),
                onPressed: _scanBarcodeWithCamera,
              ),
              // Clear
              if (_isSearchActive)
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                ),
            ],
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        onChanged: _onSearchChanged,
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category['name'];
          final color = category['color'] as Color;

          return Padding(
            padding: const EdgeInsets.only(right: AppTheme.base),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCategory = category['name'] as String;
                });
                _updateFilteredProducts();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.gutter,
                  vertical: AppTheme.base,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? color : AppTheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(
                    color: isSelected ? color : AppTheme.outlineVariant,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      category['icon'] as IconData,
                      size: 16,
                      color: isSelected ? Colors.white : color,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      category['name'] as String,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : AppTheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductsSkeleton() {
    return SliverToBoxAdapter(
      child: SkeletonPulse(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (var i = 0; i < 8; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const SkeletonBox(width: 70, height: 70, radius: 12),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SkeletonBox(
                              height: 14,
                              width: double.infinity,
                            ),
                            const SizedBox(height: 8),
                            const SkeletonBox(height: 11, width: 120),
                            const SizedBox(height: 10),
                            const SkeletonBox(height: 14, width: 90, radius: 6),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(ProductProvider productProvider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline, size: 48, color: Colors.red),
          ),
          const SizedBox(height: 16),
          Text('Hata: ${productProvider.errorMessage}'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => productProvider.loadProducts(),
            child: const Text('Tekrar Dene'),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsGrid(ProductProvider productProvider) {
    final products = _getFilteredProducts(productProvider.products);

    if (products.isEmpty) {
      return SliverFillRemaining(
        child: _buildEmptyState(),
      );
    }

    if (_isGridView) {
      // MediaQuery ile ekran genişliğini al
      final screenWidth = MediaQuery.of(context).size.width;
      int crossAxisCount;
      double childAspectRatio;

      if (screenWidth >= 1400) {
        // Büyük ekranlar (Web) - 6 sütun
        crossAxisCount = 6;
        childAspectRatio = 0.58;
      } else if (screenWidth >= 1200) {
        // Geniş ekranlar - 5 sütun
        crossAxisCount = 5;
        childAspectRatio = 0.58;
      } else if (screenWidth >= 900) {
        // Orta-geniş ekranlar - 4 sütun
        crossAxisCount = 4;
        childAspectRatio = 0.60;
      } else if (screenWidth >= 600) {
        // Tablet - 3 sütun
        crossAxisCount = 3;
        childAspectRatio = 0.60;
      } else {
        // Mobil - 2 sütun
        crossAxisCount = 2;
        childAspectRatio = 0.55;
      }

      return SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: childAspectRatio,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => _buildProductGridCard(products[index]),
            childCount: products.length,
          ),
        ),
      );
    } else {
      return SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => _buildProductListCard(products[index]),
            childCount: products.length,
          ),
        ),
      );
    }
  }

  Widget _buildEmptyState() {
    if (_isSearchActive) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.search_off, size: 48, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            const Text(
              'Ürün bulunamadı',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Farklı anahtar kelimeler deneyin',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            if (_recentSearches.isNotEmpty)
              Text(
                'Son aramalarınızdan biri işe yarayabilir',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                _searchController.clear();
                _onSearchChanged('');
              },
              icon: const Icon(Icons.clear),
              label: const Text('Aramayı Temizle'),
            ),
          ],
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.inventory_2, size: 48, color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 16),
          const Text(
            'Henüz ürün yok',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'İlk ürününüzü eklemek için butona tıklayın',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildProductGridCard(ProductModel product) {
    final isLowStock = product.stock <= product.minStock;
    final categoryData = _categories.firstWhere(
      (c) => c['name'] == product.category,
      orElse: () => _categories.last,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Kart boyutuna göre font ve padding ayarla
        final cardWidth = constraints.maxWidth;
        final isCompact = cardWidth < 150;
        final isVeryCompact = cardWidth < 120;

        final titleFontSize = isVeryCompact ? 10.0 : (isCompact ? 11.0 : 14.0);
        final priceFontSize = isVeryCompact ? 11.0 : (isCompact ? 12.0 : 16.0);
        final brandFontSize = isVeryCompact ? 8.0 : (isCompact ? 9.0 : 11.0);
        final stockFontSize = isVeryCompact ? 8.0 : (isCompact ? 9.0 : 11.0);
        final iconSize = isVeryCompact ? 20.0 : (isCompact ? 28.0 : 40.0);
        final padding = isVeryCompact ? 6.0 : (isCompact ? 8.0 : 12.0);
        final borderRadius = isVeryCompact ? 8.0 : (isCompact ? 10.0 : 16.0);
        final badgePaddingH = isVeryCompact ? 4.0 : (isCompact ? 5.0 : 8.0);
        final badgePaddingV = isVeryCompact ? 2.0 : (isCompact ? 2.0 : 4.0);

        return GestureDetector(
          onTap: () => _navigateToProductDetail(product),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: const Color(0x1AC4C6CF)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image
                Expanded(
                  flex: 6, // 3:2 yerine 6:5 oranı (Görsel biraz daha küçülecek, içerik artacak)
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(borderRadius)),
                        child: product.imageUrls.isNotEmpty
                            ? (kIsWeb
                                ? Image.network(
                                    product.imageUrls.first,
                                    width: double.infinity,
                                    height: double.infinity,
                                    fit: BoxFit.contain,
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        color: Colors.grey[200],
                                        child: Center(
                                          child: SizedBox(
                                            width: iconSize * 0.5,
                                            height: iconSize * 0.5,
                                            child: const CircularProgressIndicator(strokeWidth: 2),
                                          ),
                                        ),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      color: (categoryData['color'] as Color).withValues(alpha: 0.1),
                                      child: Icon(
                                        categoryData['icon'] as IconData,
                                        size: iconSize,
                                        color: categoryData['color'] as Color,
                                      ),
                                    ),
                                  )
                                : CachedNetworkImage(
                                    imageUrl: product.imageUrls.first,
                                    width: double.infinity,
                                    height: double.infinity,
                                    fit: BoxFit.contain,
                                    placeholder: (context, url) => Container(
                                      color: Colors.grey[200],
                                      child: Center(
                                        child: SizedBox(
                                          width: iconSize * 0.5,
                                          height: iconSize * 0.5,
                                          child: const CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                      ),
                                    ),
                                    errorWidget: (context, url, error) => Container(
                                      color: (categoryData['color'] as Color).withValues(alpha: 0.1),
                                      child: Icon(
                                        categoryData['icon'] as IconData,
                                        size: iconSize,
                                        color: categoryData['color'] as Color,
                                      ),
                                    ),
                                  ))
                            : Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      (categoryData['color'] as Color).withValues(alpha: 0.15),
                                      (categoryData['color'] as Color).withValues(alpha: 0.05),
                                    ],
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    categoryData['icon'] as IconData,
                                    size: iconSize,
                                    color: categoryData['color'] as Color,
                                  ),
                                ),
                              ),
                      ),
                      // Low Stock Badge
                      if (isLowStock)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: badgePaddingH, vertical: badgePaddingV),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: isVeryCompact
                                ? const Icon(Icons.warning, color: Colors.white, size: 10)
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.warning, color: Colors.white, size: isCompact ? 10 : 12),
                                      if (!isCompact) ...[
                                        const SizedBox(width: 4),
                                        Text(
                                          'Düşük',
                                          style: TextStyle(color: Colors.white, fontSize: isCompact ? 8 : 10),
                                        ),
                                      ],
                                    ],
                                  ),
                          ),
                        ),
                      // Favorite Button
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Consumer<FavoritesProvider>(
                          builder: (context, favoritesProvider, child) {
                            final isFav = favoritesProvider.isFavorite(product.id);
                            return GestureDetector(
                              onTap: () async {
                                try {
                                  await favoritesProvider.toggleFavorite(product.id);
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(AppErrors.message(e)),
                                        backgroundColor: AppTheme.errorColor,
                                      ),
                                    );
                                  }
                                }
                              },
                              child: Container(
                                padding: EdgeInsets.all(isVeryCompact ? 3 : 5),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isFav ? Icons.favorite : Icons.favorite_border,
                                  color: isFav ? Colors.redAccent : Colors.white,
                                  size: isVeryCompact ? 12 : (isCompact ? 14 : 16),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                // Info
                Expanded(
                  flex: 5, // İçeriğe daha fazla yer (eski: 2)
                  child: Padding(
                    padding: EdgeInsets.all(padding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween, // Spacer yerine spaceBetween
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: titleFontSize,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (product.brand.isNotEmpty && !isVeryCompact) ...[
                              const SizedBox(height: 1),
                              Text(
                                product.brand,
                                style: TextStyle(
                                  fontSize: brandFontSize,
                                  color: Colors.grey[600],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                        // const Spacer() yerine MainAxisAlignment.spaceBetween kullanıldı
                        Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    '₺${product.price.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: priceFontSize,
                                      fontWeight: FontWeight.bold,
                                      color: categoryData['color'] as Color,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: isVeryCompact ? 3 : 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isLowStock
                                        ? Colors.red.withValues(alpha: 0.1)
                                        : Colors.green.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${product.stock.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: stockFontSize,
                                      fontWeight: FontWeight.bold,
                                      color: isLowStock ? Colors.red : Colors.green,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            // Satış Yap Butonu
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                            onPressed: () => _showQuickSaleDialog(product),
                            icon: Icon(Icons.shopping_cart, size: isVeryCompact ? 12 : 14),
                            label: Text(
                              'Satış',
                              style: TextStyle(fontSize: isVeryCompact ? 10 : 12),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.successColor,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: isVeryCompact ? 8 : 12), // Buton büyütüldü
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 2,
                            ),
                          ),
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
      },
    );
  }

  Widget _buildProductListCard(ProductModel product) {
    final isLowStock = product.stock <= product.minStock;
    final categoryData = _categories.firstWhere(
      (c) => c['name'] == product.category,
      orElse: () => _categories.last,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x1AC4C6CF)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 70,
            height: 70,
            color: Colors.grey[50],
            child: product.imageUrls.isNotEmpty
                ? (kIsWeb
                    ? Image.network(
                        product.imageUrls.first,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) => Icon(
                          categoryData['icon'] as IconData,
                          color: categoryData['color'] as Color,
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: product.imageUrls.first,
                        fit: BoxFit.contain,
                        placeholder: (context, url) => const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (context, url, error) => Icon(
                          categoryData['icon'] as IconData,
                          color: categoryData['color'] as Color,
                        ),
                      ))
                : Icon(
                    categoryData['icon'] as IconData,
                    color: categoryData['color'] as Color,
                  ),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                product.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isLowStock)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.warning, color: Colors.red, size: 12),
                    SizedBox(width: 2),
                    Text(
                      'Düşük',
                      style: TextStyle(color: Colors.red, fontSize: 10),
                    ),
                  ],
                ),
              ),
            const SizedBox(width: 4),
            Consumer<FavoritesProvider>(
              builder: (context, favoritesProvider, child) {
                final isFav = favoritesProvider.isFavorite(product.id);
                return GestureDetector(
                  onTap: () async {
                    try {
                      await favoritesProvider.toggleFavorite(product.id);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(AppErrors.message(e)),
                            backgroundColor: AppTheme.errorColor,
                          ),
                        );
                      }
                    }
                  },
                  child: Icon(
                    isFav ? Icons.favorite : Icons.favorite_border,
                    size: 20,
                    color: isFav ? Colors.redAccent : Colors.grey[400],
                  ),
                );
              },
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (product.brand.isNotEmpty)
              Text(
                product.brand,
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Flexible(
                  child: Text(
                    '₺${product.price.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: categoryData['color'] as Color,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isLowStock
                        ? Colors.red.withValues(alpha: 0.1)
                        : Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Stok: ${product.stock.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: isLowStock ? Colors.red : Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: () => _showQuickSaleDialog(product),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successColor,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(12),
              ),
              child: const Icon(Icons.shopping_cart, size: 20),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: () => _navigateToProductDetail(product),
      ),
    );
  }

  void _onSearchChanged(String query) {
    setState(() {
      _isSearchActive = query.isNotEmpty;
    });

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (query.trim().isNotEmpty) {
        _saveSearchTerm(query.trim());
      }
      _updateFilteredProducts();
    });
  }

  Future<void> _loadRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('recent_searches') ?? [];
      if (mounted) {
        setState(() => _recentSearches = saved);
      }
    } catch (e) {
      debugPrint('Error loading recent searches: $e');
    }
  }

  Future<void> _saveSearchTerm(String term) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = List<String>.from(_recentSearches);
      list.removeWhere((t) => t.toLowerCase() == term.toLowerCase());
      list.insert(0, term);
      if (list.length > 8) list.removeRange(8, list.length);
      await prefs.setStringList('recent_searches', list);
      if (mounted) {
        setState(() => _recentSearches = list);
      }
    } catch (e) {
      debugPrint('Error saving recent search: $e');
    }
  }

  void _applyRecentSearch(String term) {
    setState(() {
      _searchController.text = term;
    });
    _onSearchChanged(term);
  }

  Widget _buildRecentSearches() {
    if (_isSearchActive || _recentSearches.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Son Aramalar',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              GestureDetector(
                onTap: () => _clearRecentSearches(),
                child: Text(
                  'Temizle',
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _recentSearches.length,
              itemBuilder: (context, index) {
                final term = _recentSearches[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    onPressed: () => _applyRecentSearch(term),
                    avatar: Icon(
                      Icons.history,
                      size: 16,
                      color: Colors.grey[500],
                    ),
                    label: Text(term),
                    labelStyle: const TextStyle(fontSize: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    backgroundColor: Colors.white,
                    side: BorderSide(color: Colors.grey[200]!),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _clearRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('recent_searches');
      if (mounted) {
        setState(() => _recentSearches = []);
      }
    } catch (e) {
      debugPrint('Error clearing recent searches: $e');
    }
  }

  void _updateFilteredProducts() {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    final products = productProvider.products;

    List<ProductModel> filtered = products.where((product) {
      final categoryMatch =
          _selectedCategory == 'Tümü' || product.category == _selectedCategory;
      if (!categoryMatch) return false;

      if (_lowStockOnly && !(product.stock <= product.minStock)) return false;

      if (_searchController.text.isEmpty) return true;

      final searchResults = productProvider.searchProducts(_searchController.text);
      return searchResults.contains(product);
    }).toList();

    setState(() {
      _filteredProducts = filtered;
    });
  }

  List<ProductModel> _getFilteredProducts(List<ProductModel> products) {
    if (_isSearchActive || _selectedCategory != 'Tümü' || _lowStockOnly) {
      return _filteredProducts;
    }
    return products;
  }

  void _scanBarcodeWithCamera() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const BarcodeScannorPage()),
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        _searchController.text = result;
      });
      _onSearchChanged(result);
      showBarcodeSuccess(result);
    }
  }

  void _navigateToAddProduct() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const AddProductScreen()),
    );
    if (result == true && mounted) {
      Provider.of<ProductProvider>(context, listen: false).loadProducts();
    }
  }

  void _navigateToProductDetail(ProductModel product) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    );
    if (result == true && mounted) {
      Provider.of<ProductProvider>(context, listen: false).loadProducts();
    }
  }

  void _showQuickSaleDialog(ProductModel product) {
    final quantityController = TextEditingController(text: '1');
    final priceController = TextEditingController(text: product.price.toStringAsFixed(2));
    String selectedType = 'cash';
    bool submitting = false; // cift dokunusla ikinci satis olusmasini onler

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.shopping_cart, color: AppTheme.successColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Hızlı Satış', style: TextStyle(fontSize: 18)),
                  Text(
                    product.name,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            // Stok Bilgisi
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Mevcut Stok:'),
                  Text(
                    '${product.stock.toStringAsFixed(0)} ${product.unit}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Adet
            TextField(
              controller: quantityController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Satış Adedi',
                suffixText: product.unit,
                prefixIcon: const Icon(Icons.numbers),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Fiyat
            TextField(
              controller: priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Satış Fiyatı (Opsiyonel)',
                prefixText: '₺ ',
                prefixIcon: const Icon(Icons.attach_money),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                helperText: 'Boş bırakılırsa normal fiyat kullanılır',
              ),
            ),
            const SizedBox(height: 12),

            // Ödeme Tipi
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    avatar: const Icon(Icons.payments, size: 18),
                    label: const Text('Nakit'),
                    selected: selectedType == 'cash',
                    onSelected: (_) => setDialogState(() => selectedType = 'cash'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChoiceChip(
                    avatar: const Icon(Icons.payment, size: 18),
                    label: const Text('Kart'),
                    selected: selectedType == 'card',
                    onSelected: (_) => setDialogState(() => selectedType = 'card'),
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          ElevatedButton.icon(
            onPressed: submitting
                ? null
                : () {
                    if (submitting) return; // cift dokunusta ikinci cagri engellenir
                    submitting = true;
                    final opId = OfflineQueueService.newOperationId();
                    _processQuickSale(
                      dialogContext,
                      product,
                      quantityController.text,
                      priceController.text,
                      selectedType,
                      opId,
                    ).whenComplete(() => submitting = false);
                  },
            icon: const Icon(Icons.check),
            label: const Text('Satışı Onayla'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _processQuickSale(
    BuildContext dialogContext,
    ProductModel product,
    String quantityStr,
    String priceStr,
    String saleType,
    String clientOpId,
  ) async {
    final quantity = double.tryParse(quantityStr);
    if (quantity == null || quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Geçerli bir miktar girin'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (quantity > product.stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stok yetersiz!'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    Navigator.pop(dialogContext);

    try {
      final salesProvider = context.read<SalesProvider>();
      final productProvider = context.read<ProductProvider>();
      final authProvider = context.read<AuthProvider>();

      // Fiyat belirleme - boşsa normal fiyat
      double salePrice = product.price;
      if (priceStr.isNotEmpty) {
        final parsedPrice = double.tryParse(priceStr.replaceAll(',', '.'));
        if (parsedPrice != null && parsedPrice > 0) {
          salePrice = parsedPrice;
        }
      }

      // Satış kaydı oluştur (stok düşme backend'de atomik yapılıyor)
      await salesProvider.addSale(
        productId: product.id,
        productName: product.name,
        quantity: quantity,
        unitPrice: salePrice,
        createdBy: authProvider.currentUser?.id ?? '',
        saleType: saleType,
        clientOpId: clientOpId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${quantity.toStringAsFixed(0)} ${product.unit} satıldı! Toplam: ₺${(quantity * salePrice).toStringAsFixed(2)}',
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
        // Listeyi yenile
        productProvider.loadProducts();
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
