import psycopg2

conn = psycopg2.connect(
    host='ep-nameless-fog-ahsttcpd-pooler.c-3.us-east-1.aws.neon.tech',
    database='neondb',
    user='neondb_owner',
    password='npg_OhJc7tZfU8IK',
    port=5432,
    sslmode='require'
)
cur = conn.cursor()

# Create Learning Outcomes table
cur.execute("""
    CREATE TABLE IF NOT EXISTS learning_outcomes (
        id SERIAL PRIMARY KEY,
        college_id INT REFERENCES colleges(user_id) ON DELETE CASCADE,
        course_id INT REFERENCES courses(id) ON DELETE CASCADE,
        title VARCHAR(255) NOT NULL,
        description TEXT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
""")
print("✓ Created learning_outcomes table")

# Create Outcome-Skills mapping
cur.execute("""
    CREATE TABLE IF NOT EXISTS outcome_skills (
        outcome_id INT REFERENCES learning_outcomes(id) ON DELETE CASCADE,
        skill_id INT REFERENCES skills(id) ON DELETE CASCADE,
        PRIMARY KEY (outcome_id, skill_id)
    )
""")
print("✓ Created outcome_skills table")

# Create Course-Skills mapping
cur.execute("""
    CREATE TABLE IF NOT EXISTS course_skills (
        course_id INT REFERENCES courses(id) ON DELETE CASCADE,
        skill_id INT REFERENCES skills(id) ON DELETE CASCADE,
        PRIMARY KEY (course_id, skill_id)
    )
""")
print("✓ Created course_skills table")

# Create Notifications table
cur.execute("""
    CREATE TABLE IF NOT EXISTS notifications (
        id SERIAL PRIMARY KEY,
        sender_id INT REFERENCES users(id) ON DELETE CASCADE,
        sender_role VARCHAR(50),
        recipient_type VARCHAR(50),
        recipient_id INT,
        title VARCHAR(255) NOT NULL,
        message TEXT NOT NULL,
        is_read BOOLEAN DEFAULT FALSE,
        is_archived BOOLEAN DEFAULT FALSE,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
""")
print("✓ Created notifications table")

# Add college_id column to jobs if not exists (for college-posted jobs)
cur.execute("""
    DO $$ 
    BEGIN
        IF NOT EXISTS (
            SELECT 1 FROM information_schema.columns 
            WHERE table_name = 'jobs' AND column_name = 'college_id'
        ) THEN
            ALTER TABLE jobs ADD COLUMN college_id INT REFERENCES colleges(user_id);
        END IF;
    END $$
""")
print("✓ Added college_id to jobs table")

conn.commit()
cur.close()
conn.close()
print("\n✅ Database migration completed successfully!")
