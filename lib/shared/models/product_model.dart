import '../../core/services/api_client.dart';

class ProductModel {
  final String id;
  final String name;
  final String brand;
  final String barcode;
  final String sku;
  final String description;
  final double price;
  final double purchasePrice;
  final String unit; // adet, kg, litre, metre, m², m³
  final double stock; // Mevcut stok miktarı
  final double minStock; // Minimum stok uyarı seviyesi
  final List<String> imageUrls;
  final String category;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy;
  final bool isActive;
  final Map<String, dynamic>? metadata;

  ProductModel({
    required this.id,
    required this.name,
    required this.brand,
    required this.barcode,
    required this.sku,
    required this.description,
    required this.price,
    this.purchasePrice = 0.0,
    required this.unit,
    required this.stock,
    required this.minStock,
    this.imageUrls = const [],
    this.category = 'Nalburiye',
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
    this.isActive = true,
    this.metadata,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: (json['id'] ?? '').toString(),
      name: json['name'] ?? '',
      brand: json['brand'] ?? '',
      barcode: json['barcode'] ?? '',
      sku: json['sku'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0.0).toDouble(),
      purchasePrice: (json['purchasePrice'] ?? 0.0).toDouble(),
      unit: json['unit'] ?? 'adet',
      stock: (json['stock'] ?? 0.0).toDouble(),
      minStock: (json['minStock'] ?? 5.0).toDouble(),
      imageUrls: (json['imageUrls'] as List? ?? [])
          .map((u) => ApiClient.resolveUrl(u.toString()))
          .toList(),
      category: json['category'] ?? 'Nalburiye',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'].toString())
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'].toString())
          : DateTime.now(),
      createdBy: (json['createdBy'] ?? '').toString(),
      isActive: json['isActive'] ?? true,
      metadata: json['metadata'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'brand': brand,
      'barcode': barcode,
      'sku': sku,
      'description': description,
      'price': price,
      'purchasePrice': purchasePrice,
      'unit': unit,
      'stock': stock,
      'minStock': minStock,
      'imageUrls': imageUrls,
      'category': category,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'createdBy': createdBy,
      'isActive': isActive,
      'metadata': metadata,
    };
  }

  ProductModel copyWith({
    String? id,
    String? name,
    String? brand,
    String? barcode,
    String? sku,
    String? description,
    double? price,
    double? purchasePrice,
    String? unit,
    double? stock,
    double? minStock,
    List<String>? imageUrls,
    String? category,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    bool? isActive,
    Map<String, dynamic>? metadata,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      barcode: barcode ?? this.barcode,
      sku: sku ?? this.sku,
      description: description ?? this.description,
      price: price ?? this.price,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      unit: unit ?? this.unit,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      imageUrls: imageUrls ?? this.imageUrls,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      isActive: isActive ?? this.isActive,
      metadata: metadata ?? this.metadata,
    );
  }
}
