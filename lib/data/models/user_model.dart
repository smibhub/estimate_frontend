class UserModel {
  final String id;
  final String companyName;
  final String email;
  final String address;
  final String phone;
  final String currency;
  final DateTime? createdAt;

  UserModel({
    required this.id,
    required this.companyName,
    required this.email,
    required this.address,
    required this.phone,
    required this.currency,
    this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      companyName: json['company_name'] ?? '',
      email: json['email'] ?? '',
      address: json['address'] ?? '',
      phone: json['phone'] ?? '',
      currency: json['currency'] ?? 'INR',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'company_name': companyName,
      'email': email,
      'address': address,
      'phone': phone,
      'currency': currency,
      'created_at': createdAt?.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? companyName,
    String? address,
    String? phone,
    String? currency,
  }) {
    return UserModel(
      id: id,
      companyName: companyName ?? this.companyName,
      email: email,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      currency: currency ?? this.currency,
      createdAt: createdAt,
    );
  }
}

