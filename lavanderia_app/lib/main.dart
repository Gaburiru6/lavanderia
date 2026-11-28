import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'services/api_client.dart';
import 'services/settings_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR', null);

  final prefs = await SharedPreferences.getInstance();
  final storage = SettingsStorage(prefs);
  final apiClient = ApiClient(baseUrl: storage.loadApiUrl());

  runApp(LavanderiaApp(storage: storage, apiClient: apiClient));
}
