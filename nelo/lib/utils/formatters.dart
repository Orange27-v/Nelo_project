import 'package:intl/intl.dart';

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}

/// Formats transaction timestamp for display:
/// - If recent (today): displays time (e.g., "12:24 PM").
/// - If old (not today): displays date not time (e.g., "25 Jul" or "25 Jul 2026").
String formatTransactionTimeOrDate(Map<String, dynamic> transaction) {
  final dateStr = transaction['date'] as String?;
  final rawTime = (transaction['time'] ?? '').toString();

  if (dateStr == null || dateStr.isEmpty) return rawTime;

  final date = DateTime.tryParse(dateStr);
  if (date == null) return rawTime;

  final now = DateTime.now();
  final isToday = date.year == now.year &&
      date.month == now.month &&
      date.day == now.day;

  if (isToday) {
    return rawTime.isNotEmpty ? rawTime : DateFormat('hh:mm a').format(date);
  } else {
    if (date.year == now.year) {
      return DateFormat('dd MMM').format(date);
    } else {
      return DateFormat('dd MMM yyyy').format(date);
    }
  }
}
