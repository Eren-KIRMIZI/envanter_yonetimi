import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import '../../../core/services/offline_queue_service.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/models/product_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/errors/app_exception.dart';
import '../providers/product_provider.dart';
import '../providers/sales_provider.dart';
import '../providers/favorites_provider.dart';
import 'edit_product_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductModel product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _currentImageIndex = 0;
  Map<String, Map<String, dynamic>>? _salesStats;
  bool _loadingSales = true;
  List<dynamic> _movements = [];
  bool _loadingMovements = true;

  @override
  void initState() {
    super.initState();
    _loadSalesStats();
    _loadMovements();
  }

  Future<void> _loadMovements() async {
    try {
      final movements = await context.read<ProductProvider>().getMovements(
        widget.product.id,
      );
      if (mounted) {
        setState(() {
          _movements = movements;
          _loadingMovements = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingMovements = false);
      }
    }
  }

  Future<void> _loadSalesStats() async {
    try {
      final salesProvider = context.read<SalesProvider>();
      final stats = await salesProvider.getAllSalesStats(widget.product.id);
      if (mounted) {
        setState(() {
          _salesStats = stats;
          _loadingSales = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingSales = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final isLowStock = product.stock <= product.minStock;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomScrollView(
        slivers: [
          // Image AppBar
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: AppTheme.primaryColor,
            leading: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            actions: [
              Consumer<FavoritesProvider>(
                builder: (context, favoritesProvider, child) {
                  final isFav = favoritesProvider.isFavorite(widget.product.id);
                  return Container(
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border,
                        color: isFav ? Colors.redAccent : Colors.white,
                      ),
                      onPressed: () async {
                        try {
                          await favoritesProvider.toggleFavorite(
                            widget.product.id,
                          );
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
                    ),
                  );
                },
              ),
              Consumer<AuthProvider>(
                builder: (context, authProvider, child) {
                  if (!authProvider.isAdmin) return const SizedBox.shrink();
                  return Container(
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      onSelected: (value) => _handleMenuAction(value),
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, color: AppTheme.primaryColor),
                              SizedBox(width: 8),
                              Text('Düzenle'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Sil', style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _buildImageCarousel(product),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Column(
              children: [
                // Product Info Card
                _buildProductInfoCard(product, isLowStock),

                const SizedBox(height: 16),

                // Stock Card
                _buildStockCard(product, isLowStock),

                const SizedBox(height: 16),

                // Stock Movements
                _buildMovementsCard(),

                const SizedBox(height: 16),

                // Sales Statistics
                _buildSalesStatsCard(),

                const SizedBox(height: 16),

                // Description
                if (product.description.isNotEmpty)
                  _buildDescriptionCard(product),

                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
      // Bottom Action Bar
      bottomNavigationBar: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          if (!authProvider.isAdmin) return const SizedBox.shrink();
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainerLowest,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showStockUpdateDialog(context),
                      icon: const Icon(Icons.inventory),
                      label: const Text('Stok Güncelle'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showAddSaleDialog(context),
                      icon: const Icon(Icons.shopping_cart),
                      label: const Text('Satış Ekle'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildImageCarousel(ProductModel product) {
    if (product.imageUrls.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primaryColor,
              AppTheme.primaryColor.withValues(alpha: 0.7),
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _getCategoryIcon(product.category),
                size: 80,
                color: Colors.white.withValues(alpha: 0.8),
              ),
              const SizedBox(height: 8),
              Text(
                product.category,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        PageView.builder(
          itemCount: product.imageUrls.length,
          onPageChanged: (index) {
            setState(() => _currentImageIndex = index);
          },
          itemBuilder: (context, index) {
            return Container(
              color: Colors.grey[100],
              child: kIsWeb
                  ? Image.network(
                      product.imageUrls[index],
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          color: Colors.grey[200],
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.broken_image, size: 60),
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: product.imageUrls[index],
                      fit: BoxFit.contain,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[200],
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.broken_image, size: 60),
                      ),
                    ),
            );
          },
        ),
        // Image Indicator
        if (product.imageUrls.length > 1)
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(product.imageUrls.length, (index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentImageIndex == index ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentImageIndex == index
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
        // Image Count Badge
        Positioned(
          bottom: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_currentImageIndex + 1}/${product.imageUrls.length}',
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppTheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.1)),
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
    );
  }

  Widget _buildProductInfoCard(ProductModel product, bool isLowStock) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              product.category,
              style: const TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Product Name
          Text(
            product.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),

          if (product.brand.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              product.brand,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],

          const SizedBox(height: 16),

          // Price & Profit
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF10B981), Color(0xFF059669)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.attach_money, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Satış Fiyatı',
                    style: TextStyle(color: Colors.grey),
                  ),
                  Text(
                    '₺${product.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF10B981),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              if (product.purchasePrice > 0) _buildProfitBadge(product),
            ],
          ),

          if (product.purchasePrice > 0) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildPriceDetail(
                    'Alış Fiyatı',
                    '₺${product.purchasePrice.toStringAsFixed(2)}',
                    const Color(0xFF8B5CF6),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildPriceDetail(
                    'Birim Kâr',
                    '₺${(product.price - product.purchasePrice).toStringAsFixed(2)}',
                    const Color(0xFF10B981),
                  ),
                ),
              ],
            ),
          ],

          const Divider(height: 32),

          // Barcode
          if (product.barcode.isNotEmpty)
            _buildInfoRow(Icons.qr_code, 'Barkod', product.barcode),

          // SKU
          if (product.sku.isNotEmpty)
            _buildInfoRow(Icons.tag, 'SKU', product.sku),

          // Last Updated
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Icon(Icons.update, size: 20, color: Colors.grey[600]),
                const SizedBox(width: 12),
                Text(
                  'Son Güncelleme: ',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                Expanded(
                  child: Text(
                    DateFormat('dd.MM.yyyy HH:mm').format(product.updatedAt),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfitBadge(ProductModel product) {
    final profit = product.price - product.purchasePrice;
    final margin = product.price > 0 ? (profit / product.price * 100) : 0.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: margin >= 20 ? AppTheme.successColor : AppTheme.warningColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Kâr %${margin.toStringAsFixed(0)}',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildPriceDetail(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Text('$label: ', style: TextStyle(color: Colors.grey[600])),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('$label kopyalandı')));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStockCard(ProductModel product, bool isLowStock) {
    final gradientColors = isLowStock
        ? [AppTheme.errorColor, const Color(0xFF93000A)]
        : [AppTheme.navyColor, const Color(0xFF001D47)];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isLowStock ? Icons.warning : Icons.inventory_2,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLowStock ? 'Düşük Stok!' : 'Stok Durumu',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${product.stock.toStringAsFixed(0)} ${product.unit}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Min. Stok',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 12,
                ),
              ),
              Text(
                '${product.minStock.toStringAsFixed(0)} ${product.unit}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMovementsCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.swap_vert, color: Color(0xFF3B82F6)),
              ),
              const SizedBox(width: 12),
              const Text(
                'Stok Hareketleri',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_loadingMovements)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_movements.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'Henüz stok hareketi yok',
                  style: TextStyle(color: Colors.grey[500]),
                ),
              ),
            )
          else
            ..._movements.take(10).map(_buildMovementItem),
        ],
      ),
    );
  }

  Widget _buildMovementItem(dynamic movement) {
    final m = (movement as Map).cast<String, dynamic>();
    final date = m['date'] != null
        ? DateTime.tryParse(m['date'].toString())
        : null;
    final type = (m['type'] ?? 'manual_update').toString();
    final quantity = (m['quantity'] ?? 0).toDouble();
    final reason = (m['reason'] ?? '').toString();
    final isIn = quantity >= 0;

    final typeLabel = switch (type) {
      'sale' => 'Satış',
      'purchase' => 'Alış',
      'sale_return' => 'Satış İadesi',
      'purchase_return' => 'Alış İadesi',
      _ => 'Stok Güncelleme',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (isIn ? AppTheme.successColor : AppTheme.errorColor)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isIn ? Icons.add : Icons.remove,
              color: isIn ? AppTheme.successColor : AppTheme.errorColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  typeLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (reason.isNotEmpty)
                  Text(
                    reason,
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIn ? '+' : ''}${quantity.toStringAsFixed(0)} adet',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isIn ? AppTheme.successColor : AppTheme.errorColor,
                ),
              ),
              if (date != null)
                Text(
                  DateFormat('dd.MM HH:mm').format(date.toLocal()),
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSalesStatsCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.analytics, color: Color(0xFF8B5CF6)),
              ),
              const SizedBox(width: 12),
              const Text(
                'Satış İstatistikleri',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (_loadingSales)
            const Center(child: CircularProgressIndicator())
          else if (_salesStats == null)
            const Center(child: Text('Satış verisi bulunamadı'))
          else
            Row(
              children: [
                _buildStatItem(
                  'Haftalık',
                  _salesStats!['weekly']!['quantity']?.toStringAsFixed(0) ??
                      '0',
                  _salesStats!['weekly']!['amount']?.toStringAsFixed(0) ?? '0',
                  _salesStats!['weekly']!['profit']?.toStringAsFixed(0) ?? '0',
                  const Color(0xFF10B981),
                ),
                _buildStatItem(
                  'Aylık',
                  _salesStats!['monthly']!['quantity']?.toStringAsFixed(0) ??
                      '0',
                  _salesStats!['monthly']!['amount']?.toStringAsFixed(0) ?? '0',
                  _salesStats!['monthly']!['profit']?.toStringAsFixed(0) ?? '0',
                  const Color(0xFF3B82F6),
                ),
                _buildStatItem(
                  'Yıllık',
                  _salesStats!['yearly']!['quantity']?.toStringAsFixed(0) ??
                      '0',
                  _salesStats!['yearly']!['amount']?.toStringAsFixed(0) ?? '0',
                  _salesStats!['yearly']!['profit']?.toStringAsFixed(0) ?? '0',
                  const Color(0xFF8B5CF6),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String quantity,
    String amount,
    String profit,
    Color color,
  ) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              quantity,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            Text(
              'adet',
              style: TextStyle(
                color: color.withValues(alpha: 0.7),
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '₺$amount',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
            ),
            Text(
              'Kâr: ₺$profit',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDescriptionCard(ProductModel product) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.description, color: Colors.grey[600]),
              const SizedBox(width: 8),
              const Text(
                'Açıklama',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            product.description,
            style: TextStyle(color: Colors.grey[700], height: 1.5),
          ),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Boya':
        return Icons.format_paint;
      case 'Elektrik':
        return Icons.electrical_services;
      case 'Tesisat':
        return Icons.plumbing;
      case 'Hırdavat':
        return Icons.hardware;
      case 'Bahçe':
        return Icons.yard;
      case 'İnşaat':
        return Icons.construction;
      case 'Otomotiv':
        return Icons.directions_car;
      case 'Temizlik':
        return Icons.cleaning_services;
      default:
        return Icons.inventory_2;
    }
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'edit':
        _editProduct();
        break;
      case 'delete':
        _confirmDelete();
        break;
    }
  }

  void _editProduct() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditProductScreen(product: widget.product),
      ),
    );
    if (result == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.delete, color: Colors.red),
            ),
            const SizedBox(width: 12),
            const Text('Ürünü Sil'),
          ],
        ),
        content: Text(
          '${widget.product.name} ürününü silmek istediğinizden emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _deleteProduct();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteProduct() async {
    try {
      await context.read<ProductProvider>().deleteProduct(widget.product.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ürün silindi'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context, true);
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

  void _showStockUpdateDialog(BuildContext context) {
    final controller = TextEditingController();
    String operation = 'add';

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Stok Güncelle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Current Stock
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
                      '${widget.product.stock.toStringAsFixed(0)} ${widget.product.unit}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Operation Toggle
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setDialogState(() => operation = 'add'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: operation == 'add'
                              ? AppTheme.successColor
                              : Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add,
                              color: operation == 'add'
                                  ? Colors.white
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Ekle',
                              style: TextStyle(
                                color: operation == 'add'
                                    ? Colors.white
                                    : Colors.grey,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setDialogState(() => operation = 'remove'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: operation == 'remove'
                              ? AppTheme.errorColor
                              : Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.remove,
                              color: operation == 'remove'
                                  ? Colors.white
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Çıkar',
                              style: TextStyle(
                                color: operation == 'remove'
                                    ? Colors.white
                                    : Colors.grey,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Amount Input
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Miktar',
                  suffixText: widget.product.unit,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () =>
                  _updateStock(dialogContext, controller.text, operation),
              child: const Text('Güncelle'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateStock(
    BuildContext dialogContext,
    String amountStr,
    String operation,
  ) async {
    final amount = double.tryParse(amountStr);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Geçerli bir miktar girin')));
      return;
    }

    Navigator.pop(dialogContext);

    try {
      final newStock = operation == 'add'
          ? widget.product.stock + amount
          : widget.product.stock - amount;

      if (newStock < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Stok negatif olamaz'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        return;
      }

      await context.read<ProductProvider>().updateStock(
        widget.product.id,
        newStock,
        'Stok Güncelleme',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Stok güncellendi'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context, true);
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

  void _showAddSaleDialog(BuildContext context) {
    final quantityController = TextEditingController(text: '1');
    final priceController = TextEditingController(
      text: widget.product.price.toStringAsFixed(2),
    );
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
              child: const Icon(
                Icons.shopping_cart,
                color: AppTheme.successColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Hızlı Satış', style: TextStyle(fontSize: 18)),
                  Text(
                    widget.product.name,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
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
                    '${widget.product.stock.toStringAsFixed(0)} ${widget.product.unit}',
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
                suffixText: widget.product.unit,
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
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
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
          ],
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
                    _addSale(
                      dialogContext,
                      quantityController.text,
                      priceController.text,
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

  Future<void> _addSale(
    BuildContext dialogContext,
    String quantityStr,
    String priceStr,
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

    if (quantity > widget.product.stock) {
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
      final authProvider = context.read<AuthProvider>();
      final salesProvider = context.read<SalesProvider>();

      // Fiyat belirleme - boşsa normal fiyat
      double salePrice = widget.product.price;
      if (priceStr.isNotEmpty) {
        final parsedPrice = double.tryParse(priceStr.replaceAll(',', '.'));
        if (parsedPrice != null && parsedPrice > 0) {
          salePrice = parsedPrice;
        }
      }

      // Satış kaydı oluştur (stok düşme backend'de atomik yapılıyor)
      await salesProvider.addSale(
        productId: widget.product.id,
        productName: widget.product.name,
        quantity: quantity,
        unitPrice: salePrice,
        createdBy: authProvider.currentUser?.id ?? '',
        saleType: 'cash',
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
                    '${quantity.toStringAsFixed(0)} ${widget.product.unit} satıldı! Toplam: ₺${(quantity * salePrice).toStringAsFixed(2)}',
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
        // Satış istatistiklerini ve stok hareketlerini yenile
        await _loadSalesStats();
        await _loadMovements();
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
