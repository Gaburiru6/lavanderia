class OrderItemModel {
  final int id;
  final int? garmentTypeId;
  final String garmentName;
  final double unitPrice;
  final int quantity;
  final double lineTotal;

  const OrderItemModel({
    required this.id,
    this.garmentTypeId,
    required this.garmentName,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: (json['id'] as num).toInt(),
      garmentTypeId: (json['garment_type_id'] as num?)?.toInt(),
      garmentName: json['garment_name'] as String,
      unitPrice: (json['unit_price'] as num).toDouble(),
      quantity: (json['quantity'] as num).toInt(),
      lineTotal: (json['line_total'] as num).toDouble(),
    );
  }
}

class OrderSummary {
  final int id;
  final String code;
  final int customerId;
  final String customerName;
  final String customerPhone;
  final String status;
  final String paymentStatus;
  final double discount;
  final double subtotal;
  final double totalAmount;
  final int totalPieces;
  final String? notes;
  final DateTime? whatsappSharedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const OrderSummary({
    required this.id,
    required this.code,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.status,
    required this.paymentStatus,
    required this.discount,
    required this.subtotal,
    required this.totalAmount,
    required this.totalPieces,
    this.notes,
    this.whatsappSharedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> json) {
    return OrderSummary(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String,
      customerId: (json['customer_id'] as num).toInt(),
      customerName: json['customer_name'] as String,
      customerPhone: json['customer_phone'] as String,
      status: json['status'] as String,
      paymentStatus: json['payment_status'] as String,
      discount: (json['discount'] as num).toDouble(),
      subtotal: (json['subtotal'] as num).toDouble(),
      totalAmount: (json['total_amount'] as num).toDouble(),
      totalPieces: (json['total_pieces'] as num).toInt(),
      notes: json['notes'] as String?,
      whatsappSharedAt: json['whatsapp_shared_at'] != null
          ? DateTime.parse(json['whatsapp_shared_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}

class OrderDetail extends OrderSummary {
  final List<OrderItemModel> items;
  final String whatsappMessage;

  const OrderDetail({
    required super.id,
    required super.code,
    required super.customerId,
    required super.customerName,
    required super.customerPhone,
    required super.status,
    required super.paymentStatus,
    required super.discount,
    required super.subtotal,
    required super.totalAmount,
    required super.totalPieces,
    super.notes,
    super.whatsappSharedAt,
    required super.createdAt,
    required super.updatedAt,
    required this.items,
    required this.whatsappMessage,
  });

  factory OrderDetail.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>? ?? [])
        .map((item) => OrderItemModel.fromJson(item as Map<String, dynamic>))
        .toList();

    return OrderDetail(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String,
      customerId: (json['customer_id'] as num).toInt(),
      customerName: json['customer_name'] as String,
      customerPhone: json['customer_phone'] as String,
      status: json['status'] as String,
      paymentStatus: json['payment_status'] as String,
      discount: (json['discount'] as num).toDouble(),
      subtotal: (json['subtotal'] as num).toDouble(),
      totalAmount: (json['total_amount'] as num).toDouble(),
      totalPieces: (json['total_pieces'] as num).toInt(),
      notes: json['notes'] as String?,
      whatsappSharedAt: json['whatsapp_shared_at'] != null
          ? DateTime.parse(json['whatsapp_shared_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      items: rawItems,
      whatsappMessage: json['whatsapp_message'] as String? ?? '',
    );
  }
}
