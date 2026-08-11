class UserModel {
  final String id;
  final String email;
  final String name;
  final String role; // 'admin' veya 'employee'
  final String? businessName; // İşletme adı
  final String? phone; // Telefon numarası
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final bool isActive;
  final String? employerId;
  final int productCount; // Vitrin: işletmenin aktif ürün sayısı
  final List<String> categories; // Vitrin: işletmenin ürün kategorileri

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.businessName,
    this.phone,
    required this.createdAt,
    this.lastLoginAt,
    this.isActive = true,
    this.employerId,
    this.productCount = 0,
    this.categories = const [],
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? '').toString(),
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      role: json['role'] ?? 'employee',
      businessName: json['businessName'],
      phone: json['phone'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'].toString())
          : DateTime.now(),
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.parse(json['lastLoginAt'].toString())
          : null,
      isActive: json['isActive'] ?? true,
      employerId: json['employerId']?.toString() ?? json['employer_id']?.toString(),
      productCount: (json['productCount'] as num?)?.toInt() ?? 0,
      categories: (json['categories'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'name': name,
      'role': role,
      'businessName': businessName,
      'phone': phone,
      'createdAt': createdAt.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'isActive': isActive,
      'employerId': employerId,
    };
  }

  // Helper methods
  bool get isAdmin => role == 'admin';
  bool get isEmployee => role == 'employee';

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? role,
    String? businessName,
    String? phone,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    bool? isActive,
    String? employerId,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      businessName: businessName ?? this.businessName,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      isActive: isActive ?? this.isActive,
      employerId: employerId ?? this.employerId,
    );
  }
}
