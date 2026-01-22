import 'package:postgres/postgres.dart';
import 'package:future_bridge/services/database_helper.dart';

void main() async {
  final dbHelper = DatabaseHelper();
  final conn = await dbHelper.connection;

  print('Starting schema update v3...');

  // 1. Users table updates
  try {
    await conn.execute("ALTER TABLE users ADD COLUMN IF NOT EXISTS address TEXT");
    print('Users table updated.');
  } catch (e) {
    print('Error updating users: $e');
  }

  // 2. Students table updates
  try {
    await conn.execute("ALTER TABLE students ADD COLUMN IF NOT EXISTS national_id VARCHAR(20)");
    await conn.execute("ALTER TABLE students ADD COLUMN IF NOT EXISTS gender VARCHAR(10)");
    await conn.execute("ALTER TABLE students ADD COLUMN IF NOT EXISTS date_of_birth DATE");
    await conn.execute("ALTER TABLE students ADD COLUMN IF NOT EXISTS phone VARCHAR(20)");
    await conn.execute("ALTER TABLE students ADD COLUMN IF NOT EXISTS address TEXT");
    await conn.execute("ALTER TABLE students ADD COLUMN IF NOT EXISTS enrollment_year INT");
    print('Students table updated.');
  } catch (e) {
    print('Error updating students: $e');
  }

  // 3. Colleges table updates
  try {
    await conn.execute("ALTER TABLE colleges ADD COLUMN IF NOT EXISTS university_name VARCHAR(255)");
    await conn.execute("ALTER TABLE colleges ADD COLUMN IF NOT EXISTS dean VARCHAR(255)");
    await conn.execute("ALTER TABLE colleges ADD COLUMN IF NOT EXISTS phone VARCHAR(20)");
    await conn.execute("ALTER TABLE colleges ADD COLUMN IF NOT EXISTS address TEXT");
    await conn.execute("ALTER TABLE colleges ADD COLUMN IF NOT EXISTS established_year INT");
    await conn.execute("ALTER TABLE colleges ADD COLUMN IF NOT EXISTS majors_list TEXT");
    print('Colleges table updated.');
  } catch (e) {
    print('Error updating colleges: $e');
  }

  // 4. Companies table updates
  try {
    await conn.execute("ALTER TABLE companies ADD COLUMN IF NOT EXISTS company_type VARCHAR(100)");
    await conn.execute("ALTER TABLE companies ADD COLUMN IF NOT EXISTS commercial_register VARCHAR(100)");
    await conn.execute("ALTER TABLE companies ADD COLUMN IF NOT EXISTS tax_number VARCHAR(100)");
    await conn.execute("ALTER TABLE companies ADD COLUMN IF NOT EXISTS phone VARCHAR(20)");
    await conn.execute("ALTER TABLE companies ADD COLUMN IF NOT EXISTS address TEXT");
    await conn.execute("ALTER TABLE companies ADD COLUMN IF NOT EXISTS established_year INT");
    await conn.execute("ALTER TABLE companies ADD COLUMN IF NOT EXISTS employees_count INT");
    await conn.execute("ALTER TABLE companies ADD COLUMN IF NOT EXISTS status VARCHAR(50) DEFAULT 'active'");
    print('Companies table updated.');
  } catch (e) {
    print('Error updating companies: $e');
  }

  print('Schema update v3 completed.');
  await dbHelper.close();
}
