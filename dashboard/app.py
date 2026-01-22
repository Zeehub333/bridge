from flask import Flask, render_template, request, redirect, url_for, session, flash, jsonify, send_from_directory
import psycopg2
from psycopg2.extras import RealDictCursor
from config import Config
from functools import wraps
from openpyxl import load_workbook
import io
import os
import base64
import qrcode
import json
from werkzeug.utils import secure_filename

app = Flask(__name__)
app.config.from_object(Config)

# ============== LOCALIZATION ==============
LOCALES_PATH = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'locales')
TRANSLATIONS = {}

def load_translations():
    """Load all translation files from locales folder"""
    global TRANSLATIONS
    for lang in ['ar', 'en']:
        filepath = os.path.join(LOCALES_PATH, f'{lang}.json')
        if os.path.exists(filepath):
            with open(filepath, 'r', encoding='utf-8') as f:
                TRANSLATIONS[lang] = json.load(f)

def get_locale():
    """Get current locale from session, cookie, or default to Arabic"""
    return session.get('lang', request.cookies.get('lang', 'ar'))

def t(key, default=None):
    """Translate a key using dot notation (e.g., 'common.save')"""
    lang = get_locale()
    if lang not in TRANSLATIONS:
        lang = 'ar'
    
    keys = key.split('.')
    value = TRANSLATIONS.get(lang, {})
    for k in keys:
        if isinstance(value, dict):
            value = value.get(k)
        else:
            return default or key
    return value if value else (default or key)

# Load translations on startup
load_translations()

# Make translation function available in templates
@app.context_processor
def inject_translation():
    return dict(t=t, get_locale=get_locale)

@app.route('/set-language/<lang>')
def set_language(lang):
    """Set the user's preferred language"""
    if lang in ['ar', 'en']:
        session['lang'] = lang
        response = redirect(request.referrer or url_for('index'))
        response.set_cookie('lang', lang, max_age=365*24*60*60)
        return response
    return redirect(url_for('index'))
# ==========================================

# File Upload Configuration
UPLOAD_FOLDER = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'static', 'uploads', 'projects')
ALLOWED_DOC_EXTENSIONS = {'pdf'}
ALLOWED_IMPL_EXTENSIONS = {'zip'}
os.makedirs(UPLOAD_FOLDER, exist_ok=True)
app.config['UPLOAD_FOLDER'] = UPLOAD_FOLDER
app.config['MAX_CONTENT_LENGTH'] = 50 * 1024 * 1024  # 50MB max

def allowed_file(filename, allowed_extensions):
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in allowed_extensions

# Import and register company routes
from company_routes import register_company_routes

# ============== ADMIN CREDENTIALS ==============
ADMIN_EMAIL = 'admin@futurebridge.com'
ADMIN_PASSWORD = 'admin123'
ADMIN_NAME = 'مدير النظام'
# ===============================================

def get_db_connection():
    return psycopg2.connect(
        host=Config.DB_HOST,
        database=Config.DB_NAME,
        user=Config.DB_USER,
        password=Config.DB_PASSWORD,
        port=Config.DB_PORT,
        sslmode=Config.DB_SSLMODE,
        cursor_factory=RealDictCursor
    )

def login_required(f):
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if 'user_id' not in session:
            return redirect(url_for('login'))
        return f(*args, **kwargs)
    return decorated_function

def admin_required(f):
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if 'user_id' not in session:
            return redirect(url_for('login'))
        if session.get('user_role') != 'admin':
            flash('ليس لديك صلاحية الوصول لهذه الصفحة', 'error')
            return redirect(url_for('my_dashboard'))
        return f(*args, **kwargs)
    return decorated_function

def student_required(f):
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if 'user_id' not in session:
            return redirect(url_for('login'))
        if session.get('user_role') != 'student':
            flash('هذه الصفحة للطلاب فقط', 'error')
            return redirect(url_for('my_dashboard'))
        return f(*args, **kwargs)
    return decorated_function

# Register company dashboard routes
register_company_routes(app, get_db_connection)

def college_required(f):
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if 'user_id' not in session:
            return redirect(url_for('login'))
        if session.get('user_role') != 'college':
            flash('هذه الصفحة للكليات فقط', 'error')
            return redirect(url_for('my_dashboard'))
        return f(*args, **kwargs)
    return decorated_function

@app.route('/')
def index():
    if 'user_id' in session:
        role = session.get('user_role')
        if role == 'admin':
            return redirect(url_for('admin_dashboard'))
        elif role == 'college':
            return redirect(url_for('college_dashboard'))
        elif role == 'company':
            return redirect(url_for('company_home'))
        else:
            return redirect(url_for('my_dashboard'))
    return redirect(url_for('login'))

@app.route('/login', methods=['GET', 'POST'])
def login():
    if request.method == 'POST':
        email = request.form.get('email')
        password = request.form.get('password')
        
        if email == ADMIN_EMAIL and password == ADMIN_PASSWORD:
            session['user_id'] = 0
            session['user_name'] = ADMIN_NAME
            session['user_role'] = 'admin'
            session['user_email'] = ADMIN_EMAIL
            return redirect(url_for('admin_dashboard'))
        
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            cur.execute(
                "SELECT id, full_name, role, email FROM users WHERE email = %s AND password_hash = %s",
                (email, password)
            )
            user = cur.fetchone()
            
            if user:
                session['user_id'] = user['id']
                session['user_name'] = user['full_name']
                session['user_role'] = user['role']
                session['user_email'] = user['email']
                session['profile_image'] = None # Default
                
                if user['role'] == 'college':
                    cur.execute("SELECT college_name FROM colleges WHERE user_id = %s", (user['id'],))
                    college = cur.fetchone()
                    if college:
                        session['college_name'] = college['college_name']
                    # College doesn't have a specific logo column in simplified schema, stay default
                    cur.close()
                    conn.close()
                    return redirect(url_for('college_dashboard'))

                elif user['role'] == 'company':
                    cur.execute("SELECT company_name, logo FROM companies WHERE user_id = %s", (user['id'],))
                    company = cur.fetchone()
                    if company:
                        session['company_name'] = company['company_name']
                        session['profile_image'] = company['logo']
                    cur.close()
                    conn.close()
                    return redirect(url_for('company_home'))

                elif user['role'] == 'student':
                    cur.execute("SELECT major, academic_level, status, profile_picture FROM students WHERE user_id = %s", (user['id'],))
                    student = cur.fetchone()
                    if student:
                        session['student_major'] = student['major']
                        session['student_level'] = student['academic_level']
                        session['student_status'] = student['status']
                        session['profile_image'] = student['profile_picture']
                
                cur.close()
                conn.close()
                return redirect(url_for('my_dashboard'))
            else:
                flash('البريد الإلكتروني أو كلمة المرور غير صحيحة', 'error')
            
            # Ensure connection is closed if we didn't redirect
            if not cur.closed: cur.close()
            if not conn.closed: conn.close()
        except Exception as e:
            flash(f'خطأ في الاتصال بقاعدة البيانات: {str(e)}', 'error')
    
    return render_template('login.html')

@app.route('/logout')
def logout():
    session.clear()
    flash('تم تسجيل الخروج بنجاح', 'success')
    return redirect(url_for('login'))

# ============== STUDENT DASHBOARD ==============
@app.route('/my-dashboard')
@login_required
def my_dashboard():
    role = session.get('user_role')
    if role == 'admin':
        return redirect(url_for('admin_dashboard'))
    elif role == 'college':
        return redirect(url_for('college_dashboard'))
    elif role == 'student':
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            # Get student data
            cur.execute("""
                SELECT u.*, s.major, s.academic_level, s.status, s.bio
                FROM users u
                JOIN students s ON u.id = s.user_id
                WHERE u.id = %s
            """, (session['user_id'],))
            student = cur.fetchone()
            
            # Get skills count
            cur.execute("SELECT COUNT(*) as count FROM student_skills WHERE student_id = %s", (session['user_id'],))
            skills_count = cur.fetchone()['count']
            
            # Get experience count
            cur.execute("SELECT COUNT(*) as count FROM user_experiences WHERE student_id = %s", (session['user_id'],))
            exp_count = cur.fetchone()['count']
            
            cur.close()
            conn.close()
            
            return render_template('student/dashboard.html', student=student, skills_count=skills_count, exp_count=exp_count)
        except Exception as e:
            flash(f'خطأ: {str(e)}', 'error')
            return render_template('student/dashboard.html', student=None, skills_count=0, exp_count=0)
    elif role == 'company':
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            # Get company industry
            cur.execute("SELECT industry FROM companies WHERE user_id = %s", (session['user_id'],))
            company_data = cur.fetchone()
            industry = company_data['industry'] if company_data else ''
            
            # Map industry to related skills
            industry_skills_map = {
                'Software Development': ['Flutter', 'Python', 'JavaScript', 'Java', 'PostgreSQL', 'React', 'Node.js'],
                'Data Science': ['Python', 'Machine Learning', 'Data Analysis', 'SQL', 'Statistics'],
                'Cybersecurity': ['Network Security', 'Penetration Testing', 'Linux', 'Python'],
                'Web Development': ['HTML', 'CSS', 'JavaScript', 'React', 'Node.js', 'PHP'],
                'Mobile Development': ['Flutter', 'Swift', 'Kotlin', 'React Native'],
                'Cloud Computing': ['AWS', 'Azure', 'Docker', 'Kubernetes', 'DevOps'],
                'Project Management': ['Project Management', 'Agile', 'Scrum', 'Leadership'],
            }
            related_skills = industry_skills_map.get(industry, [])
            
            # Get students with matched skills
            if related_skills:
                placeholders = ','.join(['%s'] * len(related_skills))
                cur.execute(f"""
                    SELECT DISTINCT u.id, u.full_name, u.email, u.phone,
                           s.academic_level, s.bio,
                           (SELECT COUNT(*) FROM student_skills WHERE student_id = u.id) as skills_count,
                           (SELECT AVG(proficiency) FROM student_skills WHERE student_id = u.id) as avg_proficiency
                    FROM users u
                    JOIN students s ON u.id = s.user_id
                    JOIN student_skills ss ON ss.student_id = u.id
                    JOIN skills sk ON ss.skill_id = sk.id
                    WHERE u.role = 'student' AND LOWER(sk.name) IN ({placeholders.lower()})
                    ORDER BY avg_proficiency DESC NULLS LAST
                    LIMIT 20
                """, tuple(skill.lower() for skill in related_skills))
            else:
                cur.execute("""
                    SELECT u.id, u.full_name, u.email, u.phone,
                           s.academic_level, s.bio,
                           (SELECT COUNT(*) FROM student_skills WHERE student_id = u.id) as skills_count,
                           (SELECT AVG(proficiency) FROM student_skills WHERE student_id = u.id) as avg_proficiency
                    FROM users u
                    JOIN students s ON u.id = s.user_id
                    WHERE u.role = 'student'
                    ORDER BY u.full_name
                    LIMIT 20
                """)
            
            students = cur.fetchall()
            
            # Get skills for each student
            students_with_skills = []
            for student in students:
                cur.execute("""
                    SELECT sk.name, ss.proficiency
                    FROM student_skills ss
                    JOIN skills sk ON ss.skill_id = sk.id
                    WHERE ss.student_id = %s
                    ORDER BY ss.proficiency DESC
                    LIMIT 6
                """, (student['id'],))
                student_dict = dict(student)
                student_dict['skills'] = cur.fetchall()
                students_with_skills.append(student_dict)
            
            cur.close()
            conn.close()
            
            return render_template('user/company_dashboard.html', 
                                   students=students_with_skills, 
                                   industry=industry,
                                   total_students=len(students_with_skills))
        except Exception as e:
            flash(f'خطأ: {str(e)}', 'error')
            return render_template('user/company_dashboard.html', students=[], industry='', total_students=0)
    return redirect(url_for('login'))

@app.route('/student/profile', methods=['GET', 'POST'])
@student_required
def student_profile():
    if request.method == 'POST':
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            # Update users table
            cur.execute(
                "UPDATE users SET full_name = %s, phone = %s WHERE id = %s",
                (request.form.get('full_name'), request.form.get('phone'), session['user_id'])
            )
            # Update students table with bio
            cur.execute(
                "UPDATE students SET bio = %s WHERE user_id = %s",
                (request.form.get('bio'), session['user_id'])
            )
            conn.commit()
            session['user_name'] = request.form.get('full_name')
            cur.close()
            conn.close()
            flash('تم حفظ التغييرات بنجاح', 'success')
        except Exception as e:
            flash(f'خطأ: {str(e)}', 'error')
        return redirect(url_for('student_profile'))
    
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT u.*, s.major, s.academic_level, s.status, s.bio, s.profile_picture
            FROM users u
            JOIN students s ON u.id = s.user_id
            WHERE u.id = %s
        """, (session['user_id'],))
        student = cur.fetchone()
        cur.close()
        conn.close()
        return render_template('student/profile.html', student=student)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('student/profile.html', student=None)

@app.route('/student/profile/upload-picture', methods=['POST'])
@student_required
def student_upload_picture():
    if 'picture' not in request.files:
        flash('لم يتم اختيار صورة', 'error')
        return redirect(url_for('student_profile'))
    
    file = request.files['picture']
    if file.filename == '':
        flash('لم يتم اختيار صورة', 'error')
        return redirect(url_for('student_profile'))
    
    if file and file.filename.lower().endswith(('.png', '.jpg', '.jpeg', '.gif')):
        filename = f"student_{session['user_id']}_{secure_filename(file.filename)}"
        upload_path = os.path.join(app.root_path, 'static', 'uploads', 'profiles')
        os.makedirs(upload_path, exist_ok=True)
        file.save(os.path.join(upload_path, filename))
        
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            cur.execute("UPDATE students SET profile_picture = %s WHERE user_id = %s", (filename, session['user_id']))
            conn.commit()
            cur.close()
            conn.close()
            flash('تم تحديث الصورة بنجاح', 'success')
        except Exception as e:
            flash(f'خطأ: {str(e)}', 'error')
    else:
        flash('صيغة الصورة غير مدعومة (PNG, JPG, GIF فقط)', 'error')
    
    return redirect(url_for('student_profile'))

@app.route('/student/skills')
@student_required
def student_skills():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT s.id, s.name, ss.proficiency
            FROM student_skills ss
            JOIN skills s ON ss.skill_id = s.id
            WHERE ss.student_id = %s
            ORDER BY ss.proficiency DESC
        """, (session['user_id'],))
        skills = cur.fetchall()
        
        cur.execute("SELECT id, name FROM skills ORDER BY name")
        all_skills = cur.fetchall()
        
        cur.close()
        conn.close()
        return render_template('student/skills.html', skills=skills, all_skills=all_skills)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('student/skills.html', skills=[], all_skills=[])

@app.route('/student/skills/add', methods=['POST'])
@student_required
def add_skill():
    try:
        skill_name = request.form.get('skill_name')
        proficiency = int(request.form.get('proficiency', 50))
        is_new = request.form.get('is_new') == 'true'
        
        conn = get_db_connection()
        cur = conn.cursor()
        
        if is_new and skill_name:
            cur.execute("INSERT INTO skills (name) VALUES (%s) ON CONFLICT (name) DO NOTHING RETURNING id", (skill_name,))
            result = cur.fetchone()
            if result:
                skill_id = result['id']
            else:
                cur.execute("SELECT id FROM skills WHERE name = %s", (skill_name,))
                skill_id = cur.fetchone()['id']
        else:
            skill_id = int(request.form.get('skill_id'))
        
        cur.execute(
            "INSERT INTO student_skills (student_id, skill_id, proficiency) VALUES (%s, %s, %s) ON CONFLICT DO NOTHING",
            (session['user_id'], skill_id, proficiency)
        )
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت إضافة المهارة بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('student_skills'))

@app.route('/student/skills/delete/<int:skill_id>', methods=['POST'])
@student_required
def delete_skill(skill_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("DELETE FROM student_skills WHERE student_id = %s AND skill_id = %s", (session['user_id'], skill_id))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف المهارة', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('student_skills'))

@app.route('/student/experience')
@student_required
def student_experience():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT * FROM user_experiences
            WHERE student_id = %s
            ORDER BY start_date DESC
        """, (session['user_id'],))
        experiences = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('student/experience.html', experiences=experiences)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('student/experience.html', experiences=[])

@app.route('/student/experience/add', methods=['POST'])
@student_required
def add_experience():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO user_experiences (student_id, title, company_name, start_date, end_date, description)
            VALUES (%s, %s, %s, %s, %s, %s)
        """, (
            session['user_id'],
            request.form.get('title'),
            request.form.get('company_name'),
            request.form.get('start_date') or None,
            request.form.get('end_date') or None,
            request.form.get('description')
        ))
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت إضافة الخبرة بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('student_experience'))

@app.route('/student/experience/delete/<int:exp_id>', methods=['POST'])
@student_required
def delete_experience(exp_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("DELETE FROM user_experiences WHERE id = %s AND student_id = %s", (exp_id, session['user_id']))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف الخبرة', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('student_experience'))

@app.route('/student/cv')
@student_required
def student_cv():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        
        # Get student info
        cur.execute("SELECT * FROM users WHERE id = %s", (session['user_id'],))
        student = cur.fetchone()
        
        # Get skills
        cur.execute("""
            SELECT s.name, ss.proficiency
            FROM student_skills ss
            JOIN skills s ON ss.skill_id = s.id
            WHERE ss.student_id = %s
            ORDER BY ss.proficiency DESC
        """, (session['user_id'],))
        skills = cur.fetchall()
        
        # Get experiences
        cur.execute("""
            SELECT * FROM user_experiences
            WHERE student_id = %s
            ORDER BY start_date DESC
        """, (session['user_id'],))
        experiences = cur.fetchall()
        
        cur.close()
        conn.close()
        return render_template('student/cv.html', student=student, skills=skills, experiences=experiences)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('student/cv.html', student=None, skills=[], experiences=[])

@app.route('/project/shared/<int:project_id>')
def public_project(project_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT p.*, s.full_name as student_name 
            FROM student_projects p
            JOIN students st ON p.student_id = st.user_id
            JOIN users s ON st.user_id = s.id
            WHERE p.id = %s
        """, (project_id,))
        project = cur.fetchone()
        cur.close()
        conn.close()
        
        if not project:
            return render_template('public/404.html'), 404
            
        return render_template('public/project.html', project=project)
    except Exception as e:
        return str(e), 500

@app.route('/student/shared/<int:user_id>')
def public_profile(user_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        
        cur.execute("""
            SELECT u.*, s.major, s.academic_level, s.status, s.bio, s.university_name, s.college_name
            FROM users u
            JOIN students s ON u.id = s.user_id
            WHERE u.id = %s AND u.role = 'student'
        """, (user_id,))
        student = cur.fetchone()
        
        if not student:
            cur.close()
            conn.close()
            return render_template('public/404.html'), 404

        cur.execute("""
            SELECT s.name, ss.proficiency
            FROM student_skills ss
            JOIN skills s ON ss.skill_id = s.id
            WHERE ss.student_id = %s
            ORDER BY ss.proficiency DESC
        """, (user_id,))
        skills = cur.fetchall()
        
        cur.execute("""
            SELECT * FROM user_experiences
            WHERE student_id = %s
            ORDER BY start_date DESC
        """, (user_id,))
        experiences = cur.fetchall()
        
        cur.execute("""
            SELECT * FROM student_projects
            WHERE student_id = %s
            ORDER BY created_at DESC
        """, (user_id,))
        projects = cur.fetchall()

        cur.close()
        conn.close()
        
        return render_template('public/profile.html', student=student, skills=skills, experiences=experiences, projects=projects)
    except Exception as e:
        return str(e), 500

def generate_qr_base64(data):
    qr = qrcode.QRCode(version=1, box_size=10, border=5)
    qr.add_data(data)
    qr.make(fit=True)
    img = qr.make_image(fill_color="black", back_color="white")
    buffered = io.BytesIO()
    img.save(buffered)
    return base64.b64encode(buffered.getvalue()).decode()

@app.route('/student/cv/download')
@student_required
def download_cv():
    from flask import make_response
    template = request.args.get('template', '1')
    
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        
        cur.execute("SELECT * FROM users WHERE id = %s", (session['user_id'],))
        student = cur.fetchone()
        
        cur.execute("""
            SELECT s.name, ss.proficiency
            FROM student_skills ss
            JOIN skills s ON ss.skill_id = s.id
            WHERE ss.student_id = %s
            ORDER BY ss.proficiency DESC
        """, (session['user_id'],))
        skills = cur.fetchall()
        
        cur.execute("""
            SELECT * FROM user_experiences
            WHERE student_id = %s
            ORDER BY start_date DESC
        """, (session['user_id'],))
        experiences = cur.fetchall()

        cur.execute("""
            SELECT * FROM student_projects
            WHERE student_id = %s
            ORDER BY created_at DESC
        """, (session['user_id'],))
        projects = cur.fetchall()
        
        cur.close()
        conn.close()
        
        # Generate QR Codes
        base_url = request.url_root.rstrip('/')
        profile_url = f"{base_url}/student/shared/{session['user_id']}"
        profile_qr = generate_qr_base64(profile_url)
        
        # Add project QRs
        projects_with_qr = []
        for p in projects:
            p_dict = dict(p)
            project_url = f"{base_url}/project/shared/{p['id']}"
            p_dict['qr_code'] = generate_qr_base64(project_url)
            p_dict['public_url'] = project_url
            projects_with_qr.append(p_dict)

        # Generate the HTML content
        html_content = render_template(f'student/cv_template_{template}.html', 
                                        student=student, skills=skills, experiences=experiences,
                                        projects=projects_with_qr, profile_qr=profile_qr, profile_url=profile_url)
        
        response = make_response(html_content)
        response.headers['Content-Type'] = 'text/html; charset=utf-8'
        response.headers['Content-Disposition'] = f'attachment; filename=CV_{student["full_name"] if student else "student"}.html'
        return response
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return redirect(url_for('student_cv'))

@app.route('/student/jobs')
@student_required
def student_jobs():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT j.*, c.company_name
            FROM jobs j
            JOIN companies c ON j.company_id = c.user_id
            ORDER BY j.created_at DESC
        """)
        jobs = cur.fetchall()
        
        # Get applied jobs
        cur.execute("SELECT job_id FROM job_applications WHERE student_id = %s", (session['user_id'],))
        applied = [r['job_id'] for r in cur.fetchall()]
        
        cur.close()
        conn.close()
        return render_template('student/jobs.html', jobs=jobs, applied=applied)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('student/jobs.html', jobs=[], applied=[])

@app.route('/student/projects')
@student_required
def student_projects():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT * FROM student_projects
            WHERE student_id = %s
            ORDER BY created_at DESC
        """, (session['user_id'],))
        projects = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('student/projects.html', projects=projects)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('student/projects.html', projects=[])

@app.route('/student/projects/add', methods=['POST'])
@student_required
def add_project():
    try:
        title = request.form.get('title')
        description = request.form.get('description')
        
        if not title:
            flash('اسم المشروع مطلوب', 'error')
            return redirect(url_for('student_projects'))

        doc_file = request.files.get('documentation')
        impl_file = request.files.get('implementation')
        
        doc_filename = None
        impl_filename = None
        
        if doc_file and doc_file.filename and allowed_file(doc_file.filename, ALLOWED_DOC_EXTENSIONS):
            filename = secure_filename(doc_file.filename)
            unique_name = f"doc_{session['user_id']}_{filename}"
            doc_file.save(os.path.join(app.config['UPLOAD_FOLDER'], unique_name))
            doc_filename = unique_name
            
        if impl_file and impl_file.filename and allowed_file(impl_file.filename, ALLOWED_IMPL_EXTENSIONS):
            filename = secure_filename(impl_file.filename)
            unique_name = f"impl_{session['user_id']}_{filename}"
            impl_file.save(os.path.join(app.config['UPLOAD_FOLDER'], unique_name))
            impl_filename = unique_name

        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO student_projects (student_id, title, description, documentation_filename, implementation_filename)
            VALUES (%s, %s, %s, %s, %s)
        """, (session['user_id'], title, description, doc_filename, impl_filename))
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت إضافة المشروع بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('student_projects'))

@app.route('/student/projects/delete/<int:project_id>', methods=['POST'])
@student_required
def delete_project(project_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        
        # Get filenames to delete from disk
        cur.execute("SELECT documentation_filename, implementation_filename FROM student_projects WHERE id = %s AND student_id = %s", 
                   (project_id, session['user_id']))
        project = cur.fetchone()
        
        if project:
            if project['documentation_filename']:
                try:
                    os.remove(os.path.join(app.config['UPLOAD_FOLDER'], project['documentation_filename']))
                except OSError:
                    pass
            if project['implementation_filename']:
                try:
                    os.remove(os.path.join(app.config['UPLOAD_FOLDER'], project['implementation_filename']))
                except OSError:
                    pass
        
        cur.execute("DELETE FROM student_projects WHERE id = %s AND student_id = %s", (project_id, session['user_id']))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف المشروع', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('student_projects'))

@app.route('/student/projects/download/<int:project_id>/<file_type>')
@student_required
def download_project_file(project_id, file_type):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("SELECT documentation_filename, implementation_filename FROM student_projects WHERE id = %s AND student_id = %s", 
                   (project_id, session['user_id']))
        project = cur.fetchone()
        cur.close()
        conn.close()
        
        if project:
            filename = None
            if file_type == 'doc':
                filename = project['documentation_filename']
            elif file_type == 'impl':
                filename = project['implementation_filename']
                
            if filename:
                return send_from_directory(app.config['UPLOAD_FOLDER'], filename, as_attachment=True)
        
        flash('الملف غير موجود', 'error')
        return redirect(url_for('student_projects'))
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return redirect(url_for('student_projects'))

# ============== MESSAGES API ==============

def get_user_display_info(user_id):
    """Helper to get user name and image based on role"""
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        
        # Get base user info
        cur.execute("SELECT full_name, role FROM users WHERE id = %s", (user_id,))
        user = cur.fetchone()
        
        if not user:
            return {'name': 'Unknown', 'image': None, 'role': 'unknown'}
            
        name = user['full_name']
        image = None
        role = user['role']
        
        if role == 'student':
            cur.execute("SELECT profile_picture FROM students WHERE user_id = %s", (user_id,))
            res = cur.fetchone()
            if res: image = res['profile_picture']
        elif role == 'company':
            cur.execute("SELECT logo FROM companies WHERE user_id = %s", (user_id,))
            res = cur.fetchone()
            if res: image = res['logo']
            
        cur.close()
        conn.close()
        return {'name': name, 'image': image, 'role': role}
    except:
        return {'name': 'Unknown', 'image': None, 'role': 'unknown'}

@app.route('/api/messages/contacts')
@login_required
def get_contacts():
    try:
        user_id = session['user_id']
        conn = get_db_connection()
        cur = conn.cursor()
        
        # Get list of users we have interacted with
        cur.execute("""
            SELECT DISTINCT 
                CASE WHEN sender_id = %s THEN recipient_id ELSE sender_id END as contact_id,
                MAX(created_at) as last_msg_time
            FROM messages
            WHERE sender_id = %s OR recipient_id = %s
            GROUP BY contact_id
            ORDER BY last_msg_time DESC
        """, (user_id, user_id, user_id))
        
        contacts_raw = cur.fetchall()
        contacts = []
        
        for contact in contacts_raw:
            c_id = contact['contact_id']
            info = get_user_display_info(c_id)
            
            # Get last message content and unread count
            cur.execute("""
                SELECT content, sender_id, created_at, is_read 
                FROM messages 
                WHERE (sender_id = %s AND recipient_id = %s) OR (sender_id = %s AND recipient_id = %s)
                ORDER BY created_at DESC LIMIT 1
            """, (user_id, c_id, c_id, user_id))
            last_msg = cur.fetchone()
            
            cur.execute("""
                SELECT COUNT(*) as count 
                FROM messages 
                WHERE recipient_id = %s AND sender_id = %s AND is_read = FALSE
            """, (user_id, c_id))
            unread = cur.fetchone()['count']
            
            contacts.append({
                'id': c_id,
                'name': info['name'],
                'image': info['image'],
                'role': info['role'],
                'last_message': last_msg['content'] if last_msg else '',
                'time': last_msg['created_at'].strftime('%H:%M') if last_msg else '',
                'timestamp': last_msg['created_at'].isoformat() if last_msg else '',
                'unread': unread
            })
            
        cur.close()
        conn.close()
        return jsonify(contacts)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/messages/chat/<int:other_id>')
@login_required
def get_chat(other_id):
    try:
        user_id = session['user_id']
        conn = get_db_connection()
        cur = conn.cursor()
        
        # Mark messages as read
        cur.execute("""
            UPDATE messages 
            SET is_read = TRUE 
            WHERE recipient_id = %s AND sender_id = %s
        """, (user_id, other_id))
        conn.commit()
        
        # Get messages
        cur.execute("""
            SELECT * FROM messages 
            WHERE (sender_id = %s AND recipient_id = %s) 
               OR (sender_id = %s AND recipient_id = %s)
            ORDER BY created_at ASC
        """, (user_id, other_id, other_id, user_id))
        
        messages = cur.fetchall()
        cur.close()
        conn.close()
        
        return jsonify([dict(m) for m in messages])
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/messages/send', methods=['POST'])
@login_required
def send_message():
    try:
        data = request.json
        recipient_id = data.get('recipient_id')
        content = data.get('content')
        
        if not recipient_id or not content:
            return jsonify({'error': 'Missing data'}), 400
            
        conn = get_db_connection()
        cur = conn.cursor()
        
        cur.execute("""
            INSERT INTO messages (sender_id, recipient_id, content)
            VALUES (%s, %s, %s)
            RETURNING id, created_at
        """, (session['user_id'], recipient_id, content))
        
        msg = cur.fetchone()
        conn.commit()
        cur.close()
        conn.close()
        
        return jsonify({
            'success': True,
            'id': msg['id'],
            'created_at': msg['created_at']
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/users/search')
@login_required
def search_users():
    """Search for users to start a chat with"""
    query = request.args.get('q', '')
    if len(query) < 2:
        return jsonify([])
        
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT id, full_name, role, email FROM users 
            WHERE full_name ILIKE %s AND id != %s
            LIMIT 10
        """, (f'%{query}%', session['user_id']))
        users = cur.fetchall()
        
        results = []
        for u in users:
            info = get_user_display_info(u['id'])
            results.append({
                'id': u['id'],
                'name': u['full_name'],
                'role': u['role'],
                'image': info['image']
            })
            
        cur.close()
        conn.close()
        return jsonify(results)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/student/jobs/apply/<int:job_id>', methods=['POST'])
@student_required
def apply_job(job_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute(
            "INSERT INTO job_applications (job_id, student_id, status) VALUES (%s, %s, 'pending') ON CONFLICT DO NOTHING",
            (job_id, session['user_id'])
        )
        conn.commit()
        cur.close()
        conn.close()
        flash('تم تقديم طلبك بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('student_jobs'))

# ============== STUDENT INBOX ==============
@app.route('/student/inbox')
@student_required
def student_inbox():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        
        # Get messages where the student is the recipient
        cur.execute("""
            SELECT m.*, u.full_name as sender_name, c.company_name
            FROM messages m
            JOIN users u ON m.sender_id = u.id
            LEFT JOIN companies c ON u.id = c.user_id
            WHERE m.recipient_id = %s
            ORDER BY m.created_at DESC
        """, (session['user_id'],))
        messages = cur.fetchall()
        
        cur.close()
        conn.close()
        return render_template('student/inbox.html', messages=messages)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('student/inbox.html', messages=[])

@app.route('/student/inbox/<int:message_id>/read', methods=['POST'])
@student_required
def mark_message_read(message_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("UPDATE messages SET is_read = TRUE WHERE id = %s AND recipient_id = %s", (message_id, session['user_id']))
        conn.commit()
        cur.close()
        conn.close()
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('student_inbox'))

# ============== ADMIN DASHBOARD ==============
@app.route('/admin')
@admin_required
def admin_dashboard():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        stats = {}
        cur.execute("SELECT role, COUNT(*) as count FROM users GROUP BY role")
        for row in cur.fetchall():
            stats[row['role']] = row['count']
        cur.execute("SELECT COUNT(*) as count FROM students WHERE status = 'pending'")
        stats['pending_students'] = cur.fetchone()['count']
        cur.execute("SELECT COUNT(*) as count FROM jobs")
        stats['total_jobs'] = cur.fetchone()['count']
        cur.execute("SELECT u.id, u.full_name, u.role, u.email, u.created_at FROM users u ORDER BY u.created_at DESC LIMIT 5")
        recent_users = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('admin/dashboard.html', stats=stats, recent_users=recent_users)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('admin/dashboard.html', stats={}, recent_users=[])

@app.route('/admin/students')
@admin_required
def admin_students():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT u.id, u.full_name, u.email, u.created_at, s.major, s.academic_level, s.status, s.university_name, s.college_name
            FROM users u JOIN students s ON u.id = s.user_id ORDER BY u.created_at DESC
        """)
        all_students = cur.fetchall()
        pending = [s for s in all_students if s['status'] == 'pending']
        cur.close()
        conn.close()
        return render_template('admin/students.html', pending=pending, approved=[], all_students=all_students)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('admin/students.html', pending=[], approved=[], all_students=[])

@app.route('/admin/students/approve/<int:student_id>', methods=['POST'])
@admin_required
def approve_student(student_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("UPDATE students SET status = 'approved' WHERE user_id = %s", (student_id,))
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت الموافقة على الطالب بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_students'))

@app.route('/admin/students/reject/<int:student_id>', methods=['POST'])
@admin_required
def reject_student(student_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("UPDATE students SET status = 'rejected' WHERE user_id = %s", (student_id,))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم رفض الطالب', 'warning')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_students'))

@app.route('/admin/students/delete/<int:student_id>', methods=['POST'])
@admin_required
def delete_student(student_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("DELETE FROM users WHERE id = %s", (student_id,))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف الطالب بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_students'))

@app.route('/admin/colleges')
@admin_required
def admin_colleges():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""SELECT u.id, u.full_name, u.email, u.created_at, c.college_name, c.university_name, c.dean, c.phone
            FROM users u JOIN colleges c ON u.id = c.user_id ORDER BY c.college_name""")
        all_colleges = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('admin/colleges.html', colleges=all_colleges)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('admin/colleges.html', colleges=[])

@app.route('/admin/companies')
@admin_required
def admin_companies():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""SELECT u.id, u.full_name, u.email, u.created_at, c.company_name, c.company_type, c.phone, c.status
            FROM users u JOIN companies c ON u.id = c.user_id ORDER BY c.company_name""")
        all_companies = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('admin/companies.html', companies=all_companies)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('admin/companies.html', companies=[])

# ============== ADMIN - COURSES MANAGEMENT ==============
@app.route('/admin/courses')
@admin_required
def admin_courses():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT c.*, col.college_name 
            FROM courses c 
            LEFT JOIN colleges col ON c.college_id = col.user_id 
            ORDER BY c.level, c.code
        """)
        courses = cur.fetchall()
        cur.execute("SELECT user_id, college_name FROM colleges ORDER BY college_name")
        colleges = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('admin/courses.html', courses=courses, colleges=colleges)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('admin/courses.html', courses=[], colleges=[])

@app.route('/admin/courses/add', methods=['POST'])
@admin_required
def add_course():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO courses (college_id, code, title, level, description, skills_covered)
            VALUES (%s, %s, %s, %s, %s, %s)
        """, (
            request.form.get('college_id') or None,
            request.form.get('code'),
            request.form.get('title'),
            request.form.get('level'),
            request.form.get('description'),
            request.form.get('skills_covered')
        ))
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت إضافة المقرر بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_courses'))

@app.route('/admin/courses/edit/<int:course_id>', methods=['POST'])
@admin_required
def edit_course(course_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            UPDATE courses SET code = %s, title = %s, level = %s, description = %s, skills_covered = %s
            WHERE id = %s
        """, (
            request.form.get('code'),
            request.form.get('title'),
            request.form.get('level'),
            request.form.get('description'),
            request.form.get('skills_covered'),
            course_id
        ))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم تعديل المقرر بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_courses'))

@app.route('/admin/courses/delete/<int:course_id>', methods=['POST'])
@admin_required
def delete_course(course_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("DELETE FROM courses WHERE id = %s", (course_id,))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف المقرر بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_courses'))

# ============== ADMIN - JOBS MANAGEMENT ==============
@app.route('/admin/jobs')
@admin_required
def admin_jobs():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT j.*, c.company_name,
                   (SELECT COUNT(*) FROM job_applications WHERE job_id = j.id) as applicants_count
            FROM jobs j
            LEFT JOIN companies c ON j.company_id = c.user_id
            ORDER BY j.created_at DESC
        """)
        jobs = cur.fetchall()
        cur.execute("SELECT user_id, company_name FROM companies ORDER BY company_name")
        companies = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('admin/jobs.html', jobs=jobs, companies=companies)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('admin/jobs.html', jobs=[], companies=[])

@app.route('/admin/jobs/add', methods=['POST'])
@admin_required
def add_job():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO jobs (company_id, title, description, required_major)
            VALUES (%s, %s, %s, %s)
        """, (
            request.form.get('company_id') or None,
            request.form.get('title'),
            request.form.get('description'),
            request.form.get('required_major')
        ))
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت إضافة الفرصة بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_jobs'))

@app.route('/admin/jobs/edit/<int:job_id>', methods=['POST'])
@admin_required
def edit_job(job_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            UPDATE jobs SET title = %s, description = %s, required_major = %s
            WHERE id = %s
        """, (
            request.form.get('title'),
            request.form.get('description'),
            request.form.get('required_major'),
            job_id
        ))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم تعديل الفرصة بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_jobs'))

@app.route('/admin/jobs/delete/<int:job_id>', methods=['POST'])
@admin_required
def delete_job(job_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("DELETE FROM jobs WHERE id = %s", (job_id,))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف الفرصة بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_jobs'))

@app.route('/admin/jobs/<int:job_id>/applicants')
@admin_required
def job_applicants(job_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("SELECT title FROM jobs WHERE id = %s", (job_id,))
        job = cur.fetchone()
        cur.execute("""
            SELECT ja.*, u.full_name, u.email, s.major, s.academic_level
            FROM job_applications ja
            JOIN users u ON ja.student_id = u.id
            LEFT JOIN students s ON ja.student_id = s.user_id
            WHERE ja.job_id = %s
            ORDER BY ja.applied_at DESC
        """, (job_id,))
        applicants = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('admin/job_applicants.html', job=job, applicants=applicants, job_id=job_id)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return redirect(url_for('admin_jobs'))

@app.route('/admin/jobs/applicants/<int:app_id>/status', methods=['POST'])
@admin_required
def update_applicant_status(app_id):
    try:
        status = request.form.get('status')
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("UPDATE job_applications SET status = %s WHERE id = %s", (status, app_id))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم تحديث حالة المتقدم', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(request.referrer or url_for('admin_jobs'))

# ============== ADMIN - USERS MANAGEMENT ==============
@app.route('/admin/users')
@admin_required
def admin_users():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("SELECT * FROM users ORDER BY created_at DESC")
        users = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('admin/users.html', users=users)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('admin/users.html', users=[])

@app.route('/admin/users/add', methods=['POST'])
@admin_required
def add_user():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        role = request.form.get('role')
        cur.execute("""
            INSERT INTO users (email, password_hash, full_name, role, phone)
            VALUES (%s, %s, %s, %s, %s) RETURNING id
        """, (
            request.form.get('email'),
            request.form.get('password'),
            request.form.get('full_name'),
            role,
            request.form.get('phone')
        ))
        user_id = cur.fetchone()['id']
        if role == 'student':
            cur.execute("INSERT INTO students (user_id, status) VALUES (%s, 'approved')", (user_id,))
        elif role == 'college':
            cur.execute("INSERT INTO colleges (user_id, college_name) VALUES (%s, %s)", (user_id, request.form.get('full_name')))
        elif role == 'company':
            cur.execute("INSERT INTO companies (user_id, company_name, status) VALUES (%s, %s, 'active')", (user_id, request.form.get('full_name')))
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت إضافة المستخدم بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_users'))

@app.route('/admin/users/edit/<int:user_id>', methods=['POST'])
@admin_required
def edit_user(user_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            UPDATE users SET full_name = %s, phone = %s WHERE id = %s
        """, (request.form.get('full_name'), request.form.get('phone'), user_id))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم تعديل المستخدم بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_users'))

@app.route('/admin/users/delete/<int:user_id>', methods=['POST'])
@admin_required
def delete_user(user_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("DELETE FROM users WHERE id = %s", (user_id,))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف المستخدم بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('admin_users'))

# ============== ADMIN - REPORTS ==============
@app.route('/admin/reports')
@admin_required
def admin_reports():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        stats = {}
        
        # Users stats
        cur.execute("SELECT COUNT(*) FROM users WHERE role = 'student'")
        stats['total_students'] = cur.fetchone()['count']
        cur.execute("SELECT COUNT(*) FROM users WHERE role = 'college'")
        stats['total_colleges'] = cur.fetchone()['count']
        cur.execute("SELECT COUNT(*) FROM users WHERE role = 'company'")
        stats['total_companies'] = cur.fetchone()['count']
        
        # Jobs stats
        cur.execute("SELECT COUNT(*) FROM jobs")
        stats['total_jobs'] = cur.fetchone()['count']
        cur.execute("SELECT COUNT(*) FROM job_applications")
        stats['total_applications'] = cur.fetchone()['count']
        cur.execute("SELECT COUNT(*) FROM job_applications WHERE status = 'accepted'")
        stats['accepted_applications'] = cur.fetchone()['count']
        
        # Courses stats
        cur.execute("SELECT COUNT(*) FROM courses")
        stats['total_courses'] = cur.fetchone()['count']
        
        # Skills stats
        cur.execute("SELECT COUNT(*) FROM skills")
        stats['total_skills'] = cur.fetchone()['count']
        
        # Recent registrations (last 30 days)
        cur.execute("SELECT COUNT(*) FROM users WHERE created_at > NOW() - INTERVAL '30 days'")
        stats['new_users_30days'] = cur.fetchone()['count']
        
        # Top skills
        cur.execute("""
            SELECT s.name, COUNT(*) as count 
            FROM student_skills ss 
            JOIN skills s ON ss.skill_id = s.id 
            GROUP BY s.name ORDER BY count DESC LIMIT 5
        """)
        top_skills = cur.fetchall()
        
        # Applications by status
        cur.execute("""
            SELECT status, COUNT(*) as count 
            FROM job_applications 
            GROUP BY status
        """)
        app_by_status = cur.fetchall()
        
        cur.close()
        conn.close()
        return render_template('admin/reports.html', stats=stats, top_skills=top_skills, app_by_status=app_by_status)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('admin/reports.html', stats={}, top_skills=[], app_by_status=[])

# ============== ADMIN - FEEDBACK ==============
@app.route('/admin/feedback')
@admin_required
def admin_feedback():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT cr.*, c.company_name, col.college_name
            FROM curriculum_reviews cr
            LEFT JOIN companies c ON cr.company_id = c.user_id
            LEFT JOIN colleges col ON cr.college_id = col.user_id
            ORDER BY cr.created_at DESC
        """)
        reviews = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('admin/feedback.html', reviews=reviews)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('admin/feedback.html', reviews=[])

# ============== COLLEGE DASHBOARD ==============
@app.route('/college')
@college_required
def college_dashboard():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        college_id = session['user_id']
        stats = {}
        
        # Get college info
        cur.execute("SELECT * FROM colleges WHERE user_id = %s", (college_id,))
        college = cur.fetchone()
        
        # Count students in this college
        cur.execute("SELECT COUNT(*) as count FROM students WHERE college_name = %s", (college.get('college_name', ''),))
        stats['students'] = cur.fetchone()['count']
        
        # Count courses for this college
        cur.execute("SELECT COUNT(*) as count FROM courses WHERE college_id = %s", (college_id,))
        stats['courses'] = cur.fetchone()['count']
        
        # Pending students
        cur.execute("SELECT COUNT(*) as count FROM students WHERE college_name = %s AND status = 'pending'", (college.get('college_name', ''),))
        stats['pending'] = cur.fetchone()['count']
        
        # Get feedback count
        cur.execute("SELECT COUNT(*) as count FROM curriculum_reviews WHERE college_id = %s", (college_id,))
        stats['feedback'] = cur.fetchone()['count']
        
        cur.close()
        conn.close()
        return render_template('college/dashboard.html', college=college, stats=stats)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('college/dashboard.html', college=None, stats={})

@app.route('/college/students')
@college_required
def college_students():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("SELECT college_name FROM colleges WHERE user_id = %s", (session['user_id'],))
        college = cur.fetchone()
        college_name = college['college_name'] if college else ''
        
        cur.execute("""
            SELECT u.id, u.full_name, u.email, u.created_at, s.major, s.academic_level, s.status
            FROM users u
            JOIN students s ON u.id = s.user_id
            WHERE s.college_name = %s
            ORDER BY u.created_at DESC
        """, (college_name,))
        students = cur.fetchall()
        pending = [s for s in students if s['status'] == 'pending']
        approved = [s for s in students if s['status'] == 'approved']
        
        cur.close()
        conn.close()
        return render_template('college/students.html', students=students, pending=pending, approved=approved)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('college/students.html', students=[], pending=[], approved=[])

@app.route('/college/students/approve/<int:student_id>', methods=['POST'])
@college_required
def college_approve_student(student_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("UPDATE students SET status = 'approved' WHERE user_id = %s", (student_id,))
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت الموافقة على الطالب', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_students'))

@app.route('/college/students/reject/<int:student_id>', methods=['POST'])
@college_required
def college_reject_student(student_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("UPDATE students SET status = 'rejected' WHERE user_id = %s", (student_id,))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم رفض الطالب', 'warning')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_students'))

@app.route('/college/students/add', methods=['POST'])
@college_required
def college_add_student():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        college_name = session.get('college_name', '')
        
        # Create user account
        cur.execute("""
            INSERT INTO users (email, password_hash, full_name, role, phone)
            VALUES (%s, %s, %s, 'student', %s)
            RETURNING id
        """, (
            request.form.get('email'),
            request.form.get('password', '123456'),
            request.form.get('full_name'),
            request.form.get('phone', '')
        ))
        user_id = cur.fetchone()['id']
        
        # Create student profile
        cur.execute("""
            INSERT INTO students (user_id, student_university_id, major, academic_level, college_name, status)
            VALUES (%s, %s, %s, %s, %s, 'approved')
        """, (
            user_id,
            request.form.get('student_id', ''),
            request.form.get('major', ''),
            request.form.get('academic_level', 1),
            college_name
        ))
        
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت إضافة الطالب بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_students'))

@app.route('/college/students/import', methods=['POST'])
@college_required
def college_import_students():
    try:
        if 'excel_file' not in request.files:
            flash('لم يتم اختيار ملف', 'error')
            return redirect(url_for('college_students'))
        file = request.files['excel_file']
        wb = load_workbook(filename=io.BytesIO(file.read()))
        ws = wb.active
        conn = get_db_connection()
        cur = conn.cursor()
        college_name = session.get('college_name', '')
        count = 0
        for row in ws.iter_rows(min_row=2, values_only=True):
            if not row[0]: continue
            try:
                cur.execute("INSERT INTO users (email, password_hash, full_name, role, phone) VALUES (%s, %s, %s, 'student', %s) RETURNING id",
                    (str(row[1]) if row[1] else '', str(row[2]) if row[2] else '123456', str(row[0]), str(row[6]) if len(row)>6 and row[6] else ''))
                user_id = cur.fetchone()['id']
                cur.execute("INSERT INTO students (user_id, student_university_id, major, academic_level, college_name, status) VALUES (%s, %s, %s, %s, %s, 'approved')",
                    (user_id, str(row[3]) if row[3] else '', str(row[4]) if row[4] else '', int(row[5]) if row[5] else 1, college_name))
                count += 1
            except: pass
        conn.commit()
        cur.close()
        conn.close()
        flash(f'تم استيراد {count} طالب', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_students'))

@app.route('/college/courses/import', methods=['POST'])
@college_required
def college_import_courses():
    try:
        if 'excel_file' not in request.files:
            flash('لم يتم اختيار ملف', 'error')
            return redirect(url_for('college_courses'))
        file = request.files['excel_file']
        wb = load_workbook(filename=io.BytesIO(file.read()))
        ws = wb.active
        conn = get_db_connection()
        cur = conn.cursor()
        count = 0
        for row in ws.iter_rows(min_row=2, values_only=True):
            if not row[0]: continue
            try:
                cur.execute("INSERT INTO courses (college_id, code, title, level, description, skills_covered) VALUES (%s, %s, %s, %s, %s, %s)",
                    (session['user_id'], str(row[0]), str(row[1]) if row[1] else '', int(row[2]) if row[2] else 1, str(row[3]) if len(row)>3 and row[3] else '', str(row[4]) if len(row)>4 and row[4] else ''))
                count += 1
            except: pass
        conn.commit()
        cur.close()
        conn.close()
        flash(f'تم استيراد {count} مقرر', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_courses'))

@app.route('/college/courses')
@college_required
def college_courses():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT * FROM courses WHERE college_id = %s ORDER BY level, code
        """, (session['user_id'],))
        courses = cur.fetchall()
        
        # Get all skills
        cur.execute("SELECT id, name FROM skills ORDER BY name")
        all_skills = cur.fetchall()
        
        # Get skills for each course
        courses_with_skills = []
        for course in courses:
            cur.execute("""
                SELECT s.id, s.name FROM course_skills cs
                JOIN skills s ON cs.skill_id = s.id
                WHERE cs.course_id = %s
            """, (course['id'],))
            course_skills = cur.fetchall()
            course_dict = dict(course)
            course_dict['linked_skills'] = course_skills
            courses_with_skills.append(course_dict)
        
        cur.close()
        conn.close()
        return render_template('college/courses.html', courses=courses_with_skills, all_skills=all_skills)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('college/courses.html', courses=[], all_skills=[])

@app.route('/college/courses/add', methods=['POST'])
@college_required
def college_add_course():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO courses (college_id, code, title, level, description, skills_covered)
            VALUES (%s, %s, %s, %s, %s, %s) RETURNING id
        """, (
            session['user_id'],
            request.form.get('code'),
            request.form.get('title'),
            request.form.get('level'),
            request.form.get('description'),
            request.form.get('skills_covered')
        ))
        course_id = cur.fetchone()['id']
        
        # Save skill mappings
        skill_ids = request.form.getlist('skill_ids')
        for skill_id in skill_ids:
            if skill_id:
                cur.execute("""
                    INSERT INTO course_skills (course_id, skill_id) 
                    VALUES (%s, %s) ON CONFLICT DO NOTHING
                """, (course_id, skill_id))
        
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت إضافة المقرر بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_courses'))

@app.route('/college/courses/edit/<int:course_id>', methods=['POST'])
@college_required
def college_edit_course(course_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            UPDATE courses SET code = %s, title = %s, level = %s, description = %s, skills_covered = %s
            WHERE id = %s AND college_id = %s
        """, (
            request.form.get('code'),
            request.form.get('title'),
            request.form.get('level'),
            request.form.get('description'),
            request.form.get('skills_covered'),
            course_id,
            session['user_id']
        ))
        
        # Update skill mappings
        cur.execute("DELETE FROM course_skills WHERE course_id = %s", (course_id,))
        skill_ids = request.form.getlist('skill_ids')
        for skill_id in skill_ids:
            if skill_id:
                cur.execute("""
                    INSERT INTO course_skills (course_id, skill_id) 
                    VALUES (%s, %s) ON CONFLICT DO NOTHING
                """, (course_id, skill_id))
        
        conn.commit()
        cur.close()
        conn.close()
        flash('تم تعديل المقرر بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_courses'))

@app.route('/college/courses/delete/<int:course_id>', methods=['POST'])
@college_required
def college_delete_course(course_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("DELETE FROM courses WHERE id = %s AND college_id = %s", (course_id, session['user_id']))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف المقرر', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_courses'))

@app.route('/college/feedback')
@college_required
def college_feedback():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT cr.*, c.company_name
            FROM curriculum_reviews cr
            LEFT JOIN companies c ON cr.company_id = c.user_id
            WHERE cr.college_id = %s
            ORDER BY cr.created_at DESC
        """, (session['user_id'],))
        reviews = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('college/feedback.html', reviews=reviews)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('college/feedback.html', reviews=[])

# ============== COLLEGE - LEARNING OUTCOMES ==============
@app.route('/college/outcomes')
@college_required
def college_outcomes():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT lo.*, c.title as course_title, c.code as course_code
            FROM learning_outcomes lo
            LEFT JOIN courses c ON lo.course_id = c.id
            WHERE lo.college_id = %s
            ORDER BY c.code, lo.title
        """, (session['user_id'],))
        outcomes = cur.fetchall()
        cur.execute("SELECT id, code, title FROM courses WHERE college_id = %s ORDER BY code", (session['user_id'],))
        courses = cur.fetchall()
        cur.execute("SELECT id, name FROM skills ORDER BY name")
        skills = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('college/outcomes.html', outcomes=outcomes, courses=courses, skills=skills)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('college/outcomes.html', outcomes=[], courses=[], skills=[])

@app.route('/college/outcomes/add', methods=['POST'])
@college_required
def add_outcome():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO learning_outcomes (college_id, course_id, title, description)
            VALUES (%s, %s, %s, %s) RETURNING id
        """, (session['user_id'], request.form.get('course_id') or None, request.form.get('title'), request.form.get('description')))
        outcome_id = cur.fetchone()['id']
        skill_ids = request.form.getlist('skills')
        for skill_id in skill_ids:
            if skill_id:
                cur.execute("INSERT INTO outcome_skills (outcome_id, skill_id) VALUES (%s, %s) ON CONFLICT DO NOTHING", (outcome_id, skill_id))
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت إضافة مخرج التعلم بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_outcomes'))

@app.route('/college/outcomes/delete/<int:outcome_id>', methods=['POST'])
@college_required
def delete_outcome(outcome_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("DELETE FROM learning_outcomes WHERE id = %s AND college_id = %s", (outcome_id, session['user_id']))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف مخرج التعلم', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_outcomes'))

# ============== COLLEGE - NOTIFICATIONS ==============
@app.route('/college/notifications')
@college_required
def college_notifications():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT * FROM notifications 
            WHERE sender_id = %s OR (recipient_type = 'college' AND recipient_id = %s)
            ORDER BY created_at DESC
        """, (session['user_id'], session['user_id']))
        notifications = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('college/notifications.html', notifications=notifications)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('college/notifications.html', notifications=[])

@app.route('/college/notifications/send', methods=['POST'])
@college_required
def send_notification():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO notifications (sender_id, sender_role, recipient_type, recipient_id, title, message)
            VALUES (%s, 'college', %s, %s, %s, %s)
        """, (session['user_id'], request.form.get('recipient_type'), request.form.get('recipient_id') or None, request.form.get('title'), request.form.get('message')))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم إرسال التنبيه بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_notifications'))

@app.route('/college/notifications/delete/<int:notif_id>', methods=['POST'])
@college_required
def delete_notification(notif_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("DELETE FROM notifications WHERE id = %s AND sender_id = %s", (notif_id, session['user_id']))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف التنبيه', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_notifications'))

@app.route('/college/notifications/archive/<int:notif_id>', methods=['POST'])
@college_required
def archive_notification(notif_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("UPDATE notifications SET is_archived = TRUE WHERE id = %s", (notif_id,))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم أرشفة التنبيه', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('college_notifications'))

# ============== COLLEGE - JOB MARKET ==============
@app.route('/college/jobs')
@college_required
def college_job_market():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("SELECT college_name FROM colleges WHERE user_id = %s", (session['user_id'],))
        college = cur.fetchone()
        # Get jobs related to college's majors
        cur.execute("""
            SELECT j.*, c.company_name,
                   (SELECT COUNT(*) FROM job_applications WHERE job_id = j.id) as applicants_count
            FROM jobs j
            LEFT JOIN companies c ON j.company_id = c.user_id
            ORDER BY j.created_at DESC
        """)
        jobs = cur.fetchall()
        # Get partner companies
        cur.execute("""
            SELECT DISTINCT c.company_name, c.company_type, u.email
            FROM companies c
            JOIN users u ON c.user_id = u.id
            JOIN jobs j ON j.company_id = c.user_id
        """)
        partners = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('college/job_market.html', jobs=jobs, partners=partners)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('college/job_market.html', jobs=[], partners=[])

# ============== COLLEGE - STUDENT PROFILES ==============
@app.route('/college/student/<int:student_id>')
@college_required
def college_student_profile(student_id):
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            SELECT u.*, s.major, s.academic_level, s.status, s.bio
            FROM users u
            JOIN students s ON u.id = s.user_id
            WHERE u.id = %s
        """, (student_id,))
        student = cur.fetchone()
        cur.execute("""
            SELECT s.name, ss.proficiency FROM student_skills ss
            JOIN skills s ON ss.skill_id = s.id WHERE ss.student_id = %s
        """, (student_id,))
        skills = cur.fetchall()
        cur.execute("SELECT * FROM user_experiences WHERE student_id = %s ORDER BY start_date DESC", (student_id,))
        experiences = cur.fetchall()
        cur.execute("""
            SELECT ja.*, j.title as job_title, c.company_name
            FROM job_applications ja
            JOIN jobs j ON ja.job_id = j.id
            LEFT JOIN companies c ON j.company_id = c.user_id
            WHERE ja.student_id = %s
        """, (student_id,))
        applications = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('college/student_profile.html', student=student, skills=skills, experiences=experiences, applications=applications)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return redirect(url_for('college_students'))

# ============== COLLEGE - REPORTS ==============
@app.route('/college/reports')
@college_required
def college_reports():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("SELECT college_name FROM colleges WHERE user_id = %s", (session['user_id'],))
        college = cur.fetchone()
        college_name = college['college_name'] if college else ''
        stats = {}
        # Student stats
        cur.execute("SELECT COUNT(*) as count FROM students WHERE college_name = %s", (college_name,))
        stats['total_students'] = cur.fetchone()['count']
        cur.execute("SELECT COUNT(*) as count FROM students WHERE college_name = %s AND status = 'approved'", (college_name,))
        stats['approved_students'] = cur.fetchone()['count']
        # Course stats
        cur.execute("SELECT COUNT(*) as count FROM courses WHERE college_id = %s", (session['user_id'],))
        stats['total_courses'] = cur.fetchone()['count']
        # Learning outcomes
        cur.execute("SELECT COUNT(*) as count FROM learning_outcomes WHERE college_id = %s", (session['user_id'],))
        stats['total_outcomes'] = cur.fetchone()['count']
        # Job market participation
        cur.execute("""
            SELECT COUNT(DISTINCT ja.student_id) as count
            FROM job_applications ja
            JOIN students s ON ja.student_id = s.user_id
            WHERE s.college_name = %s
        """, (college_name,))
        stats['students_applied'] = cur.fetchone()['count']
        # Top skills gap analysis
        cur.execute("""
            SELECT sk.name, COUNT(*) as demand
            FROM jobs j
            CROSS JOIN skills sk
            WHERE j.description ILIKE '%%' || sk.name || '%%'
            GROUP BY sk.name ORDER BY demand DESC LIMIT 5
        """)
        top_skills_demand = cur.fetchall()
        cur.close()
        conn.close()
        return render_template('college/reports.html', stats=stats, top_skills_demand=top_skills_demand)
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('college/reports.html', stats={}, top_skills_demand=[])

# ============== STUDENT ACADEMIC JOURNEY ==============
@app.route('/student/academic-journey')
@student_required
def student_academic_journey():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        student_id = session['user_id']
        
        # Get student info
        cur.execute("SELECT academic_level FROM students WHERE user_id = %s", (student_id,))
        student = cur.fetchone()
        current_level = student['academic_level'] if student and student['academic_level'] else 1
        
        # Get student courses grouped by year
        cur.execute("""
            SELECT sc.*, c.code, c.title, c.description
            FROM student_courses sc
            JOIN courses c ON sc.course_id = c.id
            WHERE sc.student_id = %s
            ORDER BY sc.academic_year, sc.semester
        """, (student_id,))
        all_courses = cur.fetchall()
        
        # Group courses by year and add skills
        courses_by_year = {}
        total_skills_set = set()
        for course in all_courses:
            year = course['academic_year']
            if year not in courses_by_year:
                courses_by_year[year] = []
            
            # Get skills for this course
            cur.execute("""
                SELECT s.id, s.name FROM course_skills cs
                JOIN skills s ON cs.skill_id = s.id
                WHERE cs.course_id = %s
            """, (course['course_id'],))
            skills = cur.fetchall()
            
            # Get evaluations for each skill
            skills_with_eval = []
            for skill in skills:
                total_skills_set.add(skill['id'])
                cur.execute("""
                    SELECT level, notes FROM skill_evaluations
                    WHERE student_id = %s AND skill_id = %s
                    ORDER BY created_at DESC LIMIT 1
                """, (student_id, skill['id']))
                evaluation = cur.fetchone()
                skills_with_eval.append({
                    'id': skill['id'],
                    'name': skill['name'],
                    'evaluation': evaluation
                })
            
            course_dict = dict(course)
            course_dict['skills'] = skills_with_eval
            courses_by_year[year].append(course_dict)
        
        # Get all skill evaluations
        cur.execute("""
            SELECT se.*, s.name as skill_name, c.company_name
            FROM skill_evaluations se
            JOIN skills s ON se.skill_id = s.id
            JOIN companies c ON se.company_id = c.user_id
            WHERE se.student_id = %s
            ORDER BY se.created_at DESC
        """, (student_id,))
        skill_evaluations = cur.fetchall()
        
        # Get available courses for adding
        cur.execute("""
            SELECT c.id, c.code, c.title FROM courses c
            WHERE c.id NOT IN (SELECT course_id FROM student_courses WHERE student_id = %s)
            ORDER BY c.level, c.code
        """, (student_id,))
        available_courses = cur.fetchall()
        
        cur.close()
        conn.close()
        
        return render_template('student/academic_journey.html',
            courses_by_year=courses_by_year,
            current_level=current_level,
            total_courses=len(all_courses),
            total_skills=len(total_skills_set),
            total_evaluations=len(skill_evaluations),
            skill_evaluations=skill_evaluations,
            available_courses=available_courses
        )
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('student/academic_journey.html',
            courses_by_year={}, current_level=1, total_courses=0,
            total_skills=0, total_evaluations=0, skill_evaluations=[], available_courses=[]
        )

@app.route('/student/academic-journey/add-course', methods=['POST'])
@student_required
def student_add_journey_course():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO student_courses (student_id, course_id, academic_year, semester, grade, status)
            VALUES (%s, %s, %s, %s, %s, 'completed')
            ON CONFLICT (student_id, course_id) DO NOTHING
        """, (
            session['user_id'],
            request.form.get('course_id'),
            request.form.get('academic_year'),
            request.form.get('semester'),
            request.form.get('grade')
        ))
        conn.commit()
        cur.close()
        conn.close()
        flash('تمت إضافة المقرر إلى رحلتك الدراسية', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('student_academic_journey'))

# ============== COMPANY SKILL EVALUATIONS ==============
@app.route('/company/skill-evaluations')
@login_required
def company_skill_evaluations():
    if session.get('user_role') != 'company':
        flash('غير مصرح', 'error')
        return redirect(url_for('my_dashboard'))
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        company_id = session['user_id']
        
        # Get all students
        cur.execute("""
            SELECT u.id, u.full_name FROM users u
            JOIN students s ON u.id = s.user_id
            WHERE s.status = 'approved'
            ORDER BY u.full_name
        """)
        students = cur.fetchall()
        
        # Build students_skills dictionary {student_id: [{skill info}]}
        students_skills = {}
        for student in students:
            cur.execute("""
                SELECT DISTINCT s.id, s.name, c.code as course
                FROM student_courses sc
                JOIN course_skills cs ON sc.course_id = cs.course_id
                JOIN skills s ON cs.skill_id = s.id
                LEFT JOIN courses c ON sc.course_id = c.id
                WHERE sc.student_id = %s
            """, (student['id'],))
            skills = cur.fetchall()
            students_skills[student['id']] = [dict(sk) for sk in skills]
        
        # Get existing evaluations
        cur.execute("""
            SELECT se.*, u.full_name as student_name, s.name as skill_name
            FROM skill_evaluations se
            JOIN users u ON se.student_id = u.id
            JOIN skills s ON se.skill_id = s.id
            WHERE se.company_id = %s
            ORDER BY se.created_at DESC
        """, (company_id,))
        evaluations = cur.fetchall()
        
        cur.close()
        conn.close()
        
        return render_template('company/skill_evaluation.html',
            students=students,
            students_skills=students_skills,
            evaluations=evaluations
        )
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
        return render_template('company/skill_evaluation.html',
            students=[], students_skills={}, evaluations=[]
        )

@app.route('/company/skill-evaluations/add', methods=['POST'])
@login_required
def company_add_skill_evaluation():
    if session.get('user_role') != 'company':
        flash('غير مصرح', 'error')
        return redirect(url_for('my_dashboard'))
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("""
            INSERT INTO skill_evaluations (company_id, student_id, skill_id, level, notes)
            VALUES (%s, %s, %s, %s, %s)
        """, (
            session['user_id'],
            request.form.get('student_id'),
            request.form.get('skill_id'),
            request.form.get('level'),
            request.form.get('notes')
        ))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حفظ التقييم بنجاح', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('company_skill_evaluations'))

@app.route('/company/skill-evaluations/delete/<int:eval_id>', methods=['POST'])
@login_required
def company_delete_skill_evaluation(eval_id):
    if session.get('user_role') != 'company':
        flash('غير مصرح', 'error')
        return redirect(url_for('my_dashboard'))
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute("DELETE FROM skill_evaluations WHERE id = %s AND company_id = %s", (eval_id, session['user_id']))
        conn.commit()
        cur.close()
        conn.close()
        flash('تم حذف التقييم', 'success')
    except Exception as e:
        flash(f'خطأ: {str(e)}', 'error')
    return redirect(url_for('company_skill_evaluations'))

# ============== SHARED PAGES ==============
@app.route('/about')
def web_about():
    return render_template('shared/about.html')

@app.route('/settings')
def web_settings():
    return render_template('shared/settings.html')

@app.route('/help')
def web_help():
    return render_template('shared/help.html')

@app.route('/privacy')
def web_privacy():
    return render_template('shared/privacy.html')

@app.route('/api/global-search')
@login_required
def global_search():
    query = request.args.get('q', '')
    if len(query) < 2:
        return jsonify([])
    
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        results = []
        
        # Search Users
        cur.execute("SELECT id, full_name, role FROM users WHERE full_name ILIKE %s LIMIT 5", ('%' + query + '%',))
        for user in cur.fetchall():
            # Determine URL based on role and current user
            url = '#'
            # Logic to route to specific profile view
            if session.get('user_role') == 'college':
                if user['role'] == 'student':
                     # Placeholder logic as we need specific profile routes
                     url = '#' 
            
            results.append({
                'id': user['id'],
                'title': user['full_name'],
                'subtitle': user['role'],
                'type': user['role'],
                'url': url
            })
            
        # Search Jobs
        cur.execute("SELECT id, title FROM jobs WHERE title ILIKE %s LIMIT 5", ('%' + query + '%',))
        for job in cur.fetchall():
            results.append({
                'id': job['id'],
                'title': job['title'],
                'subtitle': 'فرصة وظيفية',
                'type': 'job',
                'url': '#'
            })
            
        # Search Courses
        cur.execute("SELECT id, title FROM courses WHERE title ILIKE %s LIMIT 5", ('%' + query + '%',))
        for course in cur.fetchall():
            results.append({
                'id': course['id'],
                'title': course['title'],
                'subtitle': 'مقرر دراسي',
                'type': 'course',
                'url': '#'
            })
            
        cur.close()
        conn.close()
        return jsonify(results)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    app.run(debug=True, host='0.0.0.0', port=5000)



# Routes loaded
