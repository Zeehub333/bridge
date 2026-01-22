import os

class Config:
    SECRET_KEY = os.environ.get('SECRET_KEY') or 'futurebridge-dashboard-secret-key-2026'
    
    # Database Configuration - Same as Flutter app (NeonDB)
    DB_HOST = 'ep-nameless-fog-ahsttcpd-pooler.c-3.us-east-1.aws.neon.tech'
    DB_NAME = 'neondb'
    DB_USER = 'neondb_owner'
    DB_PASSWORD = 'npg_OhJc7tZfU8IK'
    DB_PORT = 5432
    DB_SSLMODE = 'require'
    
    @staticmethod
    def get_db_uri():
        return f"postgresql://{Config.DB_USER}:{Config.DB_PASSWORD}@{Config.DB_HOST}:{Config.DB_PORT}/{Config.DB_NAME}?sslmode={Config.DB_SSLMODE}"
