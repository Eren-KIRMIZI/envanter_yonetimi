import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../core/constants/app_constants.dart';
import '../../../shared/models/user_model.dart';
import '../../../shared/models/product_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/errors/app_exception.dart';
import '../services/public_service.dart';
import '../../appointments/screens/book_appointment_screen.dart';
import 'public_product_detail_screen.dart';

class PublicBusinessScreen extends StatefulWidget {
  final UserModel business;

  const PublicBusinessScreen({super.key, required this.business});

  @override
  State<PublicBusinessScreen> createState() => _PublicBusinessScreenState();
}

class _PublicBusinessScreenState extends State<PublicBusinessScreen> {
  List<ProductModel> _products = [];
  List<ProductModel> _filteredProducts = [];
  bool _isLoading = true;
  String? _error;
  String _selectedCategory = 'Tümü';
  final TextEditingController _searchController = TextEditingController();

  UserModel get business => widget.business;

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _searchController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await PublicService.fetchBusinessProducts(business.id);
      if (mounted) {
        setState(() {
          _products = products;
          _filteredProducts = products;
          _isLoading = false;
        });
        _applyFilters();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = AppErrors.message(e, fallback: 'Ürünler yüklenemedi');
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilters() {
    final q = _searchController.text.trim().toLowerCase();
    setState(() {
      _filteredProducts = _products.where((p) {
        final matchesCategory =
            _selectedCategory == 'Tümü' || p.category == _selectedCategory;
        final matchesQuery =
            q.isEmpty ||
            p.name.toLowerCase().contains(q) ||
            p.brand.toLowerCase().contains(q) ||
            p.barcode.toLowerCase().contains(q);
        return matchesCategory && matchesQuery;
      }).toList();
    });
  }

  Future<void> _launchEmail() async {
    final uri = Uri.parse('mailto:${business.email}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: kIsWeb
            ? LaunchMode.externalApplication
            : LaunchMode.platformDefault,
      );
    }
  }

  Future<void> _launchPhone() async {
    final uri = Uri.parse('tel:${business.phone}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: kIsWeb
            ? LaunchMode.externalApplication
            : LaunchMode.platformDefault,
      );
    }
  }

  void _bookAppointment() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            BookAppointmentScreen(preselectedBusinessId: business.id),
      ),
    );
  }

  Future<void> _shareOnWhatsApp() async {
    final url = AppConstants.storefrontUrl(business.id);
    final text = Uri.encodeComponent(
      '${business.businessName ?? business.name} vitrinini görüntüle: $url',
    );
    final uri = Uri.parse('https://wa.me/?text=$text');
    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: kIsWeb
            ? LaunchMode.externalApplication
            : LaunchMode.platformDefault,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWeb = MediaQuery.of(context).size.width > 600;
    final categories = business.categories.isEmpty
        ? const <String>['Tümü']
        : <String>['Tümü', ...business.categories];

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('İşletme'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: "WhatsApp'ta Paylaş",
            icon: const Icon(Icons.share),
            onPressed: _shareOnWhatsApp,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildHeader(),
          Container(
            color: Colors.white,
            padding: EdgeInsets.symmetric(
              vertical: 8,
              horizontal: isWeb ? 16 : 8,
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Ürün adı, marka veya barkod ara...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppTheme.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                isDense: true,
              ),
            ),
          ),
          if (business.categories.isNotEmpty)
            Container(
              color: Colors.white,
              padding: EdgeInsets.symmetric(
                vertical: 8,
                horizontal: isWeb ? 16 : 8,
              ),
              child: isWeb
                  ? Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories
                          .map(
                            (c) => FilterChip(
                              selected: _selectedCategory == c,
                              label: Text(c),
                              selectedColor: AppTheme.primaryColor,
                              checkmarkColor: Colors.white,
                              labelStyle: TextStyle(
                                color: _selectedCategory == c
                                    ? Colors.white
                                    : Colors.black87,
                              ),
                              onSelected: (_) {
                                _selectedCategory = c;
                                _applyFilters();
                              },
                            ),
                          )
                          .toList(),
                    )
                  : SizedBox(
                      height: 46,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        itemBuilder: (context, index) {
                          final c = categories[index];
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              selected: _selectedCategory == c,
                              label: Text(c),
                              selectedColor: AppTheme.primaryColor,
                              checkmarkColor: Colors.white,
                              labelStyle: TextStyle(
                                color: _selectedCategory == c
                                    ? Colors.white
                                    : Colors.black87,
                              ),
                              onSelected: (_) {
                                _selectedCategory = c;
                                _applyFilters();
                              },
                            ),
                          );
                        },
                      ),
                    ),
            ),
          Expanded(child: _buildProductsSection(isWeb)),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final isWeb = MediaQuery.of(context).size.width > 600;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isWeb ? 24 : 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryColor, const Color(0xFF0F172A)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.store, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      business.businessName ?? business.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      business.name,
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
          const SizedBox(height: 14),
          Row(
            children: [
              _buildHeaderChip(Icons.inventory_2, '${_products.length} Ürün'),
              if (business.phone != null && business.phone!.isNotEmpty) ...[
                const SizedBox(width: 8),
                _buildHeaderChip(Icons.phone, '${business.phone}'),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _bookAppointment,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: const Text('Randevu Al'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (business.phone != null && business.phone!.isNotEmpty) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _launchPhone,
                    icon: const Icon(Icons.call, size: 18),
                    label: const Text('Ara'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _launchEmail,
                  icon: const Icon(Icons.email, size: 18),
                  label: const Text('E-posta'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildProductsSection(bool isWeb) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              'Ürünler yüklenemedi: $_error',
              style: TextStyle(color: Colors.red[700]),
            ),
          ],
        ),
      );
    }
    if (_filteredProducts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: AppTheme.outline),
            const SizedBox(height: 16),
            Text(
              'Ürün bulunamadı',
              style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.all(isWeb ? 16 : 8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWeb ? 6 : 2,
        childAspectRatio: isWeb ? 0.62 : 0.63,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _filteredProducts.length,
      itemBuilder: (context, index) {
        return _buildProductCard(_filteredProducts[index], isWeb);
      },
    );
  }

  Widget _buildProductCard(ProductModel product, bool isWeb) {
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: isWeb ? 180 : 130,
              color: AppTheme.surfaceContainerLow,
              child: product.imageUrls.isNotEmpty
                  ? Image.network(
                      product.imageUrls.first,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppTheme.surfaceVariant,
                        child: const Icon(
                          Icons.image,
                          size: 40,
                          color: AppTheme.outline,
                        ),
                      ),
                    )
                  : Container(
                      color: AppTheme.surfaceVariant,
                      child: const Icon(
                        Icons.image,
                        size: 40,
                        color: AppTheme.outline,
                      ),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(isWeb ? 8 : 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: isWeb ? 13 : 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      product.brand,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Text(
                      '${product.price.toStringAsFixed(2)} ₺',
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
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
