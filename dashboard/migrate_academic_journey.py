"""
Migration script for Academic Journey feature
Adds tables for course-skill mapping, student courses, and skill evaluations
"""
import psycopg2
from config import Config

def migrate():
    conn = psycopg2.connect(
        host=Config.DB_HOST,
        database=Config.DB_NAME,
        user=Config.DB_USER,
        password=Config.DB_PASSWORD
    )
    cur = conn.cursor()
    
    try:
        # Table 1: Course-Skill Mapping
        cur.execute("""
            CREATE TABLE IF NOT EXISTS course_skills (
                id SERIAL PRIMARY KEY,
                course_id INT REFERENCES courses(id) ON DELETE CASCADE,
                skill_id INT REFERENCES skills(id) ON DELETE CASCADE,
                UNIQUE(course_id, skill_id)
            )
        """)
        print("✓ Created course_skills table")
        
        # Table 2: Student Courses (Academic Journey)
        cur.execute("""
            CREATE TABLE IF NOT EXISTS student_courses (
                id SERIAL PRIMARY KEY,
                student_id INT REFERENCES students(user_id) ON DELETE CASCADE,
                course_id INT REFERENCES courses(id) ON DELETE CASCADE,
                academic_year INT NOT NULL,
                semester INT DEFAULT 1,
                grade VARCHAR(10),
                status VARCHAR(20) DEFAULT 'completed',
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                UNIQUE(student_id, course_id)
            )
        """)
        print("✓ Created student_courses table")
        
        # Table 3: Skill Evaluations with Rubrics
        cur.execute("""
            CREATE TABLE IF NOT EXISTS skill_evaluations (
                id SERIAL PRIMARY KEY,
                company_id INT REFERENCES companies(user_id) ON DELETE CASCADE,
                student_id INT REFERENCES students(user_id) ON DELETE CASCADE,
                skill_id INT REFERENCES skills(id) ON DELETE CASCADE,
                course_id INT REFERENCES courses(id),
                level INT CHECK (level BETWEEN 1 AND 4) NOT NULL,
                criteria_scores JSONB,
                notes TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        """)
        print("✓ Created skill_evaluations table")
        
        conn.commit()
        print("\n✅ Migration completed successfully!")
        
    except Exception as e:
        conn.rollback()
        print(f"❌ Migration failed: {e}")
        raise
    finally:
        cur.close()
        conn.close()

if __name__ == "__main__":
    migrate()
