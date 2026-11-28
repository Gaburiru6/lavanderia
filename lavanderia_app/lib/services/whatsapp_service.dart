import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/utils/formatters.dart';
import '../models/order.dart';

class WhatsappService {
  WhatsappService._();

  static String buildReceiptMessage(OrderDetail order, {String? customLaundryName}) {
    if (customLaundryName == null || customLaundryName.trim().isEmpty) {
      if (order.whatsappMessage.isNotEmpty) {
        return order.whatsappMessage;
      }
    }

    final brand = (customLaundryName != null && customLaundryName.trim().isNotEmpty)
        ? customLaundryName.trim()
        : 'Lavanderia AquaClean';

    final buffer = StringBuffer()
      ..writeln('🫧 *$brand*')
      ..writeln('📄 *Nota de Serviço:* ${order.code}')
      ..writeln('📅 *Data:* ${Formatters.dateTime(order.createdAt)}')
      ..writeln('👤 *Cliente:* ${order.customerName}')
      ..writeln()
      ..writeln('*Itens:*');

    for (final item in order.items) {
      buffer.writeln(
        '• ${item.quantity}x ${item.garmentName} '
        '(${Formatters.currency(item.unitPrice)}) = *${Formatters.currency(item.lineTotal)}*',
      );
    }

    buffer
      ..writeln()
      ..writeln('🧺 *Total de peças:* ${order.totalPieces}');
    if (order.discount > 0) {
      buffer
        ..writeln('💵 *Subtotal:* ${Formatters.currency(order.subtotal)}')
        ..writeln('🏷️ *Desconto:* -${Formatters.currency(order.discount)}');
    }
    buffer
      ..writeln('💰 *Valor Total:* *${Formatters.currency(order.totalAmount)}*')
      ..writeln(
        '💳 *Pagamento:* ${order.paymentStatus == 'paid' ? 'Pago ✅' : 'A pagar na retirada/entrega ⏳'}',
      );

    if (order.notes != null && order.notes!.trim().isNotEmpty) {
      buffer.writeln('📝 *Obs:* ${order.notes!.trim()}');
    }

    buffer
      ..writeln()
      ..write('Obrigado pela preferência! Qualquer dúvida estamos à disposição.');

    return buffer.toString();
  }

  static Future<bool> openWhatsApp({
    required String phone,
    required String message,
  }) async {
    final normalizedDigits = Formatters.normalizeWhatsappDigits(phone);
    final encodedText = Uri.encodeComponent(message);
    final waUrl = normalizedDigits.isNotEmpty
        ? Uri.parse('https://wa.me/$normalizedDigits?text=$encodedText')
        : Uri.parse('https://wa.me/?text=$encodedText');

    final launched = await launchUrl(
      waUrl,
      mode: LaunchMode.externalApplication,
    );
    return launched;
  }

  static Future<void> shareSystem({
    required String message,
    required String subject,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        text: message,
        subject: subject,
      ),
    );
  }

  static Future<void> copyToClipboard(String message) async {
    await Clipboard.setData(ClipboardData(text: message));
  }
}
