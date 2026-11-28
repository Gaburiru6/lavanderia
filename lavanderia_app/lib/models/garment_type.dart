class GarmentType {
  final int id;
  final String name;
  final double unitPrice;
  final String category;
  final String iconKey;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const GarmentType({
    required this.id,
    required this.name,
    required this.unitPrice,
    required this.category,
    required this.iconKey,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory GarmentType.fromJson(Map<String, dynamic> json) {
    return GarmentType(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      unitPrice: (json['unit_price'] as num).toDouble(),
      category: json['category'] as String? ?? 'Geral',
      iconKey: json['icon_key'] as String? ?? 'checkroom',
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}
