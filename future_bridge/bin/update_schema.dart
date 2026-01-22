import 'package:postgres/postgres.dart';

void main() async {
  print('Connecting to DB to update schema...');
  
  final conn = await Connection.open(
    Endpoint(
      host: 'ep-nameless-fog-ahsttcpd-pooler.c-3.us-east-1.aws.neon.tech',
      database: 'neondb',
      username: 'neondb_owner',
      password: 'npg_OhJc7tZfU8IK',
    ),
    settings: ConnectionSettings(
      sslMode: SslMode.require,
    ),
  );

  try {
    print('Checking/Adding columns to students table...');
    
    // Add university_name column
    try {
      await conn.execute('ALTER TABLE students ADD COLUMN university_name VARCHAR(255)');
      print('Added university_name column.');
    } catch (e) {
      if (e.toString().contains('already exists')) {
        print('Column university_name already exists.');
      } else {
        print('Error adding university_name: $e');
      }
    }

    // Add major column
    try {
      await conn.execute('ALTER TABLE students ADD COLUMN major VARCHAR(255)');
      print('Added major column.');
    } catch (e) {
      if (e.toString().contains('already exists')) {
        print('Column major already exists.');
      } else {
        print('Error adding major: $e');
      }
    }
    
    print('Schema update completed successfully.');
  } catch (e) {
    print('Schema update failed: $e');
  } finally {
    await conn.close();
  }
}
