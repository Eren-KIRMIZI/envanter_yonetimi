class CreditModel {
  final String id;
  final String customerName;
  final String customerSurname;
  final String customerPhone;
  final List<CreditItem> items;
  final double totalAmount;
  final double paidAmount;
  final double remainingAmount;
  final DateTime createdAt;
  final DateTime? dueDate;
  final String status; // 'active', 'paid', 'overdue'
  final String notes;
  final String createdBy;
  final List<Payment> payments;

  CreditModel({
    required this.id,
    required this.customerName,
    required this.customerSurname,
    required this.customerPhone,
    required this.items,
    required this.totalAmount,
    this.paidAmount = 0.0,
    required this.createdAt,
    this.dueDate,
    this.status = 'active',
    this.notes = '',
    required this.createdBy,
    this.payments = const [],
  }) : remainingAmount = totalAmount - paidAmount;

  factory CreditModel.fromJson(Map<String, dynamic> json) {
    return CreditModel(
      id: (json['id'] ?? '').toString(),
      customerName: json['customerName'] ?? '',
      customerSurname: json['customerSurname'] ?? '',
      customerPhone: json['customerPhone'] ?? '',
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => CreditItem.fromMap(e as Map<String, dynamic>))
          .toList(),
      totalAmount: (json['totalAmount'] ?? 0.0).toDouble(),
      paidAmount: (json['paidAmount'] ?? 0.0).toDouble(),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'].toString())
          : DateTime.now(),
      dueDate: json['dueDate'] != null
          ? DateTime.parse(json['dueDate'].toString())
          : null,
      status: json['status'] ?? 'active',
      notes: json['notes'] ?? '',
      createdBy: (json['createdBy'] ?? '').toString(),
      payments: (json['payments'] as List<dynamic>? ?? [])
          .map((e) => Payment.fromMap(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'customerName': customerName,
      'customerSurname': customerSurname,
      'customerPhone': customerPhone,
      'items': items.map((e) => e.toMap()).toList(),
      'totalAmount': totalAmount,
      'paidAmount': paidAmount,
      'remainingAmount': remainingAmount,
      'createdAt': createdAt.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'status': status,
      'notes': notes,
      'createdBy': createdBy,
      'payments': payments.map((e) => e.toMap()).toList(),
    };
  }

  String get customerFullName => '$customerName $customerSurname';
  bool get isOverdue =>
      dueDate != null &&
      DateTime.now().isAfter(dueDate!) &&
      remainingAmount > 0;
  bool get isPaid => remainingAmount <= 0;

  CreditModel copyWith({
    String? id,
    String? customerName,
    String? customerSurname,
    String? customerPhone,
    List<CreditItem>? items,
    double? totalAmount,
    double? paidAmount,
    DateTime? createdAt,
    DateTime? dueDate,
    String? status,
    String? notes,
    String? createdBy,
    List<Payment>? payments,
  }) {
    return CreditModel(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      customerSurname: customerSurname ?? this.customerSurname,
      customerPhone: customerPhone ?? this.customerPhone,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdBy: createdBy ?? this.createdBy,
      payments: payments ?? this.payments,
    );
  }
}

class CreditItem {
  final String productId;
  final String productName;
  final double quantity;
  final double unitPrice;
  final String unit;
  final double totalPrice;

  CreditItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.unit,
  }) : totalPrice = quantity * unitPrice;

  factory CreditItem.fromMap(Map<String, dynamic> map) {
    return CreditItem(
      productId: (map['productId'] ?? '').toString(),
      productName: map['productName'] ?? '',
      quantity: (map['quantity'] ?? 0.0).toDouble(),
      unitPrice: (map['unitPrice'] ?? 0.0).toDouble(),
      unit: map['unit'] ?? 'adet',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'unit': unit,
      'totalPrice': totalPrice,
    };
  }
}

class Payment {
  final double amount;
  final DateTime date;
  final String method; // 'cash', 'card', 'transfer'
  final String notes;
  final String receivedBy;

  Payment({
    required this.amount,
    required this.date,
    this.method = 'cash',
    this.notes = '',
    required this.receivedBy,
  });

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      amount: (map['amount'] ?? 0.0).toDouble(),
      date: map['date'] != null
          ? DateTime.parse(map['date'].toString())
          : DateTime.now(),
      method: map['method'] ?? 'cash',
      notes: map['notes'] ?? '',
      receivedBy: (map['receivedBy'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'amount': amount,
      'date': date.toIso8601String(),
      'method': method,
      'notes': notes,
      'receivedBy': receivedBy,
    };
  }
}
