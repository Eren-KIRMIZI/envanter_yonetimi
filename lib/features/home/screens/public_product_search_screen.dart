import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../shared/models/product_model.dart';
import '../../../shared/models/user_model.dart';
import '../../../features/products/providers/product_provider.dart';
import '../../../core/services/api_client.dart';
import '../../../core/theme/app_theme.dart';
import 'public_product_detail_screen.dart';

class PublicProductSearchScreen extends StatefulWidget {
  const PublicProductSearchScreen({super.key});

  @override
  State<PublicProductSearchScreen> createState() => _PublicProductSearchScreenState();
}

class _PublicProductSearchScreenState extends State<PublicProductSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<ProductModel> _filteredProducts = [];
  String _selectedCategory = 'Tümü';
  String? _selectedBusinessId;
  List<UserModel> _businesses = [];
  Map<String, String> _businessNames = {};

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Tümü', 'icon': Icons.apps, 'color': const Color(0xFF6366F1)},
    {'name': 'Nalburiye', 'icon': Icons.hardware, 'color': const Color(0xFF8B5CF6)},
    {'name': 'Boya', 'icon': Icons.format_paint, 'color': const Color(0xFFEC4899)},
    {'name': 'Elektrik', 'icon': Icons.electrical_services, 'color': const Color(0xFFF59E0B)},
    {'name': 'Tesisat', 'icon': Icons.plumbing, 'color': const Color(0xFF3B82F6)},
    {'name': 'Hırdavat', 'icon': Icons.build, 'color': const Color(0xFF10B981)},
    {'name': 'Bahçe', 'icon': Icons.yard, 'color': const Color(0xFF22C55E)},
    {'name': 'İnşaat', 'icon': Icons.construction, 'color': const Color(0xFFEF4444)},
    {'name': 'Otomotiv', 'icon': Icons.directions_car, 'color': const Color(0xFF0EA5E9)},
    {'name': 'Temizlik', 'icon': Icons.cleaning_services, 'color': const Color(0xFF14B8A6)},
    {'name': 'Diğer', 'icon': Icons.more_horiz, 'color': const Color(0xFF6B7280)},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false).loadProducts();
    });
    _searchController.addListener(_onSearchChanged);
    _loadBusinesses();
  }

  Future<void> _loadBusinesses() async {
    try {
      final data = await ApiClient.get('/public/businesses');
      final businesses = (data as List)
          .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) {
        setState(() {
          _businesses = businesses;
          _businessNames = {
            for (final b in businesses)
              b.id: (b.businessName ?? b.name),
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
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    List<ProductModel> products = productProvider.products;

    // İşletme filtresi
    if (_selectedBusinessId != null) {
      products = products
          .where((p) => p.createdBy == _selectedBusinessId)
          .toList();
    }

    // Kategori filtresi
    if (_selectedCategory != 'Tümü') {
      products = products.where((p) => p.category == _selectedCategory).toList();
    }

    // Arama filtresi
    if (_searchController.text.isNotEmpty) {
      products = productProvider.searchProducts(_searchController.text);
      if (_selectedCategory != 'Tümü') {
        products = products.where((p) => p.category == _selectedCategory).toList();
      }
      if (_selectedBusinessId != null) {
        products = products
            .where((p) => p.createdBy == _selectedBusinessId)
            .toList();
      }
    }

    setState(() {
      _filteredProducts = products;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Consumer<ProductProvider>(
        builder: (context, productProvider, child) {
          if (productProvider.isLoading && _filteredProducts.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (productProvider.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    productProvider.errorMessage!,
                    style: TextStyle(color: Colors.red[700]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          // İlk yüklemede tüm ürünleri göster
          if (_filteredProducts.isEmpty && _searchController.text.isEmpty) {
            _filteredProducts = _selectedCategory == 'Tümü'
                ? productProvider.products
                : productProvider.getProductsByCategory(_selectedCategory);
          }

          final screenWidth = MediaQuery.of(context).size.width;
          final isWeb = screenWidth > 600;
          
          return Column(
            children: [
              // Fixed Header - Search Bar
              Container(
                color: AppTheme.primaryColor,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Ürün adı, marka veya barkod ara...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              
              // Fixed Business Filter
              if (_businesses.isNotEmpty)
                Container(
                  color: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 4, horizontal: isWeb ? 16 : 8),
                  child: SizedBox(
                    height: 40,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _businesses.length + 1,
                      itemBuilder: (context, index) {
                        final isAll = index == 0;
                        final business = isAll ? null : _businesses[index - 1];
                        final selected = isAll
                            ? _selectedBusinessId == null
                            : _selectedBusinessId == business!.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            selected: selected,
                            label: Text(
                              isAll
                                  ? 'Tüm İşletmeler'
                                  : business!.businessName ?? business.name,
                            ),
                            avatar: Icon(
                              isAll ? Icons.apps : Icons.store,
                              size: 16,
                              color: selected ? Colors.white : AppTheme.primaryColor,
                            ),
                            selectedColor: AppTheme.primaryColor,
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : Colors.black87,
                              fontSize: 12,
                            ),
                            onSelected: (_) {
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
                ),

              // Fixed Category Filter
              Container(
                color: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 8, horizontal: isWeb ? 16 : 8),
                child: isWeb
                    ? Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _categories.map((category) {
                          final isSelected = category['name'] == _selectedCategory;
                          return FilterChip(
                            selected: isSelected,
                            label: Text(category['name'] as String),
                            avatar: Icon(
                              category['icon'] as IconData,
                              size: 16,
                              color: isSelected ? Colors.white : category['color'] as Color,
                            ),
                            selectedColor: category['color'] as Color,
                            checkmarkColor: Colors.white,
                            onSelected: (selected) {
                              setState(() {
                                _selectedCategory = category['name'] as String;
                                _filterProducts();
                              });
                            },
                          );
                        }).toList(),
                      )
                    : SizedBox(
                        height: 50,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _categories.length,
                          itemBuilder: (context, index) {
                            final category = _categories[index];
                            final isSelected = category['name'] == _selectedCategory;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                selected: isSelected,
                                label: Text(category['name'] as String),
                                avatar: Icon(
                                  category['icon'] as IconData,
                                  size: 18,
                                  color: isSelected ? Colors.white : category['color'] as Color,
                                ),
                                selectedColor: category['color'] as Color,
                                checkmarkColor: Colors.white,
                                onSelected: (selected) {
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
              ),
              
              // Scrollable Products Grid
              Expanded(
                child: _filteredProducts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'Ürün bulunamadı',
                              style: TextStyle(color: Colors.grey[600], fontSize: 16),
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

  Widget _buildProductCard(ProductModel product) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWeb = screenWidth > 600;
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: EdgeInsets.zero,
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
            // Product Image - Fixed height
            Container(
              height: isWeb ? 295 : 140,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                child: product.imageUrls.isNotEmpty
                    ? (kIsWeb
                        ? Image.network(
                            product.imageUrls.first,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Container(
                                color: Colors.grey[200],
                                child: Center(
                                  child: CircularProgressIndicator(
                                    value: loadingProgress.expectedTotalBytes != null
                                        ? loadingProgress.cumulativeBytesLoaded /
                                            loadingProgress.expectedTotalBytes!
                                        : null,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              debugPrint('Image error: $error');
                              return Container(
                                color: Colors.grey[200],
                                child: const Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
                              );
                            },
                          )
                        : CachedNetworkImage(
                            imageUrl: product.imageUrls.first,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            placeholder: (context, url) => Container(
                              color: Colors.grey[200],
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                            errorWidget: (context, url, error) {
                              debugPrint('Image error: $error');
                              return Container(
                                color: Colors.grey[200],
                                child: const Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
                              );
                            },
                          ))
                    : Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.image, size: 40, color: Colors.grey),
                      ),
              ),
            ),

            // Product Info
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(isWeb ? 6 : 8, isWeb ? 4 : 6, isWeb ? 6 : 8, isWeb ? 4 : 6),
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
                              color: Colors.grey[900],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: isWeb ? 3 : 3),
                          Text(
                            product.brand,
                            style: TextStyle(
                              fontSize: isWeb ? 11 : 11,
                              color: Colors.grey[700],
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
                                  color: AppTheme.primaryColor.withOpacity(0.7),
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    _businessNames[product.createdBy]!,
                                    style: TextStyle(
                                      fontSize: isWeb ? 10 : 10,
                                      color: AppTheme.primaryColor.withOpacity(0.8),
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
                                color: Colors.grey[600],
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
                            color: AppTheme.primaryColor.withOpacity(0.1),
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

