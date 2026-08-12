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

class _PublicProductSearchScreenState
    extends State<PublicProductSearchScreen> {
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
    {'name': 'Tümü', 'label': 'Tümü', 'icon': Icons.apps, 'color': const Color(0xFF6366F1)}, // Indigo/Purple color for Tümü
    ...AppConstants.categoryStyles.map((c) => {
      'name': c['name'],
      'label': c['name'],
      'icon': c['icon'],
      'color': c.containsKey('color') ? c['color'] : AppTheme.primaryColor,
    }),
  ];

  final ScrollController _scrollController = ScrollController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProducts());
    _searchController.addListener(() => setState(_filterProducts));
    _scrollController.addListener(() {
      if (_scrollController.hasClients) {
        final maxScroll = _scrollController.position.maxScrollExtent;
        final currentScroll = _scrollController.offset;
        if (maxScroll > 0) {
          final percentage = currentScroll / maxScroll;
          final page = (percentage * 4).round(); // Assuming 5 dots
          if (page != _currentPage && page >= 0 && page <= 4) {
            setState(() {
              _currentPage = page;
            });
          }
        }
      }
    });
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
          _errorMessage = AppErrors.message(e, fallback: 'Urunler yuklenemedi');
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
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _filterProducts() {
    List<ProductModel> products = _allProducts;
    if (_selectedBusinessId != null) {
      products = products.where((p) => p.createdBy == _selectedBusinessId).toList();
    }
    if (_selectedCategory != 'Tümü') {
      products = products.where((p) => p.category == _selectedCategory).toList();
    }
    if (_searchController.text.isNotEmpty) {
      final q = _searchController.text.toLowerCase().trim();
      final exact = <ProductModel>[], partial = <ProductModel>[];
      for (final p in products) {
        final n = p.name.toLowerCase(), br = p.brand.toLowerCase(),
            ca = p.category.toLowerCase(), ba = p.barcode.toLowerCase(),
            de = p.description.toLowerCase();
        if (n == q || br == q || ca == q || ba == q) {
          exact.add(p);
        } else if (n.contains(q) || br.contains(q) || ca.contains(q) ||
            ba.contains(q) || de.contains(q)) {
          partial.add(p);
        }
      }
      products = [...exact, ...partial];
    }
    _filteredProducts = products;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _filteredProducts.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
            const SizedBox(height: 16),
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () { setState(() { _isLoading = true; _errorMessage = null; }); _loadProducts(); },
              icon: const Icon(Icons.refresh),
              label: const Text('Tekrar Dene'),
            ),
          ]),
        ),
      );
    }

    final isWeb = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Arama Cubugu
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppTheme.radiusFull), // More rounded
                boxShadow: const [BoxShadow(color: Color(0x08000613), blurRadius: 12, offset: Offset(0, 3))],
              ),
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Icon(Icons.search, color: AppTheme.onSurfaceVariant, size: 24),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        hintText: 'Ürün adı, marka veya barkod ara...',
                        hintStyle: TextStyle(color: AppTheme.outline, fontSize: 15),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 16),
                        filled: false,
                      ),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close, size: 20, color: AppTheme.onSurfaceVariant),
                      onPressed: () { _searchController.clear(); setState(_filterProducts); },
                    ),
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.qr_code_scanner, color: AppTheme.primaryColor, size: 20),
                  ),
                ],
              ),
            ),
          ),

          // Isletme Filtreleri
          if (_businesses.isNotEmpty)
            SizedBox(
              height: 38,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _businesses.length + 1,
                itemBuilder: (context, i) {
                  final isAll = i == 0;
                  final business = isAll ? null : _businesses[i - 1];
                  final selected = isAll ? _selectedBusinessId == null : _selectedBusinessId == business!.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _Chip(
                      label: isAll ? 'Tüm İşletmeler' : business!.businessName ?? business.name,
                      icon: isAll ? Icons.apps : Icons.store,
                      color: AppTheme.primaryColor,
                      selected: selected,
                      onTap: () => setState(() {
                        _selectedBusinessId = isAll ? null : business!.id;
                        _filterProducts();
                      }),
                    ),
                  );
                },
              ),
            ),

          const SizedBox(height: 4),

          // Kategori Filtreleri
          SizedBox(
            height: 38,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, i) {
                final cat = _categories[i];
                final isSelected = (cat['name'] as String) == _selectedCategory;
                final color = cat['color'] as Color? ?? AppTheme.primaryColor;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _Chip(
                    label: cat['label'] as String,
                    icon: cat['icon'] as IconData,
                    color: color,
                    selected: isSelected,
                    onTap: () => setState(() {
                      _selectedCategory = cat['name'] as String;
                      _filterProducts();
                    }),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Carousel
          Expanded(
            child: _filteredProducts.isEmpty
                ? Center(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceContainerLowest, shape: BoxShape.circle,
                          border: Border.all(color: const Color(0x1AC4C6CF)),
                        ),
                        child: const Icon(Icons.search_off, size: 44, color: AppTheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 14),
                      const Text('Ürün bulunamadı',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.onSurfaceVariant)),
                      const SizedBox(height: 6),
                      const Text('Farklı bir arama terimi deneyin',
                          style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                    ]),
                  )
                : Column(
                    children: [
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 290),
                          child: Stack(
                          alignment: Alignment.center,
                          children: [
                            ListView.builder(
                              controller: _scrollController,
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: _filteredProducts.length,
                              itemBuilder: (ctx, i) => Padding(
                                padding: const EdgeInsets.only(right: 16),
                                child: SizedBox(
                                  width: isWeb ? 220 : 180,
                                  child: _ProductCard(
                                    product: _filteredProducts[i],
                                    businessName: _businessNames[_filteredProducts[i].createdBy]
                                  ),
                                ),
                              ),
                            ),
                            if (isWeb) ...[
                              Positioned(
                                left: 8,
                                child: _CarouselArrow(
                                  icon: Icons.chevron_left,
                                  onTap: () {
                                    _scrollController.animateTo(
                                      _scrollController.offset - 300,
                                      duration: const Duration(milliseconds: 300),
                                      curve: Curves.easeInOut,
                                    );
                                  },
                                ),
                              ),
                              Positioned(
                                right: 8,
                                child: _CarouselArrow(
                                  icon: Icons.chevron_right,
                                  onTap: () {
                                    _scrollController.animateTo(
                                      _scrollController.offset + 300,
                                      duration: const Duration(milliseconds: 300),
                                      curve: Curves.easeInOut,
                                    );
                                  },
                                ),
                              ),
                            ]
                          ],
                        ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final isActive = index == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 8,
                            width: isActive ? 8 : 8,
                            decoration: BoxDecoration(
                              color: isActive ? AppTheme.primaryColor : AppTheme.surfaceVariant,
                              shape: BoxShape.circle,
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _CarouselArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CarouselArrow({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: AppTheme.primaryColor, size: 24),
      ),
    );
  }
}

// --- Chip ---
class _Chip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.icon, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color : AppTheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          border: Border.all(
            color: selected ? color : AppTheme.outlineVariant.withValues(alpha: 0.6),
            width: 1.3,
          ),
          boxShadow: selected ? [BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 2))] : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: selected ? Colors.white : color),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : AppTheme.onSurfaceVariant,
            )),
          ],
        ),
      ),
    );
  }
}

// --- Product Card ---
class _ProductCard extends StatelessWidget {
  final ProductModel product;
  final String? businessName;
  const _ProductCard({required this.product, this.businessName});

  @override
  Widget build(BuildContext context) {
    final isLowStock = product.stock <= product.minStock;
    final isWeb = MediaQuery.of(context).size.width > 600;

    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => PublicProductDetailScreen(product: product))),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          boxShadow: const [
            BoxShadow(color: Color(0x0A000613), blurRadius: 16, offset: Offset(0, 4)),
            BoxShadow(color: Color(0x06000613), blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Gorsel
            Expanded(
              flex: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildImage(),
                  // Az stok rozeti
                  if (isLowStock)
                    Positioned(
                      top: 6, left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: AppTheme.errorColor, borderRadius: BorderRadius.circular(20)),
                        child: const Text('Az Stok', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  // Favori
                  Positioned(
                    top: 4, right: 4,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.9),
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
                padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Isim
                    Text(product.name,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: isWeb ? 13 : 12.5, color: AppTheme.textPrimary, height: 1.2),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    // Marka
                    Text(product.brand,
                      style: const TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                    // Magaza rozeti
                    if (businessName != null) ...[
                      const SizedBox(height: 4),
                      Row(children: [
                        Container(
                          width: 14, height: 14,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Icon(Icons.store, size: 9, color: Colors.white),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(businessName!,
                            style: TextStyle(fontSize: 11, color: AppTheme.primaryColor, fontWeight: FontWeight.w600),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ]),
                    ],
                    // Aciklama
                    if (product.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(product.description,
                        style: const TextStyle(fontSize: 10, color: AppTheme.onSurfaceVariant),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                    const Spacer(),
                    // Fiyat + Stok
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text('${product.price.toStringAsFixed(2)} ₺',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                            overflow: TextOverflow.ellipsis),
                        ),
                        Text('${product.stock.toStringAsFixed(0)} ${product.unit}',
                            style: TextStyle(
                              color: isLowStock ? AppTheme.errorColor : AppTheme.primaryColor,
                              fontSize: 12, fontWeight: FontWeight.w600)),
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

  Widget _buildImage() {
    if (product.imageUrls.isEmpty) {
      return Container(
        color: AppTheme.surfaceContainerLow,
        child: const Icon(Icons.image, size: 36, color: AppTheme.outline),
      );
    }
    if (kIsWeb) {
      return Image.network(
        product.imageUrls.first, fit: BoxFit.cover,
        loadingBuilder: (_, child, p) => p == null ? child
            : Container(color: AppTheme.surfaceContainerLow, child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
        errorBuilder: (_, __, ___) => Container(
          color: AppTheme.surfaceContainerLow,
          child: const Icon(Icons.image_not_supported, size: 36, color: AppTheme.outline)),
      );
    }
    return CachedNetworkImage(
      imageUrl: product.imageUrls.first, fit: BoxFit.cover,
      placeholder: (_, __) => Container(color: AppTheme.surfaceContainerLow, child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
      errorWidget: (_, __, ___) => Container(
        color: AppTheme.surfaceContainerLow,
        child: const Icon(Icons.image_not_supported, size: 36, color: AppTheme.outline)),
    );
  }
}
