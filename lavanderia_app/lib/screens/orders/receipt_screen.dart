import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../services/whatsapp_service.dart';
import '../../state/app_settings_provider.dart';
import '../../state/dashboard_provider.dart';
import '../../state/orders_provider.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/empty_error_state.dart';
import '../../widgets/status_badge.dart';

class ReceiptScreen extends StatefulWidget {
  final int orderId;
  final OrderDetail? initialOrder;

  const ReceiptScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  OrderDetail? _order;
  bool _isLoading = false;
  bool _isUpdating = false;
  String? _error;

  static const List<(String, String)> _statusOptions = [
    ('pending', 'Pendente'),
    ('washing', 'Lavando'),
    ('ready', 'Pronto'),
    ('delivered', 'Entregue'),
    ('cancelled', 'Cancelado'),
  ];

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
    if (_order == null) {
      _fetchDetail();
    }
  }

  Future<void> _fetchDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final fetched = await context.read<OrdersProvider>().getOrderDetail(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = fetched;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _updateOrder({
    String? status,
    String? paymentStatus,
    bool markWhatsappShared = false,
  }) async {
    setState(() => _isUpdating = true);
    try {
      final updated = await context.read<OrdersProvider>().updateOrder(
            widget.orderId,
            status: status,
            paymentStatus: paymentStatus,
            markWhatsappShared: markWhatsappShared,
          );
      if (!mounted) return;
      setState(() {
        _order = updated;
        _isUpdating = false;
      });
      context.read<DashboardProvider>().fetchDashboard();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUpdating = false);
      _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _sendOnWhatsApp(OrderDetail order, String message) async {
    try {
      final launched = await WhatsappService.openWhatsApp(
        phone: order.customerPhone,
        message: message,
      );
      if (launched) {
        await _updateOrder(markWhatsappShared: true);
      } else {
        await WhatsappService.copyToClipboard(message);
        if (mounted) {
          _showSnack('Não foi possível abrir o WhatsApp diretamente. Mensagem copiada!');
        }
      }
    } catch (e) {
      await WhatsappService.copyToClipboard(message);
      if (mounted) {
        _showSnack('Mensagem copiada para a área de transferência.', isError: false);
      }
    }
  }

  Future<void> _shareGeneric(OrderDetail order, String message) async {
    try {
      await WhatsappService.shareSystem(
        message: message,
        subject: 'Nota ${order.code} - ${order.customerName}',
      );
    } catch (e) {
      await WhatsappService.copyToClipboard(message);
      if (mounted) {
        _showSnack('Nota copiada para compartilhar.');
      }
    }
  }

  Future<void> _copyMessage(String message) async {
    await WhatsappService.copyToClipboard(message);
    if (mounted) _showSnack('Texto da nota copiado para a área de transferência!');
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppTheme.dangerRed : AppTheme.primaryDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final laundryName = context.watch<AppSettingsProvider>().laundryName;

    return Scaffold(
      appBar: AppBar(
        title: Text(_order != null ? 'Nota ${_order!.code}' : 'Nota de Serviço'),
        actions: [
          if (_order != null)
            IconButton(
              tooltip: 'Recarregar',
              onPressed: _isLoading ? null : _fetchDetail,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: _isLoading && _order == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _order == null
              ? EmptyErrorState(
                  icon: Icons.error_outline_rounded,
                  title: 'Erro ao carregar nota',
                  message: _error!,
                  onRetry: _fetchDetail,
                )
              : _order == null
                  ? const SizedBox.shrink()
                  : _buildReceiptContent(_order!, laundryName),
    );
  }

  Widget _buildReceiptContent(OrderDetail order, String laundryName) {
    final message = WhatsappService.buildReceiptMessage(
      order,
      customLaundryName: laundryName,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Primary WhatsApp Action Banner
              Card(
                color: AppTheme.iceCyanSoft,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: AppTheme.whatsappGreen),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Relatório salvo no banco da API e pronto para envio!',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.whatsappGreen,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                            ),
                            onPressed: () => _sendOnWhatsApp(order, message),
                            icon: const Icon(Icons.chat_rounded),
                            label: const Text('Enviar pelo WhatsApp'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _shareGeneric(order, message),
                            icon: const Icon(Icons.share_rounded),
                            label: const Text('Compartilhar'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _copyMessage(message),
                            icon: const Icon(Icons.copy_rounded),
                            label: const Text('Copiar texto'),
                          ),
                        ],
                      ),
                      if (order.whatsappSharedAt != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Enviado pelo WhatsApp em ${Formatters.dateTime(order.whatsappSharedAt!)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.whatsappGreen,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Visual Receipt Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: BrandLogo(
                              size: 46,
                              title: laundryName,
                              subtitle: 'Comprovante ${order.code}',
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              StatusBadge.orderStatus(order.status),
                              const SizedBox(height: 6),
                              StatusBadge.paymentStatus(order.paymentStatus),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Divider(),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _MetaField(
                              label: 'Cliente',
                              value: order.customerName,
                            ),
                          ),
                          Expanded(
                            child: _MetaField(
                              label: 'WhatsApp',
                              value: Formatters.formatPhone(order.customerPhone),
                            ),
                          ),
                          Expanded(
                            child: _MetaField(
                              label: 'Data',
                              value: Formatters.dateTime(order.createdAt),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Peças lançadas',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...order.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.iceCyan,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${item.quantity}x',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.garmentName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${Formatters.currency(item.unitPrice)} cada',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                Formatters.currency(item.lineTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 12),
                      _TotalRow(label: 'Total de peças', value: '${order.totalPieces}'),
                      if (order.discount > 0) ...[
                        const SizedBox(height: 6),
                        _TotalRow(
                          label: 'Subtotal',
                          value: Formatters.currency(order.subtotal),
                        ),
                        const SizedBox(height: 6),
                        _TotalRow(
                          label: 'Desconto',
                          value: '-${Formatters.currency(order.discount)}',
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Valor Total',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            Formatters.currency(order.totalAmount),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryDark,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      if (order.notes != null && order.notes!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.iceCyanSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Observações: ${order.notes!}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Status & Payment Controls
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Gerenciar Status e Pagamento',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _statusOptions.map((opt) {
                          final (key, label) = opt;
                          final selected = order.status == key;
                          return ChoiceChip(
                            label: Text(label),
                            selected: selected,
                            onSelected: _isUpdating || selected
                                ? null
                                : (_) => _updateOrder(status: key),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isUpdating
                                  ? null
                                  : () => _updateOrder(
                                        paymentStatus: order.paymentStatus == 'paid'
                                            ? 'unpaid'
                                            : 'paid',
                                      ),
                              icon: Icon(
                                order.paymentStatus == 'paid'
                                    ? Icons.money_off_rounded
                                    : Icons.paid_rounded,
                              ),
                              label: Text(
                                order.paymentStatus == 'paid'
                                    ? 'Marcar como Em Aberto'
                                    : 'Marcar como Pago',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // WhatsApp Message Preview
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.preview_rounded, color: AppTheme.primaryTeal),
                          SizedBox(width: 8),
                          Text(
                            'Prévia da Mensagem WhatsApp',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7FFDB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFB7E4A6)),
                        ),
                        child: SelectableText(
                          message,
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: Color(0xFF17301C),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaField extends StatelessWidget {
  final String label;
  final String value;

  const _MetaField({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;

  const _TotalRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
