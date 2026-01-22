import 'database_helper.dart';

class StudentService {
  final _db = DatabaseHelper();

  /// Get all students with their skills
  Future<List<Map<String, dynamic>>> getAllStudentsWithSkills() async {
    try {
      final result = await _db.query('''
        SELECT 
          u.id, u.full_name, u.email, u.phone,
          s.student_university_id, s.academic_level, s.bio,
          COALESCE(
            (SELECT string_agg(sk.name || ':' || ss.proficiency::text, ',')
             FROM student_skills ss
             JOIN skills sk ON ss.skill_id = sk.id
             WHERE ss.student_id = u.id), ''
          ) as skills_list
        FROM users u
        JOIN students s ON u.id = s.user_id
        WHERE u.role = 'student'
        ORDER BY u.full_name
      ''');
      
      return result.map((row) {
        final data = row.toColumnMap();
        // Parse skills_list into structured data
        final skillsStr = data['skills_list'] as String? ?? '';
        final skills = skillsStr.isEmpty ? [] : skillsStr.split(',').map((s) {
          final parts = s.split(':');
          return {'name': parts[0], 'proficiency': int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0};
        }).toList();
        data['skills'] = skills;
        return data;
      }).toList();
    } catch (e) {
      print('Get all students error: $e');
      return [];
    }
  }

  /// Get students matching specific skills (for company matching)
  Future<List<Map<String, dynamic>>> getStudentsBySkills(List<String> skillNames) async {
    if (skillNames.isEmpty) return getAllStudentsWithSkills();
    
    try {
      // Build skill filter
      final skillParams = <String, dynamic>{};
      final skillConditions = <String>[];
      for (var i = 0; i < skillNames.length; i++) {
        skillParams['skill$i'] = skillNames[i].toLowerCase();
        skillConditions.add('LOWER(sk.name) LIKE @skill$i');
      }
      
      final result = await _db.query('''
        SELECT DISTINCT
          u.id, u.full_name, u.email, u.phone,
          s.student_university_id, s.academic_level, s.bio,
          (SELECT COUNT(*) FROM student_skills WHERE student_id = u.id) as skills_count,
          (SELECT AVG(proficiency) FROM student_skills WHERE student_id = u.id) as avg_proficiency
        FROM users u
        JOIN students s ON u.id = s.user_id
        JOIN student_skills ss ON ss.student_id = u.id
        JOIN skills sk ON ss.skill_id = sk.id
        WHERE u.role = 'student' AND (${skillConditions.join(' OR ')})
        ORDER BY avg_proficiency DESC NULLS LAST
      ''', params: skillParams);
      
      // Fetch skills for each student
      final students = <Map<String, dynamic>>[];
      for (final row in result) {
        final data = row.toColumnMap();
        final studentId = data['id'];
        
        // Get skills for this student
        final skillsResult = await _db.query('''
          SELECT sk.name, ss.proficiency
          FROM student_skills ss
          JOIN skills sk ON ss.skill_id = sk.id
          WHERE ss.student_id = @studentId
          ORDER BY ss.proficiency DESC
        ''', params: {'studentId': studentId});
        
        data['skills'] = skillsResult.map((r) => r.toColumnMap()).toList();
        students.add(data);
      }
      
      return students;
    } catch (e) {
      print('Get students by skills error: $e');
      return [];
    }
  }

  /// Get students matching company industry (based on related skills)
  Future<List<Map<String, dynamic>>> getStudentsForCompany(int companyId) async {
    try {
      // First, get the company's industry
      final companyResult = await _db.query(
        'SELECT industry FROM companies WHERE user_id = @id',
        params: {'id': companyId},
      );
      
      if (companyResult.isEmpty) return getAllStudentsWithSkills();
      
      final industry = companyResult.first.toColumnMap()['industry'] as String? ?? '';
      
      // Map industry to related skills (can be expanded)
      final industrySkillsMap = {
        'Software Development': ['Flutter', 'Python', 'JavaScript', 'Java', 'PostgreSQL', 'React', 'Node.js'],
        'Data Science': ['Python', 'Machine Learning', 'Data Analysis', 'SQL', 'Statistics'],
        'Cybersecurity': ['Network Security', 'Penetration Testing', 'Linux', 'Python'],
        'Web Development': ['HTML', 'CSS', 'JavaScript', 'React', 'Node.js', 'PHP'],
        'Mobile Development': ['Flutter', 'Swift', 'Kotlin', 'React Native'],
        'Cloud Computing': ['AWS', 'Azure', 'Docker', 'Kubernetes', 'DevOps'],
        'Project Management': ['Project Management', 'Agile', 'Scrum', 'Leadership'],
      };
      
      final relatedSkills = industrySkillsMap[industry] ?? [];
      
      if (relatedSkills.isEmpty) {
        return getAllStudentsWithSkills();
      }
      
      return getStudentsBySkills(relatedSkills);
    } catch (e) {
      print('Get students for company error: $e');
      return getAllStudentsWithSkills();
    }
  }

  /// Get experience count for a student
  Future<int> getExperienceCount(int studentId) async {
    try {
      final result = await _db.query(
        'SELECT COUNT(*) as count FROM user_experiences WHERE student_id = @id',
        params: {'id': studentId},
      );
      return result.isNotEmpty ? (result.first.toColumnMap()['count'] as int? ?? 0) : 0;
    } catch (e) {
      return 0;
    }
  }
}
