import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/garment_icons.dart';
import '../../models/customer.dart';
import '../../models/garment_type.dart';
import '../../state/customers_provider.dart';
import '../../state/dashboard_provider.dart';
import '../../state/garments_provider.dart';
import '../../state/orders_provider.dart';
import '../../widgets/empty_error_state.dart';
import '../../widgets/garment_form_dialog.dart';
import 'receipt_screen.dart';

class OrderCreateScreen extends StatefulWidget {
  final Customer customer;

  const OrderCreateScreen({super.key, required this.customer});

  @override
  State<OrderCreateScreen> createState() => _OrderCreateScreenState();
}

class _OrderCreateScreenState extends State<OrderCreateScreen> {
  final Map<int, int> _quantities = {};
  final Map<int, TextEditingController> _qtyControllers = {};
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _discountController = TextEditingController(text: '0,00');
  final TextEditingController _notesController = TextEditingController();

  List<GarmentType> _garments = [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isPaid = false;
  String? _loadError;
  String _filterQuery = '';

  @override
  void initState() {
    super.initState();
    _loadGarments();
  }

  @override
  void dispose() {
    for (final controller in _qtyControllers.values) {
      controller.dispose();
    }
    _searchController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadGarments() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final list = await context.read<GarmentsProvider>().fetchAllActiveDirect();
      if (!mounted) return;
      setState(() {
        _garments = list;
        for (final g in list) {
          _quantities.putIfAbsent(g.id, () => 0);
          _qtyControllers.putIfAbsent(
            g.id,
            () => TextEditingController(text: '${_quantities[g.id] ?? 0}'),
          );
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _quickAddGarment() async {
    final result = await showGarmentFormDialog(context);
    if (result == null || !mounted) return;
    try {
      await context.read<GarmentsProvider>().createGarment(
            name: result.name,
            unitPrice: result.unitPrice,
            category: result.category,
            iconKey: result.iconKey,
          );
      await _loadGarments();
    } catch (e) {
      if (mounted) _showSnack(e.toString(), isError: true);
    }
  }

  void _setQuantity(int garmentId, int newValue, {bool updateController = true}) {
    final clamped = newValue.clamp(0, 9999);
    setState(() {
      _quantities[garmentId] = clamped;
      if (updateController) {
        final ctrl = _qtyControllers[garmentId];
        if (ctrl != null) {
          final text = '$clamped';
          ctrl.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
        }
      }
    });
  }

  int get _totalPieces =>
      _quantities.values.fold<int>(0, (sum, qty) => sum + qty);

  double get _subtotal {
    double sum = 0.0;
    for (final garment in _garments) {
      final qty = _quantities[garment.id] ?? 0;
      if (qty > 0) {
        sum += garment.unitPrice * qty;
      }
    }
    return double.parse(sum.toStringAsFixed(2));
  }

  double get _discount {
    final parsed = Formatters.parseMoney(_discountController.text) ?? 0.0;
    return parsed < 0 ? 0.0 : double.parse(parsed.toStringAsFixed(2));
  }

  double get _total {
    final total = _subtotal - _discount;
    return total < 0 ? 0.0 : double.parse(total.toStringAsFixed(2));
  }

  Future<void> _submitOrder() async {
    final itemsPayload = <Map<String, int>>[];
    for (final garment in _garments) {
      final qty = _quantities[garment.id] ?? 0;
      if (qty > 0) {
        itemsPayload.add({
          'garment_type_id': garment.id,
          'quantity': qty,
        });
      }
    }

    if (itemsPayload.isEmpty) {
      _showSnack('Informe a quantidade de pelo menos 1 peça de roupa.', isError: true);
      return;
    }
    if (_discount > _subtotal) {
      _showSnack('O desconto não pode ser maior que o subtotal.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final created = await context.read<OrdersProvider>().createOrder(
            customerId: widget.customer.id,
            items: itemsPayload,
            discount: _discount,
            paymentStatus: _isPaid ? 'paid' : 'unpaid',
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );
      if (!mounted) return;
      context.read<DashboardProvider>().fetchDashboard();
      context.read<CustomersProvider>().fetchCustomers();

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ReceiptScreen(
            orderId: created.id,
            initialOrder: created,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showSnack(e.toString(), isError: true);
      }
    }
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
    final filteredGarments = _garments.where((g) {
      if (_filterQuery.trim().isEmpty) return true;
      final q = _filterQuery.trim().toLowerCase();
      return g.name.toLowerCase().contains(q) || g.category.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lançar Peças da Nota'),
        actions: [
          TextButton.icon(
            onPressed: _quickAddGarment,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Nova Peça'),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildCustomerHeader(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _loadError != null
                    ? EmptyErrorState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Erro ao carregar peças',
                        message: _loadError!,
                        onRetry: _loadGarments,
                      )
                    : _garments.isEmpty
                        ? EmptyErrorState(
                            icon: Icons.checkroom_outlined,
                            title: 'Nenhuma peça cadastrada',
                            message:
                                'Cadastre tipos de peça e preços (ex: Camisa R\$ 5,00) para montar a nota.',
                            actionLabel: 'Cadastrar Peça',
                            onAction: _quickAddGarment,
                          )
                        : Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 900),
                              child: ListView(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                                children: [
                                  TextField(
                                    controller: _searchController,
                                    onChanged: (val) => setState(() => _filterQuery = val),
                                    decoration: const InputDecoration(
                                      hintText: 'Filtrar peça cadastrada...',
                                      prefixIcon: Icon(Icons.search_rounded),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ...filteredGarments.map(_buildGarmentQuantityRow),
                                  const SizedBox(height: 16),
                                  _buildOrderOptionsCard(),
                                ],
                              ),
                            ),
                          ),
          ),
          _buildBottomSummaryBar(),
        ],
      ),
    );
  }

  Widget _buildCustomerHeader() {
    return Container(
      width: double.infinity,
      color: AppTheme.iceCyanSoft,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppTheme.iceCyan,
                foregroundColor: AppTheme.primaryDark,
                child: Text(
                  widget.customer.name.isNotEmpty
                      ? widget.customer.name[0].toUpperCase()
                      : '?',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.customer.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      'WhatsApp: ${Formatters.formatPhone(widget.customer.phone)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: const Text(
                  'Digite as quantidades',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGarmentQuantityRow(GarmentType garment) {
    final qty = _quantities[garment.id] ?? 0;
    final lineTotal = garment.unitPrice * qty;
    final ctrl = _qtyControllers[garment.id]!;
    final active = qty > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: active ? AppTheme.primaryTeal : AppTheme.cardBorder,
            width: active ? 1.6 : 1,
          ),
        ),
        color: active ? AppTheme.iceCyanSoft.withValues(alpha: 0.45) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: active ? AppTheme.iceCyan : AppTheme.iceCyanSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  GarmentIcons.iconFor(garment.iconKey),
                  color: AppTheme.primaryTeal,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      garment.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Formatters.currency(garment.unitPrice)} / peça • ${garment.category}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    if (active) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Subtotal: ${Formatters.currency(lineTotal)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryDark,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StepperButton(
                    key: ValueKey('dec_${garment.id}'),
                    icon: Icons.remove_rounded,
                    onPressed: qty > 0 ? () => _setQuantity(garment.id, qty - 1) : null,
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 58,
                    child: TextField(
                      key: ValueKey('qty_${garment.id}'),
                      controller: ctrl,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppTheme.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                      ),
                      onTap: () {
                        if (ctrl.text == '0') {
                          ctrl.selection = TextSelection(
                            baseOffset: 0,
                            extentOffset: ctrl.text.length,
                          );
                        }
                      },
                      onChanged: (raw) {
                        final parsed = int.tryParse(raw) ?? 0;
                        _setQuantity(garment.id, parsed, updateController: false);
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  _StepperButton(
                    key: ValueKey('inc_${garment.id}'),
                    icon: Icons.add_rounded,
                    onPressed: () => _setQuantity(garment.id, qty + 1),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderOptionsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detalhes da Nota',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _discountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Desconto (R\$)',
                      prefixText: 'R\$ ',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Já foi pago?',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    value: _isPaid,
                    onChanged: (val) => setState(() => _isPaid = val),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Observações da nota (opcional)',
                hintText: 'Ex: Entregar sexta-feira após 16h',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSummaryBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.cardBorder)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$_totalPieces peça(s) selecionada(s)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Formatters.currency(_total),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryDark,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: _isSubmitting || _totalPieces == 0 ? null : _submitOrder,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline_rounded),
                  label: Text(_isSubmitting ? 'Salvando...' : 'Gerar Nota'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _StepperButton({super.key, required this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: onPressed == null ? Colors.grey.shade200 : AppTheme.iceCyan,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            icon,
            size: 20,
            color: onPressed == null ? Colors.grey : AppTheme.primaryDark,
          ),
        ),
      ),
    );
  }
}
