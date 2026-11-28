import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/customer.dart';
import '../../state/customers_provider.dart';
import '../../widgets/customer_form_dialog.dart';
import '../../widgets/empty_error_state.dart';
import 'order_create_screen.dart';

class SelectCustomerScreen extends StatefulWidget {
  const SelectCustomerScreen({super.key});

  @override
  State<SelectCustomerScreen> createState() => _SelectCustomerScreenState();
}

class _SelectCustomerScreenState extends State<SelectCustomerScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CustomersProvider>().fetchCustomers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _quickCreateCustomer() async {
    final result = await showCustomerFormDialog(context);
    if (result == null || !mounted) return;
    try {
      final created = await context.read<CustomersProvider>().createCustomer(
            name: result.name,
            phone: result.phone,
            email: result.email,
            address: result.address,
            notes: result.notes,
          );
      if (mounted) {
        _selectAndGo(created);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.dangerRed),
        );
      }
    }
  }

  void _selectAndGo(Customer customer) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OrderCreateScreen(customer: customer)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomersProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Selecionar Cliente'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _quickCreateCustomer,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Novo Cliente'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Passo 1 de 2 — Escolha o cliente para lançar as peças',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => provider.fetchCustomers(search: value),
                      decoration: const InputDecoration(
                        hintText: 'Buscar cliente (ex: João)...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: provider.isLoading && provider.customers.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : provider.customers.isEmpty
                        ? EmptyErrorState(
                            icon: Icons.people_outline_rounded,
                            title: 'Nenhum cliente disponível',
                            message: 'Cadastre um cliente para iniciar uma nova nota.',
                            actionLabel: 'Cadastrar Cliente',
                            onAction: _quickCreateCustomer,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                            itemCount: provider.customers.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (context, idx) {
                              final customer = provider.customers[idx];
                              return Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  onTap: () => _selectAndGo(customer),
                                  leading: CircleAvatar(
                                    backgroundColor: AppTheme.iceCyan,
                                    foregroundColor: AppTheme.primaryDark,
                                    child: Text(
                                      customer.name.isNotEmpty
                                          ? customer.name[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  title: Text(
                                    customer.name,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(Formatters.formatPhone(customer.phone)),
                                  trailing: const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 16,
                                    color: AppTheme.primaryTeal,
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
