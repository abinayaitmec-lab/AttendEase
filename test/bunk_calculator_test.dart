import 'package:attend_ease/utils/bunk_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('classesCanBunk formula', () {
    expect(classesCanBunk(20, 18), 4);
    expect(classesCanBunk(20, 15), 0);
  });

  test('classesMustAttend formula', () {
    expect(classesMustAttend(20, 10), 20);
    expect(classesMustAttend(20, 14), 4);
  });

  test('attendance levels', () {
    expect(attendanceLevelForPercentage(80), AttendanceLevel.safe);
    expect(attendanceLevelForPercentage(70), AttendanceLevel.warning);
    expect(attendanceLevelForPercentage(60), AttendanceLevel.danger);
  });
}
