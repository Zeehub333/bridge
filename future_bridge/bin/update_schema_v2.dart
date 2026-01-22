import 'package:postgres/postgres.dart';

void main() async {
  print('Connecting to DB to update schema v2...');
  
  // Use the same connection details as before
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
    print('Updating students table...');
    
    // Add college_name column
    try {
      await conn.execute('ALTER TABLE students ADD COLUMN college_name VARCHAR(255)');
      print('Added college_name column.');
    } catch (e) {
      if (e.toString().contains('already exists')) {
        print('Column college_name already exists.');
      } else {
        print('Error adding college_name: $e');
      }
    }

    // Add status column with default 'pending'
    try {
      await conn.execute("ALTER TABLE students ADD COLUMN status VARCHAR(20) DEFAULT 'pending'");
      print('Added status column.');
    } catch (e) {
      if (e.toString().contains('already exists')) {
        print('Column status already exists.');
      } else {
        print('Error adding status: $e');
      }
    }
    
    print('Schema update v2 completed successfully.');
  } catch (e) {
    print('Schema update failed: $e');
  } finally {
    await conn.close();
  }
}
