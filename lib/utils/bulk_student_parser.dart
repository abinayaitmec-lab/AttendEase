class ParsedStudentLine {
  const ParsedStudentLine({
    required this.lineNumber,
    required this.rollNumber,
    required this.name,
  });

  final int lineNumber;
  final String rollNumber;
  final String name;
}

class BulkStudentParseResult {
  const BulkStudentParseResult({
    required this.valid,
    required this.formatErrors,
  });

  final List<ParsedStudentLine> valid;
  final List<String> formatErrors;
}

/// Parses lines like `101 John` or `102 Mary Smith`.
BulkStudentParseResult parseBulkStudentText(String text) {
  final valid = <ParsedStudentLine>[];
  final formatErrors = <String>[];
  final lines = text.split(RegExp(r'\r?\n'));

  for (var i = 0; i < lines.length; i++) {
    final lineNumber = i + 1;
    final line = lines[i].trim();
    if (line.isEmpty) continue;

    final parts = line.split(RegExp(r'\s+'));
    if (parts.length < 2) {
      formatErrors.add(
        'Line $lineNumber: invalid format — use "roll_number name" (e.g. 101 John)',
      );
      continue;
    }

    final rollNumber = parts.first;
    final name = parts.sublist(1).join(' ').trim();

    if (name.isEmpty) {
      formatErrors.add('Line $lineNumber: student name is missing');
      continue;
    }

    valid.add(
      ParsedStudentLine(
        lineNumber: lineNumber,
        rollNumber: rollNumber,
        name: name,
      ),
    );
  }

  return BulkStudentParseResult(valid: valid, formatErrors: formatErrors);
}
