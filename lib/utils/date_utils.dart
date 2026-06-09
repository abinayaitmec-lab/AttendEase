import 'package:intl/intl.dart';

String formatDateForDb(DateTime date) {
  final local = DateTime(date.year, date.month, date.day);
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String formatDisplayDate(DateTime date) {
  return DateFormat('EEEE, d MMMM yyyy').format(date);
}

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
