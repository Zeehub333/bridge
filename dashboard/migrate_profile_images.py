import psycopg2
from config import Config

def migrate():
    try:
        conn = psycopg2.connect(
            host=Config.DB_HOST,
            database=Config.DB_NAME,
            user=Config.DB_USER,
            password=Config.DB_PASSWORD,
            port=Config.DB_PORT
        )
        cur = conn.cursor()
        
        # Add profile_picture to students table
        print("Adding profile_picture to students...")
        cur.execute("""
            ALTER TABLE students 
            ADD COLUMN IF NOT EXISTS profile_picture VARCHAR(255);
        """)
        
        # Add logo and design settings to companies table
        print("Adding logo and design settings to companies...")
        cur.execute("""
            ALTER TABLE companies 
            ADD COLUMN IF NOT EXISTS logo VARCHAR(255),
            ADD COLUMN IF NOT EXISTS primary_color VARCHAR(20) DEFAULT '#3b82f6',
            ADD COLUMN IF NOT EXISTS secondary_color VARCHAR(20) DEFAULT '#1e293b';
        """)
        
        conn.commit()
        print("Migration successful!")
        cur.close()
        conn.close()
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    migrate()
