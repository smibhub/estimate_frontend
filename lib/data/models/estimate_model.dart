import 'client_model.dart';

class EstimateItemModel {
  final String? id;
  final String? estimateId;
  String description;
  double quantity;
  double unitCost;
  double taxRate;

  EstimateItemModel({
    this.id,
    this.estimateId,
    required this.description,
    this.quantity = 1.0,
    this.unitCost = 0.0,
    this.taxRate = 0.0,
  });

  double get amount => (quantity * unitCost);
  double get taxAmount => amount * (taxRate / 100.0);
  double get totalWithTax => amount + taxAmount;

  factory EstimateItemModel.fromJson(Map<String, dynamic> json) {
    return EstimateItemModel(
      id: json['id'],
      estimateId: json['estimate_id'],
      description: json['description'] ?? '',
      quantity: (json['quantity'] is num) ? (json['quantity'] as num).toDouble() : 1.0,
      unitCost: (json['unit_cost'] is num) ? (json['unit_cost'] as num).toDouble() : 0.0,
      taxRate: (json['tax_rate'] is num) ? (json['tax_rate'] as num).toDouble() : 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'description': description,
      'quantity': quantity,
      'unit_cost': unitCost,
      'tax_rate': taxRate,
    };
  }
}

class EstimateModel {
  final String id;
  final String userId;
  final String clientId;
  final ClientModel? client;
  final String estimateNumber;
  final String estimateDate;
  final String? expiryDate;
  final double subtotal;
  final double taxTotal;
  final double totalAmount;
  final String currency;
  final String status;
  final String terms;
  final String signatureSvg;
  final String notes;
  final DateTime? createdAt;
  final List<EstimateItemModel> items;

  EstimateModel({
    required this.id,
    required this.userId,
    required this.clientId,
    this.client,
    required this.estimateNumber,
    required this.estimateDate,
    this.expiryDate,
    required this.subtotal,
    required this.taxTotal,
    required this.totalAmount,
    required this.currency,
    required this.status,
    required this.terms,
    required this.signatureSvg,
    required this.notes,
    this.createdAt,
    this.items = const [],
  });

  factory EstimateModel.fromJson(Map<String, dynamic> json) {
    return EstimateModel(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      clientId: json['client_id'] ?? '',
      client: json['client'] != null ? ClientModel.fromJson(json['client']) : null,
      estimateNumber: json['estimate_number'] ?? '',
      estimateDate: json['estimate_date'] ?? '',
      expiryDate: json['expiry_date'],
      subtotal: (json['subtotal'] is num) ? (json['subtotal'] as num).toDouble() : 0.0,
      taxTotal: (json['tax_total'] is num) ? (json['tax_total'] as num).toDouble() : 0.0,
      totalAmount: (json['total_amount'] is num) ? (json['total_amount'] as num).toDouble() : 0.0,
      currency: json['currency'] ?? 'INR',
      status: json['status'] ?? 'Draft',
      terms: json['terms'] ?? '',
      signatureSvg: json['signature_svg'] ?? '',
      notes: json['notes'] ?? '',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
      items: json['items'] != null
          ? (json['items'] as List)
              .map((e) => EstimateItemModel.fromJson(e as Map<String, dynamic>))
              .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'client_id': clientId,
      'estimate_number': estimateNumber,
      'estimate_date': estimateDate,
      if (expiryDate != null) 'expiry_date': expiryDate,
      'currency': currency,
      'status': status,
      'terms': terms,
      'signature_svg': signatureSvg,
      'notes': notes,
      'items': items.map((e) => e.toJson()).toList(),
    };
  }
}

