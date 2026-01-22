from flask import Flask, render_template, redirect, url_for, flash, request, Blueprint, jsonify, make_response
from flask_login import LoginManager, login_user, logout_user, login_required, current_user
from werkzeug.security import generate_password_hash, check_password_hash
from models import db, User
from config import Config
import jwt
import datetime

app = Flask(__name__)
app.config.from_object(Config)

db.init_app(app)
login_manager = LoginManager(app)
login_manager.login_view = 'auth.login'

@login_manager.user_loader
def load_user(user_id):
    return User.query.get(int(user_id))

auth_bp = Blueprint('auth', __name__)

@auth_bp.route('/', methods=['GET', 'POST'])
def login():
    if current_user.is_authenticated:
        return handle_redirect(current_user)

    if request.method == 'POST':
        username = request.form.get('username')
        password = request.form.get('password')
        user = User.query.filter_by(username=username).first()
        
        if user and check_password_hash(user.password_hash, password):
            login_user(user)
            return handle_redirect(user)
        else:
            flash('Invalid username or password', 'error')

    return render_template('login.html', config={'LANGUAGES': {'ar': 'Arabic', 'en': 'English'}})

@auth_bp.route('/register', methods=['POST'])
def register():
    username = request.form.get('username')
    email = request.form.get('email')
    password = request.form.get('password')
    confirm_password = request.form.get('confirm_password')

    if password != confirm_password:
        flash('Passwords do not match', 'error')
        return redirect(url_for('auth.login'))

    if User.query.filter_by(username=username).first():
        flash('Username already exists', 'error')
        return redirect(url_for('auth.login'))
        
    if User.query.filter_by(email=email).first():
        flash('Email already exists', 'error')
        return redirect(url_for('auth.login'))

    # Determine Account Type and Role based on Email
    domain = email.split('@')[-1].lower()
    role = 'user'
    account_type = 'personal'

    if domain.endswith('amgad.com'):
        account_type = 'personal'
        role = 'personal' # 1 role
    elif domain.endswith('amgad.edu'):
        account_type = 'education'
        role = 'student' # Default, needs update logic or UI selection
    elif domain.endswith('amgad.co'):
        account_type = 'enterprise'
        role = 'role_pending' # Needs selection

    # Create User
    new_user = User(
        username=username,
        email=email,
        password_hash=generate_password_hash(password),
        role=role,
        account_type=account_type
    )
    db.session.add(new_user)
    db.session.commit()
    
    login_user(new_user)
    return handle_redirect(new_user)

@auth_bp.route('/logout')
@login_required
def logout():
    logout_user()
    return redirect(url_for('auth.login'))

def handle_redirect(user):
    # Generate Token
    token = jwt.encode({
        'user_id': user.id,
        'username': user.username,
        'role': user.role,
        'exp': datetime.datetime.utcnow() + datetime.timedelta(hours=1)
    }, app.config['SECRET_KEY'], algorithm="HS256")

    next_url = request.args.get('next')
    if next_url:
        redirect_url = f"{next_url}?auth_state=true&token={token}&user={user.username}"
        return redirect(redirect_url)
    
    return redirect(url_for('auth.dashboard')) # Fallback to local dashboard or info page

@auth_bp.route('/dashboard')
@login_required
def dashboard():
    return f"Welcome {current_user.username} ({current_user.role})! This is the Auth Service. You should be redirected."

# Localization Helpers (Placeholder)
@app.context_processor
def inject_conf_var():
    return dict(
        get_locale=lambda: 'ar',
        _=lambda x: x # Dummy translation function
    )

app.register_blueprint(auth_bp, url_prefix='/')

# DB Init Script within App context
@app.cli.command("init-db")
def init_db():
    db.create_all()
    print("Database Initialized")

if __name__ == '__main__':
    with app.app_context():
        db.create_all() # Auto-create tables for dev convenience
    app.run(debug=True, port=8000) # Auth service on port 8000
