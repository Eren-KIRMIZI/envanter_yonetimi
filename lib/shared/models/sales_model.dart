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
  final double purchasePrice; // Satış anındaki alış fiyatı (kâr hesabı)
  final String status; // 'completed', 'refunded'
  final DateTime? refundedAt;
  final String? refundReason;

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
    this.purchasePrice = 0,
    this.status = 'completed',
    this.refundedAt,
    this.refundReason,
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
      purchasePrice: (json['purchasePrice'] ?? 0.0).toDouble(),
      status: json['status'] ?? 'completed',
      refundedAt: json['refundedAt'] != null
          ? DateTime.tryParse(json['refundedAt'].toString())
          : null,
      refundReason: json['refundReason']?.toString(),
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
      'purchasePrice': purchasePrice,
      'status': status,
      'refundedAt': refundedAt?.toIso8601String(),
      'refundReason': refundReason,
    };
  }

  bool get isRefunded => status == 'refunded';
}
