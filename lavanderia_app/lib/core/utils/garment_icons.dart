import 'package:material_ui/material_ui.dart';

class GarmentIconOption {
  final String key;
  final String label;
  final IconData icon;

  const GarmentIconOption({
    required this.key,
    required this.label,
    required this.icon,
  });
}

class GarmentIcons {
  GarmentIcons._();

  static const List<GarmentIconOption> options = [
    GarmentIconOption(key: 'shirt', label: 'Camisa', icon: Icons.checkroom_rounded),
    GarmentIconOption(key: 'pants', label: 'Calça', icon: Icons.accessibility_new_rounded),
    GarmentIconOption(key: 'suit', label: 'Terno', icon: Icons.work_outline_rounded),
    GarmentIconOption(key: 'dress', label: 'Vestido', icon: Icons.dry_cleaning_rounded),
    GarmentIconOption(key: 'bed', label: 'Cama/Edredom', icon: Icons.bed_rounded),
    GarmentIconOption(key: 'towel', label: 'Banho/Toalha', icon: Icons.layers_rounded),
    GarmentIconOption(key: 'jacket', label: 'Casaco', icon: Icons.severe_cold_rounded),
    GarmentIconOption(key: 'sparkles', label: 'Delicada', icon: Icons.auto_awesome_rounded),
    GarmentIconOption(key: 'checkroom', label: 'Geral', icon: Icons.local_laundry_service_rounded),
  ];

  static IconData iconFor(String key) {
    for (final opt in options) {
      if (opt.key == key) return opt.icon;
    }
    return Icons.local_laundry_service_rounded;
  }
}
