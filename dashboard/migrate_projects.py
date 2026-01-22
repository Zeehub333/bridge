import psycopg2
from config import Config

def migrate():
    conn = psycopg2.connect(
        host=Config.DB_HOST,
        database=Config.DB_NAME,
        user=Config.DB_USER,
        password=Config.DB_PASSWORD,
        port=Config.DB_PORT,
        sslmode=Config.DB_SSLMODE
    )
    cur = conn.cursor()
    
    try:
        print("Creating student_projects table...")
        cur.execute("""
        CREATE TABLE IF NOT EXISTS student_projects (
            id SERIAL PRIMARY KEY,
            student_id INT REFERENCES students(user_id) ON DELETE CASCADE,
            title VARCHAR(255) NOT NULL,
            description TEXT,
            documentation_filename VARCHAR(255),
            implementation_filename VARCHAR(255),
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        );
        """)
        
        conn.commit()
        print("Migration successful!")
        
    except Exception as e:
        print(f"Migration failed: {e}")
        conn.rollback()
    finally:
        cur.close()
        conn.close()

if __name__ == "__main__":
    migrate()
