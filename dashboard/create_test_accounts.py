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

# Create College Test Account
cur.execute("""
    INSERT INTO users (email, password_hash, full_name, role, phone)
    VALUES ('college@test.com', 'test123', 'كلية الحاسبات', 'college', '777111222')
    ON CONFLICT (email) DO NOTHING
    RETURNING id
""")
college_result = cur.fetchone()
if college_result:
    college_id = college_result[0]
    cur.execute("""
        INSERT INTO colleges (user_id, college_name, university_name, dean, phone)
        VALUES (%s, 'كلية الحاسبات والمعلومات', 'جامعة صنعاء', 'د. أحمد محمد', '777111222')
        ON CONFLICT (user_id) DO NOTHING
    """, (college_id,))
    print(f'College account created with ID: {college_id}')
else:
    print('College account already exists')

# Create Company Test Account
cur.execute("""
    INSERT INTO users (email, password_hash, full_name, role, phone)
    VALUES ('company@test.com', 'test123', 'شركة التقنية', 'company', '777333444')
    ON CONFLICT (email) DO NOTHING
    RETURNING id
""")
company_result = cur.fetchone()
if company_result:
    company_id = company_result[0]
    cur.execute("""
        INSERT INTO companies (user_id, company_name, company_type, phone, status)
        VALUES (%s, 'شركة التقنية المتقدمة', 'تقنية المعلومات', '777333444', 'active')
        ON CONFLICT (user_id) DO NOTHING
    """, (company_id,))
    print(f'Company account created with ID: {company_id}')
else:
    print('Company account already exists')

conn.commit()
cur.close()
conn.close()
print('Done!')
