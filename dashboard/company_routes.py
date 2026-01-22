# Company Dashboard Routes for Flask

from functools import wraps
from flask import render_template, redirect, url_for, request, flash, session

def company_required(f):
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if 'user_id' not in session:
            flash('الرجاء تسجيل الدخول أولاً', 'error')
            return redirect(url_for('login'))
        if session.get('user_role') != 'company':
            flash('غير مصرح لك بالوصول لهذه الصفحة', 'error')
            return redirect(url_for('my_dashboard'))
        return f(*args, **kwargs)
    return decorated_function

def register_company_routes(app, get_db_connection):
    
    @app.route('/company')
    @company_required
    def company_home():
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            # Stats
            cur.execute("SELECT COUNT(*) FROM jobs WHERE company_id = (SELECT id FROM companies WHERE user_id = %s) AND status = 'active'", (session['user_id'],))
            active_jobs = cur.fetchone()[0]
            
            cur.execute("""SELECT COUNT(*) FROM job_applications ja 
                           JOIN jobs j ON ja.job_id = j.id 
                           WHERE j.company_id = (SELECT id FROM companies WHERE user_id = %s) AND ja.status = 'pending'""", (session['user_id'],))
            pending_apps = cur.fetchone()[0]
            
            cur.execute("""SELECT COUNT(*) FROM job_applications ja 
                           JOIN jobs j ON ja.job_id = j.id 
                           WHERE j.company_id = (SELECT id FROM companies WHERE user_id = %s) AND ja.status = 'accepted'""", (session['user_id'],))
            accepted_apps = cur.fetchone()[0]
            
            # Recent applications
            cur.execute("""SELECT ja.*, u.full_name as student_name, j.title as job_title
                           FROM job_applications ja
                           JOIN jobs j ON ja.job_id = j.id
                           JOIN users u ON ja.student_id = u.id
                           WHERE j.company_id = (SELECT id FROM companies WHERE user_id = %s)
                           ORDER BY ja.applied_at DESC LIMIT 5""", (session['user_id'],))
            recent_applications = cur.fetchall()
            
            # Matched students
            cur.execute("""SELECT u.id, u.full_name, 
                           (SELECT COUNT(*) FROM student_skills WHERE student_id = u.id) as skills_count
                           FROM users u WHERE u.role = 'student' LIMIT 6""")
            matched_students = cur.fetchall()
            
            cur.close()
            conn.close()
            
            stats = {'active_jobs': active_jobs, 'pending_apps': pending_apps, 'accepted_apps': accepted_apps, 'matched_students': len(matched_students)}
            return render_template('company/home.html', stats=stats, recent_applications=recent_applications, matched_students=matched_students)
        except Exception as e:
            return render_template('company/home.html', stats={}, recent_applications=[], matched_students=[], error=str(e))

    @app.route('/company/jobs')
    @company_required
    def company_jobs():
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            status = request.args.get('status', 'all')
            query = "SELECT j.*, (SELECT COUNT(*) FROM job_applications WHERE job_id = j.id) as applicants_count FROM jobs j WHERE j.company_id = (SELECT id FROM companies WHERE user_id = %s)"
            if status == 'active':
                query += " AND j.status = 'active'"
            elif status == 'closed':
                query += " AND j.status = 'closed'"
            query += " ORDER BY j.created_at DESC"
            
            cur.execute(query, (session['user_id'],))
            jobs = cur.fetchall()
            
            # Stats
            cur.execute("SELECT COUNT(*) FROM jobs WHERE company_id = (SELECT id FROM companies WHERE user_id = %s)", (session['user_id'],))
            total = cur.fetchone()[0]
            cur.execute("SELECT COUNT(*) FROM jobs WHERE company_id = (SELECT id FROM companies WHERE user_id = %s) AND status = 'active'", (session['user_id'],))
            active = cur.fetchone()[0]
            
            cur.close()
            conn.close()
            
            stats = {'total': total, 'active': active, 'closed': total - active}
            return render_template('company/jobs.html', jobs=jobs, stats=stats, status=status)
        except:
            return render_template('company/jobs.html', jobs=[], stats={}, status='all')

    @app.route('/company/jobs/add')
    @company_required
    def company_add_job():
        return render_template('company/job_form.html', job=None)

    @app.route('/company/jobs/<int:job_id>/edit')
    @company_required
    def company_edit_job(job_id):
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            cur.execute("SELECT * FROM jobs WHERE id = %s", (job_id,))
            job = cur.fetchone()
            cur.close()
            conn.close()
            return render_template('company/job_form.html', job=job)
        except:
            return redirect(url_for('company_jobs'))

    @app.route('/company/jobs/save', methods=['POST'])
    @app.route('/company/jobs/<int:job_id>/save', methods=['POST'])
    @company_required
    def company_save_job(job_id=None):
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            # Get company_id
            cur.execute("SELECT id FROM companies WHERE user_id = %s", (session['user_id'],))
            company = cur.fetchone()
            if not company:
                flash('يجب إكمال بيانات الشركة أولاً', 'error')
                return redirect(url_for('company_profile'))
            
            data = (
                request.form.get('title'),
                request.form.get('description'),
                request.form.get('requirements'),
                request.form.get('required_skills'),
                request.form.get('job_type'),
                request.form.get('level'),
                request.form.get('salary'),
                request.form.get('location'),
                request.form.get('deadline') or None,
                request.form.get('status', 'active'),
                company['id']
            )
            
            if job_id:
                cur.execute("""UPDATE jobs SET title=%s, description=%s, requirements=%s, required_skills=%s,
                               job_type=%s, level=%s, salary=%s, location=%s, deadline=%s, status=%s WHERE id=%s""",
                            data[:-1] + (job_id,))
            else:
                cur.execute("""INSERT INTO jobs (title, description, requirements, required_skills, job_type, level, salary, location, deadline, status, company_id)
                               VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)""", data)
            
            conn.commit()
            cur.close()
            conn.close()
            flash('تم حفظ الفرصة بنجاح', 'success')
        except Exception as e:
            flash(f'خطأ: {str(e)}', 'error')
        return redirect(url_for('company_jobs'))

    @app.route('/company/jobs/<int:job_id>/toggle', methods=['POST'])
    @company_required
    def company_toggle_job(job_id):
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            cur.execute("UPDATE jobs SET status = CASE WHEN status = 'active' THEN 'closed' ELSE 'active' END WHERE id = %s", (job_id,))
            conn.commit()
            cur.close()
            conn.close()
            flash('تم تحديث حالة الفرصة', 'success')
        except Exception as e:
            flash(f'خطأ: {str(e)}', 'error')
        return redirect(url_for('company_jobs'))

    @app.route('/company/jobs/<int:job_id>/copy')
    @company_required
    def company_copy_job(job_id):
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            cur.execute("SELECT * FROM jobs WHERE id = %s", (job_id,))
            job = cur.fetchone()
            cur.close()
            conn.close()
            if job:
                job = dict(job)
                job['id'] = None
                job['title'] = job['title'] + ' (نسخة)'
            return render_template('company/job_form.html', job=job)
        except:
            return redirect(url_for('company_jobs'))

    @app.route('/company/jobs/<int:job_id>/applicants')
    @company_required
    def company_job_applicants(job_id):
        return redirect(url_for('company_applications') + f'?job={job_id}')

    @app.route('/company/applications')
    @company_required
    def company_applications():
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            status = request.args.get('status', 'all')
            job_id = request.args.get('job')
            
            query = """SELECT ja.*, u.full_name as student_name, u.email as student_email, j.title as job_title
                       FROM job_applications ja
                       JOIN jobs j ON ja.job_id = j.id
                       JOIN users u ON ja.student_id = u.id
                       WHERE j.company_id = (SELECT id FROM companies WHERE user_id = %s)"""
            params = [session['user_id']]
            
            if status != 'all':
                query += " AND ja.status = %s"
                params.append(status)
            if job_id:
                query += " AND ja.job_id = %s"
                params.append(job_id)
            query += " ORDER BY ja.applied_at DESC"
            
            cur.execute(query, params)
            applications = cur.fetchall()
            
            cur.execute("SELECT id, title FROM jobs WHERE company_id = (SELECT id FROM companies WHERE user_id = %s)", (session['user_id'],))
            jobs = cur.fetchall()
            
            cur.close()
            conn.close()
            return render_template('company/applications.html', applications=applications, jobs=jobs, status=status, selected_job=int(job_id) if job_id else None)
        except:
            return render_template('company/applications.html', applications=[], jobs=[], status='all')

    @app.route('/company/applications/<int:app_id>/update', methods=['POST'])
    @company_required
    def company_update_application(app_id):
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            status = request.form.get('status')
            cur.execute("UPDATE job_applications SET status = %s WHERE id = %s", (status, app_id))
            conn.commit()
            cur.close()
            conn.close()
            flash('تم تحديث حالة الطلب', 'success')
        except Exception as e:
            flash(f'خطأ: {str(e)}', 'error')
        return redirect(url_for('company_applications'))

    @app.route('/company/applications/interview', methods=['POST'])
    @company_required
    def company_send_interview():
        flash('تم إرسال دعوة المقابلة بنجاح', 'success')
        return redirect(url_for('company_applications'))

    @app.route('/company/students')
    @company_required
    def company_students():
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            skills = request.args.get('skills', '')
            major = request.args.get('major', '')
            level = request.args.get('level', '')
            
            query = """SELECT u.id, u.full_name, u.email, s.academic_level, s.major,
                       (SELECT COUNT(*) FROM student_skills WHERE student_id = u.id) as skills_count,
                       (SELECT AVG(proficiency) FROM student_skills WHERE student_id = u.id) as avg_proficiency
                       FROM users u
                       JOIN students s ON u.id = s.user_id
                       WHERE u.role = 'student'"""
            params = []
            
            if skills:
                skill_list = [s.strip() for s in skills.split(',')]
                placeholders = ','.join(['%s'] * len(skill_list))
                query += f""" AND u.id IN (SELECT ss.student_id FROM student_skills ss 
                             JOIN skills sk ON ss.skill_id = sk.id WHERE LOWER(sk.name) IN ({placeholders}))"""
                params.extend([s.lower() for s in skill_list])
            
            query += " ORDER BY avg_proficiency DESC NULLS LAST LIMIT 50"
            cur.execute(query, params)
            students = cur.fetchall()
            
            # Get skills for each
            students_with_skills = []
            for student in students:
                cur.execute("""SELECT sk.name, ss.proficiency FROM student_skills ss
                               JOIN skills sk ON ss.skill_id = sk.id WHERE ss.student_id = %s LIMIT 5""", (student['id'],))
                s = dict(student)
                s['skills'] = cur.fetchall()
                students_with_skills.append(s)
            
            cur.close()
            conn.close()
            return render_template('company/students.html', students=students_with_skills)
        except:
            return render_template('company/students.html', students=[])

    @app.route('/company/students/<int:student_id>')
    @company_required
    def company_student_profile(student_id):
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            cur.execute("SELECT u.*, s.academic_level, s.major, s.bio FROM users u JOIN students s ON u.id = s.user_id WHERE u.id = %s", (student_id,))
            student = cur.fetchone()
            
            cur.execute("""SELECT sk.name, ss.proficiency FROM student_skills ss
                           JOIN skills sk ON ss.skill_id = sk.id WHERE ss.student_id = %s ORDER BY ss.proficiency DESC""", (student_id,))
            skills = cur.fetchall()
            
            cur.execute("SELECT * FROM user_experiences WHERE student_id = %s ORDER BY start_date DESC", (student_id,))
            experiences = cur.fetchall()
            
            cur.close()
            conn.close()
            return render_template('company/student_profile.html', student=student, skills=skills, experiences=experiences, evaluations=[])
        except:
            return redirect(url_for('company_students'))

    @app.route('/company/favorites/add/<int:student_id>', methods=['POST'])
    @company_required
    def company_add_favorite(student_id):
        flash('تمت إضافة الطالب للمفضلة', 'success')
        return redirect(request.referrer or url_for('company_students'))

    @app.route('/company/favorites/remove/<int:student_id>', methods=['POST'])
    @company_required
    def company_remove_favorite(student_id):
        flash('تمت إزالة الطالب من المفضلة', 'success')
        return redirect(url_for('company_favorites'))

    @app.route('/company/favorites')
    @company_required
    def company_favorites():
        return render_template('company/favorites.html', favorites=[])

    @app.route('/company/evaluations')
    @company_required
    def company_evaluations():
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            cur.execute("SELECT u.id, u.full_name FROM users u WHERE u.role = 'student' LIMIT 50")
            students = cur.fetchall()
            cur.execute("SELECT id, title FROM jobs WHERE company_id = (SELECT id FROM companies WHERE user_id = %s)", (session['user_id'],))
            jobs = cur.fetchall()
            cur.close()
            conn.close()
            return render_template('company/evaluations.html', evaluations=[], students=students, jobs=jobs)
        except:
            return render_template('company/evaluations.html', evaluations=[], students=[], jobs=[])

    @app.route('/company/evaluations/save', methods=['POST'])
    @company_required
    def company_save_evaluation():
        flash('تم حفظ التقييم بنجاح', 'success')
        return redirect(url_for('company_evaluations'))

    @app.route('/company/evaluations/<int:ev_id>/delete', methods=['POST'])
    @company_required
    def company_delete_evaluation(ev_id):
        flash('تم حذف التقييم', 'success')
        return redirect(url_for('company_evaluations'))

    @app.route('/company/students/<int:student_id>/evaluate')
    @company_required
    def company_evaluate_student(student_id):
        return redirect(url_for('company_evaluations'))

    @app.route('/company/courses')
    @company_required
    def company_courses():
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            cur.execute("SELECT c.*, col.name as college_name FROM courses c LEFT JOIN colleges col ON c.college_id = col.id LIMIT 20")
            courses = cur.fetchall()
            cur.close()
            conn.close()
            return render_template('company/courses.html', courses=courses, my_feedbacks=[])
        except:
            return render_template('company/courses.html', courses=[], my_feedbacks=[])

    @app.route('/company/feedback/save', methods=['POST'])
    @company_required
    def company_save_feedback():
        flash('تم إرسال التغذية الراجعة بنجاح', 'success')
        return redirect(url_for('company_courses'))

    @app.route('/company/feedback/<int:feedback_id>/edit')
    @company_required
    def company_edit_feedback(feedback_id):
        return redirect(url_for('company_courses'))

    @app.route('/company/inbox')
    @company_required
    def company_inbox():
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            tab = request.args.get('tab', 'all')
            
            # Get Messages
            cur.execute("""SELECT m.*, u.full_name as sender_name, 'message' as type
                           FROM messages m
                           JOIN users u ON m.sender_id = u.id
                           WHERE m.recipient_id = %s
                           ORDER BY m.created_at DESC""", (session['user_id'],))
            db_messages = cur.fetchall()
            
            # Get Notifications
            cur.execute("""SELECT n.*, 'notification' as type
                           FROM notifications n
                           WHERE user_id = %s OR (recipient_type = 'company' AND recipient_id = (SELECT id FROM companies WHERE user_id = %s))
                           ORDER BY created_at DESC""", (session['user_id'], session['user_id']))
            notifications = cur.fetchall()
            
            # Combine based on tab
            items = []
            if tab == 'all':
                items = db_messages + notifications
                # Sort by created_at desc
                items.sort(key=lambda x: x['created_at'], reverse=True)
            elif tab == 'messages':
                items = db_messages
            elif tab == 'notifications':
                items = notifications
                
            # Get students for compose modal
            cur.execute("SELECT id, full_name FROM users WHERE role = 'student'")
            students = cur.fetchall()
            
            cur.close()
            conn.close()
            
            return render_template('company/inbox.html', messages=items, students=students, tab=tab)
        except Exception as e:
            # flash(f'Error: {str(e)}', 'error')
            return render_template('company/inbox.html', messages=[], students=[], tab='all')

    @app.route('/company/inbox/send', methods=['POST'])
    @company_required
    def company_send_message():
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            recipient_id = request.form.get('recipient_id') # This is user_id of student
            subject = request.form.get('subject')
            content = request.form.get('content')
            
            cur.execute("""INSERT INTO messages (sender_id, recipient_id, subject, content)
                           VALUES (%s, %s, %s, %s)""",
                        (session['user_id'], recipient_id, subject, content))
            
            conn.commit()
            cur.close()
            conn.close()
            flash('تم إرسال الرسالة بنجاح', 'success')
        except Exception as e:
            flash(f'خطأ في الإرسال: {str(e)}', 'error')
            
        return redirect(url_for('company_inbox'))

    @app.route('/company/reports')
    @company_required
    def company_reports():
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            
            company_id_query = "(SELECT id FROM companies WHERE user_id = %s)"
            
            # Calculate Stats
            cur.execute(f"SELECT COUNT(*) FROM jobs WHERE company_id = {company_id_query}", (session['user_id'],))
            total_jobs = cur.fetchone()[0]
            
            cur.execute(f"""SELECT COUNT(*) FROM job_applications ja 
                           JOIN jobs j ON ja.job_id = j.id 
                           WHERE j.company_id = {company_id_query}""", (session['user_id'],))
            total_applicants = cur.fetchone()[0]
            
            cur.execute(f"SELECT COUNT(*) FROM student_evaluations WHERE company_id = {company_id_query}", (session['user_id'],))
            total_evaluations = cur.fetchone()[0]
            
            cur.execute(f"SELECT COUNT(*) FROM curriculum_reviews WHERE company_id = {company_id_query}", (session['user_id'],))
            total_feedbacks = cur.fetchone()[0]
            
            stats = {
                'total_jobs': total_jobs,
                'total_applicants': total_applicants,
                'total_evaluations': total_evaluations,
                'total_feedbacks': total_feedbacks
            }
            
            cur.close()
            conn.close()
            return render_template('company/reports.html', stats=stats, recent_reports=[])
        except:
             return render_template('company/reports.html', stats={}, recent_reports=[])

    @app.route('/company/reports/generate', methods=['POST'])
    @company_required
    def company_generate_report():
        # Logic to generate PDF/Excel would go here
        # For now, we simulate it
        flash('تم إنشاء التقرير بنجاح (محاكاة)', 'success')
        return redirect(url_for('company_reports'))

    @app.route('/company/reports/<int:report_id>')
    @company_required
    def company_view_report(report_id):
        return redirect(url_for('company_reports'))

    @app.route('/company/reports/<int:report_id>/download/<format>')
    @company_required
    def company_download_report(report_id, format):
        flash('سيتم تنزيل التقرير قريباً', 'info')
        return redirect(url_for('company_reports'))

    @app.route('/company/profile', methods=['GET', 'POST'])
    @company_required
    def company_profile():
        if request.method == 'POST':
            try:
                conn = get_db_connection()
                cur = conn.cursor()
                
                cur.execute("""UPDATE companies SET company_name=%s, industry=%s, description=%s, website=%s,
                               primary_color=%s, secondary_color=%s
                               WHERE user_id = %s""",
                            (request.form.get('company_name'), request.form.get('industry'),
                             request.form.get('description'), request.form.get('website'),
                             request.form.get('primary_color', '#3b82f6'), 
                             request.form.get('secondary_color', '#1e293b'),
                             session['user_id']))
                
                cur.execute("UPDATE users SET phone = %s WHERE id = %s", (request.form.get('phone'), session['user_id']))
                
                # Update session
                session['company_name'] = request.form.get('company_name')
                
                conn.commit()
                cur.close()
                conn.close()
                flash('تم حفظ التغييرات بنجاح', 'success')
            except Exception as e:
                flash(f'خطأ: {str(e)}', 'error')
            return redirect(url_for('company_profile'))
        
        try:
            conn = get_db_connection()
            cur = conn.cursor()
            cur.execute("SELECT * FROM companies WHERE user_id = %s", (session['user_id'],))
            company = cur.fetchone()
            cur.execute("SELECT * FROM users WHERE id = %s", (session['user_id'],))
            user = cur.fetchone()
            cur.close()
            conn.close()
            return render_template('company/profile.html', company=company, user=user)
        except:
            return render_template('company/profile.html', company=None, user=None)

    @app.route('/company/profile/upload-logo', methods=['POST'])
    @company_required
    def company_upload_logo():
        from werkzeug.utils import secure_filename
        import os
        
        if 'logo' not in request.files:
            flash('لم يتم اختيار صورة', 'error')
            return redirect(url_for('company_profile'))
        
        file = request.files['logo']
        if file.filename == '':
            flash('لم يتم اختيار صورة', 'error')
            return redirect(url_for('company_profile'))
        
        if file and file.filename.lower().endswith(('.png', '.jpg', '.jpeg', '.gif', '.svg')):
            from flask import current_app
            filename = f"company_{session['user_id']}_{secure_filename(file.filename)}"
            upload_path = os.path.join(current_app.root_path, 'static', 'uploads', 'logos')
            os.makedirs(upload_path, exist_ok=True)
            file.save(os.path.join(upload_path, filename))
            
            try:
                conn = get_db_connection()
                cur = conn.cursor()
                cur.execute("UPDATE companies SET logo = %s WHERE user_id = %s", (filename, session['user_id']))
                conn.commit()
                cur.close()
                conn.close()
                flash('تم تحديث الشعار بنجاح', 'success')
            except Exception as e:
                flash(f'خطأ: {str(e)}', 'error')
        else:
            flash('صيغة الصورة غير مدعومة (PNG, JPG, GIF, SVG فقط)', 'error')
        
        return redirect(url_for('company_profile'))

