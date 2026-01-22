class Course {
  final int id;
  final String code;
  final String title;
  final int level;
  final String description;
  final String skillsCovered;

  Course({
    required this.id,
    required this.code,
    required this.title,
    required this.level,
    required this.description,
    required this.skillsCovered,
  });

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      id: map['id'],
      code: map['code'],
      title: map['title'],
      level: map['level'],
      description: map['description'] ?? '',
      skillsCovered: map['skills_covered'] ?? '',
    );
  }
}
