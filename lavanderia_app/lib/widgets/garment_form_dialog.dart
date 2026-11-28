import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/garment_icons.dart';
import '../models/garment_type.dart';

class GarmentFormResult {
  final String name;
  final double unitPrice;
  final String category;
  final String iconKey;

  const GarmentFormResult({
    required this.name,
    required this.unitPrice,
    required this.category,
    required this.iconKey,
  });
}

Future<GarmentFormResult?> showGarmentFormDialog(
  BuildContext context, {
  GarmentType? existing,
}) {
  return showDialog<GarmentFormResult>(
    context: context,
    builder: (ctx) => _GarmentFormDialog(existing: existing),
  );
}

class _GarmentFormDialog extends StatefulWidget {
  final GarmentType? existing;

  const _GarmentFormDialog({this.existing});

  @override
  State<_GarmentFormDialog> createState() => _GarmentFormDialogState();
}

class _GarmentFormDialogState extends State<_GarmentFormDialog> {
  static const List<String> _categories = [
    'Dia a dia',
    'Social',
    'Delicadas',
    'Cama e Banho',
    'Pesadas',
    'Geral',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late String _selectedCategory;
  late String _selectedIcon;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _priceController = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.unitPrice.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    _selectedCategory = widget.existing?.category ?? 'Dia a dia';
    _selectedIcon = widget.existing?.iconKey ?? 'shirt';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final parsed = Formatters.parseMoney(_priceController.text);
    if (parsed == null || parsed <= 0) return;

    Navigator.of(context).pop(
      GarmentFormResult(
        name: _nameController.text.trim(),
        unitPrice: double.parse(parsed.toStringAsFixed(2)),
        category: _selectedCategory,
        iconKey: _selectedIcon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final categoryItems = _categories.contains(_selectedCategory)
        ? _categories
        : [_selectedCategory, ..._categories];

    return AlertDialog(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.iceCyan,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.checkroom_rounded, color: AppTheme.primaryTeal),
          ),
          const SizedBox(width: 12),
          Text(isEdit ? 'Editar Peça e Preço' : 'Nova Peça de Roupa'),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de peça *',
                    hintText: 'Ex: Camisa',
                    prefixIcon: Icon(Icons.dry_cleaning_outlined),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 2) {
                      return 'Informe o nome da peça (mín. 2 caracteres).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Preço unitário (R\$) *',
                    hintText: 'Ex: 5,00',
                    prefixText: 'R\$ ',
                    prefixIcon: Icon(Icons.attach_money_rounded),
                  ),
                  validator: (val) {
                    final parsed = Formatters.parseMoney(val ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Informe um valor maior que R\$ 0,00.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Categoria',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: categoryItems
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _selectedCategory = value);
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Ícone da peça',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: GarmentIcons.options.map((opt) {
                    final selected = _selectedIcon == opt.key;
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) => setState(() => _selectedIcon = opt.key),
                      avatar: Icon(
                        opt.icon,
                        size: 18,
                        color: selected ? AppTheme.primaryDark : AppTheme.textSecondary,
                      ),
                      label: Text(opt.label),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.check_rounded),
          label: Text(isEdit ? 'Atualizar' : 'Cadastrar'),
        ),
      ],
    );
  }
}
