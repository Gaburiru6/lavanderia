import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/garment_icons.dart';
import '../../models/garment_type.dart';
import '../../state/garments_provider.dart';
import '../../widgets/empty_error_state.dart';
import '../../widgets/garment_form_dialog.dart';

class GarmentsScreen extends StatefulWidget {
  final VoidCallback onOpenSettings;

  const GarmentsScreen({super.key, required this.onOpenSettings});

  @override
  State<GarmentsScreen> createState() => _GarmentsScreenState();
}

class _GarmentsScreenState extends State<GarmentsScreen> {
  final TextEditingController _searchController = TextEditingController();

  static const List<String> _fixedCategories = [
    'Todas',
    'Social',
    'Dia a dia',
    'Delicadas',
    'Cama e Banho',
    'Pesadas',
    'Geral',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<GarmentsProvider>();
      if (provider.garments.isEmpty && !provider.isLoading) {
        provider.fetchGarments();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createOrEditGarment([GarmentType? existing]) async {
    final result = await showGarmentFormDialog(context, existing: existing);
    if (result == null || !mounted) return;

    final provider = context.read<GarmentsProvider>();
    try {
      if (existing == null) {
        await provider.createGarment(
          name: result.name,
          unitPrice: result.unitPrice,
          category: result.category,
          iconKey: result.iconKey,
        );
        if (mounted) _showSnack('Peça "${result.name}" cadastrada.');
      } else {
        await provider.updateGarment(
          existing.id,
          name: result.name,
          unitPrice: result.unitPrice,
          category: result.category,
          iconKey: result.iconKey,
        );
        if (mounted) _showSnack('Preço de "${result.name}" atualizado.');
      }
    } catch (e) {
      if (mounted) _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _confirmDelete(GarmentType garment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Tipo de Peça'),
        content: Text(
          'Deseja excluir "${garment.name}" (${Formatters.currency(garment.unitPrice)})? Notas antigas continuarão exibindo o preço histórico.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await context.read<GarmentsProvider>().deleteGarment(garment.id);
      if (mounted) _showSnack('Peça removida do catálogo.');
    } catch (e) {
      if (mounted) _showSnack(e.toString(), isError: true);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.dangerRed : AppTheme.primaryDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GarmentsProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_garments',
        onPressed: () => _createOrEditGarment(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova Peça'),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchGarments(),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tabela de Peças e Preços',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Cadastre, edite e exclua valores unitários por tipo de peça (ex: Camisa R\$ 5,00)',
                        style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => provider.fetchGarments(search: value),
                        decoration: InputDecoration(
                          hintText: 'Buscar peça ou categoria...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    provider.fetchGarments(search: '');
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _fixedCategories.map((cat) {
                            final selected = provider.selectedCategory == cat;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(cat),
                                selected: selected,
                                onSelected: (_) => provider.fetchGarments(category: cat),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _buildBody(provider)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(GarmentsProvider provider) {
    if (provider.isLoading && provider.garments.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null && provider.garments.isEmpty) {
      return EmptyErrorState(
        icon: Icons.cloud_off_rounded,
        title: 'Erro ao carregar tabela de preços',
        message: provider.error!,
        onRetry: () => provider.fetchGarments(),
        onOpenSettings: widget.onOpenSettings,
      );
    }

    if (provider.garments.isEmpty) {
      return EmptyErrorState(
        icon: Icons.checkroom_outlined,
        title: 'Nenhuma peça cadastrada',
        message: 'Adicione tipos de peças e seus preços unitários (ex: Camisa — R\$ 5,00).',
        actionLabel: 'Adicionar Peça',
        onAction: () => _createOrEditGarment(),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isGrid = constraints.maxWidth >= 700;
        if (!isGrid) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
            itemCount: provider.garments.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, idx) => _buildGarmentCard(provider.garments[idx]),
          );
        }

        final crossAxisCount = constraints.maxWidth >= 980 ? 3 : 2;
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 112,
          ),
          itemCount: provider.garments.length,
          itemBuilder: (context, idx) => _buildGarmentCard(provider.garments[idx]),
        );
      },
    );
  }

  Widget _buildGarmentCard(GarmentType garment) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.iceCyan,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                GarmentIcons.iconFor(garment.iconKey),
                color: AppTheme.primaryTeal,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    garment.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    garment.category,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    Formatters.currency(garment.unitPrice),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryDark,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Editar preço',
              onPressed: () => _createOrEditGarment(garment),
              icon: const Icon(Icons.edit_outlined, color: AppTheme.primaryTeal),
            ),
            IconButton(
              tooltip: 'Excluir peça',
              onPressed: () => _confirmDelete(garment),
              icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.dangerRed),
            ),
          ],
        ),
      ),
    );
  }
}
