import 'package:flutter/material.dart';

import 'bunk_calculator.dart';

Color attendancePercentageColor(double percentage) {
  final level = attendanceLevelForPercentage(percentage);
  switch (level) {
    case AttendanceLevel.safe:
      return Colors.greenAccent;
    case AttendanceLevel.warning:
      return Colors.amber;
    case AttendanceLevel.danger:
      return Colors.redAccent;
  }
}

String attendanceLevelLabel(double percentage) {
  final level = attendanceLevelForPercentage(percentage);
  switch (level) {
    case AttendanceLevel.safe:
      return '🟢 Safe';
    case AttendanceLevel.warning:
      return '🟡 Warning';
    case AttendanceLevel.danger:
      return '🔴 Danger';
  }
}
