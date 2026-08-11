import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../shared/models/product_model.dart';
import '../../../shared/models/user_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../services/public_service.dart';
import 'public_product_detail_screen.dart';

class PublicProductSearchScreen extends StatefulWidget {
  const PublicProductSearchScreen({super.key});

  @override
  State<PublicProductSearchScreen> createState() =>
      _PublicProductSearchScreenState();
}

class _PublicProductSearchScreenState extends State<PublicProductSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<ProductModel> _allProducts = [];
  List<ProductModel> _filteredProducts = [];
  String _selectedCategory = 'Tümü';
  String? _selectedBusinessId;
  List<UserModel> _businesses = [];
  Map<String, String> _businessNames = {};
  bool _isLoading = true;
  String? _errorMessage;

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Tümü', 'icon': Icons.apps, 'color': const Color(0xFF6366F1)},
    ...AppConstants.categoryStyles,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProducts();
    });
    _searchController.addListener(_onSearchChanged);
    _loadBusinesses();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await PublicService.fetchAllProducts();
      if (mounted) {
        setState(() {
          _allProducts = products;
          _filteredProducts = products;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = AppErrors.message(e, fallback: 'Ürünler yüklenemedi');
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadBusinesses() async {
    try {
      final businesses = await PublicService.fetchBusinesses();
      if (mounted) {
        setState(() {
          _businesses = businesses;
          _businessNames = {
            for (final b in businesses) b.id: (b.businessName ?? b.name),
          };
        });
      }
    } catch (e) {
      // İşletme listesi yüklenemezse sessizce geç — ürünler yine gösterilir
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _filterProducts();
    });
  }

  void _filterProducts() {
    List<ProductModel> products = _allProducts;

    // İşletme filtresi
    if (_selectedBusinessId != null) {
      products = products
          .where((p) => p.createdBy == _selectedBusinessId)
          .toList();
    }

    // Kategori filtresi
    if (_selectedCategory != 'Tümü') {
      products = products
          .where((p) => p.category == _selectedCategory)
          .toList();
    }

    // Arama filtresi (tam eşleşme öncelikli)
    if (_searchController.text.isNotEmpty) {
      final q = _searchController.text.toLowerCase().trim();
      final exactMatches = <ProductModel>[];
      final partialMatches = <ProductModel>[];
      for (final product in products) {
        final name = product.name.toLowerCase();
        final brand = product.brand.toLowerCase();
        final category = product.category.toLowerCase();
        final barcode = product.barcode.toLowerCase();
        final description = product.description.toLowerCase();

        if (name == q || brand == q || category == q || barcode == q) {
          exactMatches.add(product);
          continue;
        }
        if (name.contains(q) ||
            brand.contains(q) ||
            category.contains(q) ||
            barcode.contains(q) ||
            description.contains(q)) {
          partialMatches.add(product);
        }
      }
      products = [...exactMatches, ...partialMatches];
    }

    setState(() {
      _filteredProducts = products;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Builder(
        builder: (context) {
          if (_isLoading && _filteredProducts.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage!,
                    style: TextStyle(color: Colors.red[700]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final screenWidth = MediaQuery.of(context).size.width;
          final isWeb = screenWidth > 600;

          return Column(
            children: [
              // Search Bar
              Container(
                margin: const EdgeInsets.fromLTRB(
                  AppTheme.gutter,
                  AppTheme.sm,
                  AppTheme.gutter,
                  AppTheme.sm,
                ),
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
                    hintStyle: const TextStyle(
                      color: AppTheme.outline,
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppTheme.onSurfaceVariant,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),

              // Business Filter
              if (_businesses.isNotEmpty)
                SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.gutter,
                    ),
                    itemCount: _businesses.length + 1,
                    itemBuilder: (context, index) {
                      final isAll = index == 0;
                      final business = isAll ? null : _businesses[index - 1];
                      final selected = isAll
                          ? _selectedBusinessId == null
                          : _selectedBusinessId == business!.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: AppTheme.base),
                        child: _buildFilterChip(
                          label: isAll
                              ? 'Tüm İşletmeler'
                              : business!.businessName ?? business.name,
                          icon: isAll ? Icons.apps : Icons.store,
                          selected: selected,
                          onTap: () {
                            setState(() {
                              _selectedBusinessId = isAll ? null : business!.id;
                              _filterProducts();
                            });
                          },
                        ),
                      );
                    },
                  ),
                ),

              // Category Filter
              SizedBox(
                height: 44,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.gutter,
                    vertical: 4,
                  ),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    final isSelected = category['name'] == _selectedCategory;
                    return Padding(
                      padding: const EdgeInsets.only(right: AppTheme.base),
                      child: _buildFilterChip(
                        label: category['name'] as String,
                        icon: category['icon'] as IconData,
                        color: category['color'] as Color,
                        selected: isSelected,
                        onTap: () {
                          setState(() {
                            _selectedCategory = category['name'] as String;
                            _filterProducts();
                          });
                        },
                      ),
                    );
                  },
                ),
              ),

              // Scrollable Products Grid
              Expanded(
                child: _filteredProducts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 64,
                              color: AppTheme.outline,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Ürün bulunamadı',
                              style: TextStyle(
                                color: AppTheme.onSurfaceVariant,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: EdgeInsets.all(isWeb ? 16 : 8),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isWeb ? 7 : 2,
                          childAspectRatio: isWeb ? 0.585 : 0.63,
                          crossAxisSpacing: isWeb ? 8 : 8,
                          mainAxisSpacing: isWeb ? 8 : 8,
                        ),
                        itemCount: _filteredProducts.length,
                        itemBuilder: (context, index) {
                          final product = _filteredProducts[index];
                          return _buildProductCard(product);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
    Color? color,
  }) {
    final accent = color ?? AppTheme.primaryColor;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.gutter,
          vertical: AppTheme.base,
        ),
        decoration: BoxDecoration(
          color: selected ? accent : AppTheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          border: Border.all(
            color: selected ? accent : AppTheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: selected ? Colors.white : accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? Colors.white : AppTheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(ProductModel product) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWeb = screenWidth > 600;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.outlineVariant.withValues(alpha: 0.2),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000613),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
          BoxShadow(
            color: Color(0x14000613),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PublicProductDetailScreen(product: product),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Product Image - Flex height
            Expanded(
              flex: 3,
              child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerLow,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                child: product.imageUrls.isNotEmpty
                    ? (kIsWeb
                          ? Image.network(
                              product.imageUrls.first,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Container(
                                      color: AppTheme.surfaceVariant,
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          value:
                                              loadingProgress
                                                      .expectedTotalBytes !=
                                                  null
                                              ? loadingProgress
                                                        .cumulativeBytesLoaded /
                                                    loadingProgress
                                                        .expectedTotalBytes!
                                              : null,
                                        ),
                                      ),
                                    );
                                  },
                              errorBuilder: (context, error, stackTrace) {
                                debugPrint('Image error: $error');
                                return Container(
                                  color: AppTheme.surfaceVariant,
                                  child: const Icon(
                                    Icons.image_not_supported,
                                    size: 40,
                                    color: AppTheme.outline,
                                  ),
                                );
                              },
                            )
                          : CachedNetworkImage(
                              imageUrl: product.imageUrls.first,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              placeholder: (context, url) => Container(
                                color: AppTheme.surfaceVariant,
                                child: const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                              errorWidget: (context, url, error) {
                                debugPrint('Image error: $error');
                                return Container(
                                  color: AppTheme.surfaceVariant,
                                  child: const Icon(
                                    Icons.image_not_supported,
                                    size: 40,
                                    color: AppTheme.outline,
                                  ),
                                );
                              },
                            ))
                    : Container(
                        color: AppTheme.surfaceVariant,
                        child: const Icon(
                          Icons.image,
                          size: 40,
                          color: AppTheme.outline,
                        ),
                      ),
              ),
              ),
            ),

            // Product Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isWeb ? 6 : 8,
                  isWeb ? 4 : 6,
                  isWeb ? 6 : 8,
                  isWeb ? 4 : 6,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            product.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: isWeb ? 14 : 13,
                              color: AppTheme.textPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: isWeb ? 3 : 3),
                          Text(
                            product.brand,
                            style: TextStyle(
                              fontSize: isWeb ? 11 : 11,
                              color: AppTheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (_businessNames[product.createdBy] != null) ...[
                            SizedBox(height: isWeb ? 2 : 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.store,
                                  size: 10,
                                  color: AppTheme.primaryColor.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    _businessNames[product.createdBy]!,
                                    style: TextStyle(
                                      fontSize: isWeb ? 10 : 10,
                                      color: AppTheme.primaryColor.withValues(
                                        alpha: 0.8,
                                      ),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (product.description.isNotEmpty) ...[
                            SizedBox(height: isWeb ? 2 : 2),
                            Text(
                              product.description,
                              style: TextStyle(
                                fontSize: isWeb ? 10 : 10,
                                color: AppTheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(height: isWeb ? 4 : 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            '${product.price.toStringAsFixed(2)} ₺',
                            style: TextStyle(
                              fontSize: isWeb ? 14 : 15,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isWeb ? 5 : 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${product.stock.toStringAsFixed(0)} ${product.unit}',
                            style: TextStyle(
                              color: AppTheme.primaryColor,
                              fontSize: isWeb ? 10 : 10,
                              fontWeight: FontWeight.w600,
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
  }
}
