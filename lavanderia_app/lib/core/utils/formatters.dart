import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final NumberFormat _brlFormatter = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
    decimalDigits: 2,
  );

  static final DateFormat _dateTimeFormatter = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _dateOnlyFormatter = DateFormat('dd/MM/yyyy');

  static String currency(num value) => _brlFormatter.format(value);

  static String dateTime(DateTime dt) => _dateTimeFormatter.format(dt.toLocal());

  static String dateOnly(DateTime dt) => _dateOnlyFormatter.format(dt.toLocal());

  /// Extracts digits and ensures Brazilian country code (55) when applicable for wa.me links.
  static String normalizeWhatsappDigits(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('55') && (digits.length == 12 || digits.length == 13)) {
      return digits;
    }
    if (digits.length == 10 || digits.length == 11) {
      return '55$digits';
    }
    return digits;
  }

  /// Formats Brazilian phone string visually when 10 or 11 digits are provided.
  static String formatPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 11) {
      return '(${digits.substring(0, 2)}) ${digits.substring(2, 7)}-${digits.substring(7)}';
    }
    if (digits.length == 10) {
      return '(${digits.substring(0, 2)}) ${digits.substring(2, 6)}-${digits.substring(6)}';
    }
    return raw.trim();
  }

  /// Parses Brazilian or standard decimal string (e.g., "5,00" or "5.00" -> 5.0).
  static double? parseMoney(String input) {
    final cleaned = input
        .replaceAll('R\$', '')
        .replaceAll(' ', '')
        .trim();
    if (cleaned.isEmpty) return null;

    String normalized = cleaned;
    if (cleaned.contains(',') && cleaned.contains('.')) {
      normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
    } else if (cleaned.contains(',')) {
      normalized = cleaned.replaceAll(',', '.');
    }
    return double.tryParse(normalized);
  }
}
