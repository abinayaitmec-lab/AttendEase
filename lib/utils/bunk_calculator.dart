enum AttendanceLevel {
  safe,
  warning,
  danger,
}

class BunkCalculatorResult {
  const BunkCalculatorResult({
    required this.level,
    required this.message,
    required this.count,
  });

  final AttendanceLevel level;
  final String message;
  final int count;
}

AttendanceLevel attendanceLevelForPercentage(double percentage) {
  if (percentage >= 75) return AttendanceLevel.safe;
  if (percentage >= 65) return AttendanceLevel.warning;
  return AttendanceLevel.danger;
}

/// Classes that can be skipped while staying at or above 75%.
/// B = (A - 0.75 * T) / 0.75
int classesCanBunk(int totalHeld, int attended) {
  if (totalHeld == 0) return 0;
  final bunk = (attended - 0.75 * totalHeld) / 0.75;
  return bunk.floor().clamp(0, 9999);
}

/// Classes that must be attended to reach 75%.
/// M = (0.75 * T - A) / 0.25
int classesMustAttend(int totalHeld, int attended) {
  if (totalHeld == 0) return 0;
  final needed = (0.75 * totalHeld - attended) / 0.25;
  return needed.ceil().clamp(0, 9999);
}

BunkCalculatorResult bunkCalculatorMessage({
  required int totalHeld,
  required int attended,
  required double percentage,
}) {
  final level = attendanceLevelForPercentage(percentage);

  switch (level) {
    case AttendanceLevel.safe:
      final bunk = classesCanBunk(totalHeld, attended);
      return BunkCalculatorResult(
        level: level,
        count: bunk,
        message: bunk == 0
            ? 'You are at 75% — avoid skipping more classes.'
            : 'You can safely bunk $bunk more class${bunk == 1 ? '' : 'es'}',
      );
    case AttendanceLevel.warning:
      final must = classesMustAttend(totalHeld, attended);
      return BunkCalculatorResult(
        level: level,
        count: must,
        message:
            'You need to attend $must more class${must == 1 ? '' : 'es'} to reach 75%',
      );
    case AttendanceLevel.danger:
      final must = classesMustAttend(totalHeld, attended);
      return BunkCalculatorResult(
        level: level,
        count: must,
        message:
            'You must attend next $must class${must == 1 ? '' : 'es'} without fail',
      );
  }
}
