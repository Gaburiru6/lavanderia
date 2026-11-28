import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lavanderia_app/app.dart';
import 'package:lavanderia_app/core/utils/formatters.dart';
import 'package:lavanderia_app/models/order.dart';
import 'package:lavanderia_app/services/api_client.dart';
import 'package:lavanderia_app/services/settings_storage.dart';
import 'package:lavanderia_app/services/whatsapp_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  http.Response jsonOk(Object data, {int status = 200}) => http.Response.bytes(
        utf8.encode(jsonEncode(data)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  test('Formatters handle BRL currency, money parsing and WhatsApp phone normalization', () {
    expect(Formatters.currency(5), contains('5,00'));
    expect(Formatters.parseMoney('5,00'), 5.0);
    expect(Formatters.parseMoney('R\$ 1.234,56'), 1234.56);
    expect(Formatters.normalizeWhatsappDigits('(11) 99999-0001'), '5511999990001');
    expect(Formatters.formatPhone('11999990001'), '(11) 99999-0001');
  });

  test('WhatsappService builds formatted receipt message', () {
    final order = OrderDetail(
      id: 1,
      code: 'LAV-0001',
      customerId: 1,
      customerName: 'João Silva',
      customerPhone: '(11) 99999-0001',
      status: 'pending',
      paymentStatus: 'unpaid',
      discount: 0.0,
      subtotal: 15.0,
      totalAmount: 15.0,
      totalPieces: 3,
      createdAt: DateTime.utc(2026, 11, 27, 15, 0),
      updatedAt: DateTime.utc(2026, 11, 27, 15, 0),
      items: const [
        OrderItemModel(
          id: 1,
          garmentTypeId: 1,
          garmentName: 'Camisa',
          unitPrice: 5.0,
          quantity: 3,
          lineTotal: 15.0,
        ),
      ],
      whatsappMessage: '',
    );

    final msg = WhatsappService.buildReceiptMessage(
      order,
      customLaundryName: 'Lavanderia AquaClean',
    );
    expect(msg, contains('Lavanderia AquaClean'));
    expect(msg, contains('João Silva'));
    expect(msg, contains('3x Camisa'));
    expect(msg, contains('15,00'));
  });

  testWidgets('Login screen authenticates and navigates to Clients -> João -> Order Create', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'lavanderia_api_base_url': 'http://localhost:8000',
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = SettingsStorage(prefs);

    String? capturedAuthHeader;
    final mockHttp = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/auth/status') {
        return jsonOk({
          'needs_setup': false,
          'app_name': 'Lavanderia API',
          'laundry_display_name': 'Lavanderia AquaClean',
        });
      }
      if (path == '/api/v1/auth/login' && request.method == 'POST') {
        return jsonOk({
          'access_token': 'jwt-access-123',
          'refresh_token': 'jwt-refresh-456',
          'token_type': 'bearer',
          'expires_in': 43200,
          'user': {
            'id': 1,
            'name': 'Gabriel Admin',
            'username': 'admin',
            'role': 'admin',
            'is_active': true,
            'last_login_at': '2026-11-27T12:00:00Z',
            'created_at': '2026-11-27T12:00:00Z',
            'updated_at': '2026-11-27T12:00:00Z',
          },
        });
      }
      if (path == '/api/v1/auth/users') {
        return jsonOk([]);
      }
      capturedAuthHeader = request.headers['Authorization'];
      if (capturedAuthHeader != 'Bearer jwt-access-123') {
        return jsonOk({'detail': {'message': 'Não autorizado'}}, status: 401);
      }
      if (path == '/api/v1/dashboard') {
        return jsonOk({
          'period': '30d',
          'total_revenue': 25.0,
          'paid_revenue': 25.0,
          'pending_revenue': 0.0,
          'orders_count': 1,
          'cancelled_orders_count': 0,
          'total_pieces': 5,
          'average_ticket': 25.0,
          'active_customers_count': 1,
          'active_garments_count': 1,
          'daily_revenue': [],
          'top_garments': [],
          'top_customers': [],
          'recent_orders': [],
        });
      }
      if (path == '/api/v1/customers') {
        return jsonOk([
          {
            'id': 1,
            'name': 'João',
            'phone': '(11) 99999-0001',
            'email': null,
            'address': null,
            'notes': null,
            'is_active': true,
            'created_at': '2026-11-27T12:00:00Z',
            'updated_at': '2026-11-27T12:00:00Z',
            'orders_count': 0,
            'total_spent': 0.0,
          }
        ]);
      }
      if (path == '/api/v1/garments') {
        return jsonOk([
          {
            'id': 10,
            'name': 'Camisa',
            'unit_price': 5.0,
            'category': 'Social',
            'icon_key': 'shirt',
            'is_active': true,
            'created_at': '2026-11-27T12:00:00Z',
            'updated_at': '2026-11-27T12:00:00Z',
          }
        ]);
      }
      if (path == '/api/v1/orders' && request.method == 'GET') {
        return jsonOk([]);
      }
      return http.Response('{}', 404);
    });

    final apiClient = ApiClient(
      baseUrl: storage.loadApiUrl(),
      httpClient: mockHttp,
    );

    await tester.pumpWidget(LavanderiaApp(storage: storage, apiClient: apiClient));
    await tester.pumpAndSettle();

    // Must land on Login screen first
    expect(find.text('Entrar no Sistema'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'admin');
    await tester.enterText(find.byType(TextFormField).at(1), 'SenhaSegura123');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard de Receitas'), findsOneWidget);
    expect(capturedAuthHeader, 'Bearer jwt-access-123');

    // Switch to Clientes tab
    await tester.tap(find.text('Clientes'));
    await tester.pumpAndSettle();

    expect(find.text('João'), findsOneWidget);

    // Tap João to transition to garment quantity entry screen
    await tester.tap(find.text('João'));
    await tester.pumpAndSettle();

    expect(find.text('Lançar Peças da Nota'), findsOneWidget);
    expect(find.text('Camisa'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('qty_10')), '2');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('inc_10')));
    await tester.pumpAndSettle();

    expect(find.text('3 peça(s) selecionada(s)'), findsOneWidget);
    expect(find.textContaining('15,00'), findsWidgets);
  });
}
