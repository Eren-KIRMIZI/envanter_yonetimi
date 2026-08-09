class SalesModel {
  final String id;
  final String productId;
  final String productName;
  final double quantity;
  final double unitPrice;
  final double totalPrice;
  final DateTime saleDate;
  final String createdBy;
  final String? creditId; // Veresiyeden gelen satış için
  final String saleType; // 'cash', 'credit', 'card'

  SalesModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.saleDate,
    required this.createdBy,
    this.creditId,
    this.saleType = 'cash',
  });

  factory SalesModel.fromJson(Map<String, dynamic> json) {
    return SalesModel(
      id: (json['id'] ?? '').toString(),
      productId: (json['productId'] ?? '').toString(),
      productName: json['productName'] ?? '',
      quantity: (json['quantity'] ?? 0.0).toDouble(),
      unitPrice: (json['unitPrice'] ?? 0.0).toDouble(),
      totalPrice: (json['totalPrice'] ?? 0.0).toDouble(),
      saleDate: json['saleDate'] != null
          ? DateTime.parse(json['saleDate'].toString())
          : DateTime.now(),
      createdBy: (json['createdBy'] ?? '').toString(),
      creditId: json['creditId']?.toString(),
      saleType: json['saleType'] ?? 'cash',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'totalPrice': totalPrice,
      'saleDate': saleDate.toIso8601String(),
      'createdBy': createdBy,
      'creditId': creditId,
      'saleType': saleType,
    };
  }
}
