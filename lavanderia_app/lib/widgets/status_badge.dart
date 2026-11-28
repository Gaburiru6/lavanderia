import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  factory StatusBadge.orderStatus(String status) {
    switch (status) {
      case 'washing':
        return const StatusBadge(
          label: 'Lavando',
          color: AppTheme.primaryDark,
          backgroundColor: AppTheme.iceCyan,
        );
      case 'ready':
        return StatusBadge(
          label: 'Pronto',
          color: AppTheme.whatsappGreen,
          backgroundColor: AppTheme.whatsappGreen.withValues(alpha: 0.14),
        );
      case 'delivered':
        return const StatusBadge(
          label: 'Entregue',
          color: AppTheme.primaryTeal,
          backgroundColor: AppTheme.iceCyanSoft,
        );
      case 'cancelled':
        return StatusBadge(
          label: 'Cancelado',
          color: AppTheme.dangerRed,
          backgroundColor: AppTheme.dangerRed.withValues(alpha: 0.12),
        );
      case 'pending':
      default:
        return StatusBadge(
          label: 'Pendente',
          color: AppTheme.warningAmber,
          backgroundColor: AppTheme.warningAmber.withValues(alpha: 0.14),
        );
    }
  }

  factory StatusBadge.paymentStatus(String paymentStatus) {
    if (paymentStatus == 'paid') {
      return StatusBadge(
        label: 'Pago',
        color: AppTheme.whatsappGreen,
        backgroundColor: AppTheme.whatsappGreen.withValues(alpha: 0.14),
      );
    }
    return StatusBadge(
      label: 'A pagar',
      color: AppTheme.warningAmber,
      backgroundColor: AppTheme.warningAmber.withValues(alpha: 0.14),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
