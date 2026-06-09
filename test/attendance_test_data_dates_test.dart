import 'package:attend_ease/utils/date_utils.dart';
import 'package:flutter_test/flutter_test.dart';

List<DateTime> eligibleDatesForTest({
  required Set<String> existingDates,
  required DateTime today,
}) {
  final eligible = <DateTime>[];
  for (var i = 0; i < 30; i++) {
    final day = dateOnly(today.subtract(Duration(days: i)));
    if (day.weekday == DateTime.sunday) continue;
    final dateStr = formatDateForDb(day);
    if (existingDates.contains(dateStr)) continue;
    eligible.add(day);
  }
  return eligible;
}

void main() {
  test('skips Sundays when building eligible dates', () {
    // 2026-05-24 is Sunday
    final today = DateTime(2026, 5, 24);
    final dates = eligibleDatesForTest(existingDates: {}, today: today);

    expect(dates.any((d) => d.weekday == DateTime.sunday), isFalse);
    expect(dates.length, lessThan(30));
  });

  test('skips dates that already have attendance', () {
    final today = DateTime(2026, 5, 22);
    final existing = {formatDateForDb(today)};
    final dates = eligibleDatesForTest(existingDates: existing, today: today);

    expect(dates.contains(today), isFalse);
  });
}
