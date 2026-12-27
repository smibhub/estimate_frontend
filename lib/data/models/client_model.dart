class ClientModel {
  final String id;
  final String userId;
  final String name;
  final String email;
  final String address;
  final String phone;
  final DateTime? createdAt;

  ClientModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.address,
    required this.phone,
    this.createdAt,
  });

  factory ClientModel.fromJson(Map<String, dynamic> json) {
    return ClientModel(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      address: json['address'] ?? '',
      phone: json['phone'] ?? '',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'email': email,
      'address': address,
      'phone': phone,
    };
  }

  ClientModel copyWith({
    String? name,
    String? email,
    String? address,
    String? phone,
  }) {
    return ClientModel(
      id: id,
      userId: userId,
      name: name ?? this.name,
      email: email ?? this.email,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      createdAt: createdAt,
    );
  }
}

