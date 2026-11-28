import 'order.dart';

class DailyRevenuePoint {
  final String date;
  final String label;
  final double revenue;
  final int ordersCount;
  final int piecesCount;

  const DailyRevenuePoint({
    required this.date,
    required this.label,
    required this.revenue,
    required this.ordersCount,
    required this.piecesCount,
  });

  factory DailyRevenuePoint.fromJson(Map<String, dynamic> json) {
    return DailyRevenuePoint(
      date: json['date'] as String,
      label: json['label'] as String,
      revenue: (json['revenue'] as num).toDouble(),
      ordersCount: (json['orders_count'] as num).toInt(),
      piecesCount: (json['pieces_count'] as num).toInt(),
    );
  }
}

class GarmentRevenueBreakdown {
  final String garmentName;
  final int totalQuantity;
  final double totalRevenue;

  const GarmentRevenueBreakdown({
    required this.garmentName,
    required this.totalQuantity,
    required this.totalRevenue,
  });

  factory GarmentRevenueBreakdown.fromJson(Map<String, dynamic> json) {
    return GarmentRevenueBreakdown(
      garmentName: json['garment_name'] as String,
      totalQuantity: (json['total_quantity'] as num).toInt(),
      totalRevenue: (json['total_revenue'] as num).toDouble(),
    );
  }
}

class TopCustomerSummary {
  final int customerId;
  final String customerName;
  final int ordersCount;
  final double totalSpent;

  const TopCustomerSummary({
    required this.customerId,
    required this.customerName,
    required this.ordersCount,
    required this.totalSpent,
  });

  factory TopCustomerSummary.fromJson(Map<String, dynamic> json) {
    return TopCustomerSummary(
      customerId: (json['customer_id'] as num).toInt(),
      customerName: json['customer_name'] as String,
      ordersCount: (json['orders_count'] as num).toInt(),
      totalSpent: (json['total_spent'] as num).toDouble(),
    );
  }
}

class DashboardData {
  final String period;
  final double totalRevenue;
  final double paidRevenue;
  final double pendingRevenue;
  final int ordersCount;
  final int cancelledOrdersCount;
  final int totalPieces;
  final double averageTicket;
  final int activeCustomersCount;
  final int activeGarmentsCount;
  final List<DailyRevenuePoint> dailyRevenue;
  final List<GarmentRevenueBreakdown> topGarments;
  final List<TopCustomerSummary> topCustomers;
  final List<OrderSummary> recentOrders;

  const DashboardData({
    required this.period,
    required this.totalRevenue,
    required this.paidRevenue,
    required this.pendingRevenue,
    required this.ordersCount,
    required this.cancelledOrdersCount,
    required this.totalPieces,
    required this.averageTicket,
    required this.activeCustomersCount,
    required this.activeGarmentsCount,
    required this.dailyRevenue,
    required this.topGarments,
    required this.topCustomers,
    required this.recentOrders,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      period: json['period'] as String? ?? '30d',
      totalRevenue: (json['total_revenue'] as num).toDouble(),
      paidRevenue: (json['paid_revenue'] as num).toDouble(),
      pendingRevenue: (json['pending_revenue'] as num).toDouble(),
      ordersCount: (json['orders_count'] as num).toInt(),
      cancelledOrdersCount: (json['cancelled_orders_count'] as num?)?.toInt() ?? 0,
      totalPieces: (json['total_pieces'] as num).toInt(),
      averageTicket: (json['average_ticket'] as num).toDouble(),
      activeCustomersCount: (json['active_customers_count'] as num).toInt(),
      activeGarmentsCount: (json['active_garments_count'] as num).toInt(),
      dailyRevenue: (json['daily_revenue'] as List<dynamic>? ?? [])
          .map((e) => DailyRevenuePoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      topGarments: (json['top_garments'] as List<dynamic>? ?? [])
          .map((e) => GarmentRevenueBreakdown.fromJson(e as Map<String, dynamic>))
          .toList(),
      topCustomers: (json['top_customers'] as List<dynamic>? ?? [])
          .map((e) => TopCustomerSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentOrders: (json['recent_orders'] as List<dynamic>? ?? [])
          .map((e) => OrderSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
