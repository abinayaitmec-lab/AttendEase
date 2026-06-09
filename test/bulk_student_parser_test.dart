import 'package:attend_ease/utils/bulk_student_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses valid bulk student lines', () {
    const text = '''
101 John
102 Mary Smith
103 David
''';

    final result = parseBulkStudentText(text);

    expect(result.formatErrors, isEmpty);
    expect(result.valid.length, 3);
    expect(result.valid[0].rollNumber, '101');
    expect(result.valid[0].name, 'John');
    expect(result.valid[1].name, 'Mary Smith');
  });

  test('reports invalid line format', () {
    const text = '''
101
102 Mary
''';

    final result = parseBulkStudentText(text);

    expect(result.formatErrors.length, 1);
    expect(result.formatErrors.first, contains('Line 1'));
    expect(result.valid.length, 1);
  });
}
