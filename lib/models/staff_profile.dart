import 'class_model.dart';

class StaffProfile {
  const StaffProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.classId,
    required this.className,
    this.department,
    this.college,
    this.classInfo,
  });

  final String id;
  final String name;
  final String email;
  final String? department;
  final String? college;
  final String classId;
  final String className;
  final ClassModel? classInfo;

  factory StaffProfile.fromJson(Map<String, dynamic> json) {
    final classes = json['classes'];
    String className = '';
    ClassModel? classInfo;

    if (classes is Map<String, dynamic>) {
      className = classes['name'] as String? ?? '';
      classInfo = ClassModel.fromJson(classes);
    }

    return StaffProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      department: json['department'] as String?,
      college: json['college'] as String?,
      classId: json['class_id'] as String,
      className: className,
      classInfo: classInfo,
    );
  }
}
