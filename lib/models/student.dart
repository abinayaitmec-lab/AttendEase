class Student {
  const Student({
    required this.id,
    required this.name,
    required this.rollNumber,
    required this.classId,
  });

  final String id;
  final String name;
  final String rollNumber;
  final String classId;

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'] as String,
      name: json['name'] as String,
      rollNumber: json['roll_number'] as String,
      classId: json['class_id'] as String,
    );
  }

  Map<String, dynamic> toInsertJson() => {
        'name': name,
        'roll_number': rollNumber,
        'class_id': classId,
      };
}
