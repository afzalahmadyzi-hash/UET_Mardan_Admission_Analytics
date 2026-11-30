-- UET Mardan Admission Analytics
-- Synthetic demo dataset: 10,000 fictional students / admission records
-- Run this script in pgAdmin Query Tool after creating and connecting to:
-- uet_admission_analytics
--
-- IMPORTANT: All records are synthetic and must not be presented as real
-- UET Mardan admission statistics.

-- Clean up previous demo tables so this script can be safely rerun.
DROP VIEW IF EXISTS vw_admission_overview CASCADE;
DROP VIEW IF EXISTS vw_department_enrollment CASCADE;
DROP VIEW IF EXISTS vw_student_background CASCADE;
DROP VIEW IF EXISTS vw_district_enrollment CASCADE;
DROP VIEW IF EXISTS vw_merit_analysis CASCADE;

DROP TABLE IF EXISTS admissions CASCADE;
DROP TABLE IF EXISTS students CASCADE;
DROP TABLE IF EXISTS admission_sessions CASCADE;
DROP TABLE IF EXISTS districts CASCADE;
DROP TABLE IF EXISTS academic_backgrounds CASCADE;
DROP TABLE IF EXISTS programs CASCADE;
DROP TABLE IF EXISTS departments CASCADE;

-- 1. Reference tables
CREATE TABLE departments (
    department_id SERIAL PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    faculty_name VARCHAR(100) NOT NULL
);

CREATE TABLE programs (
    program_id SERIAL PRIMARY KEY,
    program_name VARCHAR(120) NOT NULL UNIQUE,
    department_id INT NOT NULL REFERENCES departments(department_id),
    degree_level VARCHAR(30) NOT NULL DEFAULT 'BS',
    total_seats INT NOT NULL CHECK (total_seats > 0)
);

CREATE TABLE districts (
    district_id SERIAL PRIMARY KEY,
    district_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE academic_backgrounds (
    background_id SERIAL PRIMARY KEY,
    background_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE admission_sessions (
    session_id SERIAL PRIMARY KEY,
    session_year INT NOT NULL UNIQUE
);

-- 2. Student and admission tables
CREATE TABLE students (
    student_id SERIAL PRIMARY KEY,
    student_code VARCHAR(30) NOT NULL UNIQUE,
    gender VARCHAR(20) NOT NULL,
    district_id INT NOT NULL REFERENCES districts(district_id),
    background_id INT NOT NULL REFERENCES academic_backgrounds(background_id),
    is_hafiz BOOLEAN NOT NULL DEFAULT FALSE,
    matric_marks NUMERIC(6,2) NOT NULL,
    matric_total NUMERIC(6,2) NOT NULL DEFAULT 1100,
    intermediate_marks NUMERIC(6,2) NOT NULL,
    intermediate_total NUMERIC(6,2) NOT NULL DEFAULT 1200,
    CHECK (matric_marks BETWEEN 0 AND matric_total),
    CHECK (intermediate_marks BETWEEN 0 AND intermediate_total)
);

CREATE TABLE admissions (
    admission_id SERIAL PRIMARY KEY,
    student_id INT NOT NULL REFERENCES students(student_id),
    program_id INT NOT NULL REFERENCES programs(program_id),
    session_id INT NOT NULL REFERENCES admission_sessions(session_id),
    aggregate NUMERIC(5,2) NOT NULL CHECK (aggregate BETWEEN 0 AND 100),
    admission_category VARCHAR(50) NOT NULL,
    application_status VARCHAR(30) NOT NULL,
    enrollment_status VARCHAR(30) NOT NULL,
    application_date DATE NOT NULL,
    UNIQUE (student_id, session_id)
);

-- 3. Populate departments
INSERT INTO departments (department_name, faculty_name) VALUES
('Computer Science', 'Computing'),
('Software Engineering', 'Computing'),
('Electrical Engineering', 'Engineering'),
('Civil Engineering', 'Engineering'),
('Mechanical Engineering', 'Engineering'),
('Telecommunication Engineering', 'Engineering'),
('Mathematics', 'Basic Sciences'),
('Physics', 'Basic Sciences');

-- 4. Populate degree programs
INSERT INTO programs (program_name, department_id, degree_level, total_seats) VALUES
('BS Computer Science', 1, 'BS', 100),
('BS Artificial Intelligence', 1, 'BS', 50),
('BS Data Science', 1, 'BS', 50),
('BS Software Engineering', 2, 'BS', 60),
('BE Electrical Engineering', 3, 'BE', 60),
('BE Civil Engineering', 4, 'BE', 60),
('BE Mechanical Engineering', 5, 'BE', 50),
('BE Telecommunication Engineering', 6, 'BE', 40),
('BS Mathematics', 7, 'BS', 40),
('BS Physics', 8, 'BS', 40),
('MS Computer Science', 1, 'MS', 25),
('MS Electrical Engineering', 3, 'MS', 20);

-- 5. Populate KPK districts
INSERT INTO districts (district_name) VALUES
('Mardan'),
('Swabi'),
('Peshawar'),
('Nowshera'),
('Swat'),
('Malakand'),
('Buner'),
('Dir Lower'),
('Dir Upper'),
('Charsadda'),
('Kohat'),
('Bannu'),
('Haripur'),
('Abbottabad'),
('Mansehra'),
('Shangla'),
('Karak'),
('Lakki Marwat'),
('Dera Ismail Khan');

-- Remove duplicate district if any (the UNIQUE constraint requires unique values).
DELETE FROM districts
WHERE district_name = 'Charsadda'
  AND district_id <> (
      SELECT MIN(district_id) FROM districts WHERE district_name = 'Charsadda'
  );

-- 6. Academic backgrounds
INSERT INTO academic_backgrounds (background_name) VALUES
('Pre-Engineering'),
('Pre-Medical'),
('ICS'),
('General Science'),
('Arts'),
('DAE'),
('Other');

-- 7. Admission sessions
INSERT INTO admission_sessions (session_year) VALUES
(2022), (2023), (2024), (2025), (2026);

-- 8. Generate 10,000 fictional students
-- Student codes contain no real personal identifiers.
INSERT INTO students (
    student_code, gender, district_id, background_id, is_hafiz,
    matric_marks, matric_total, intermediate_marks, intermediate_total
)
SELECT
    'UET-SYN-' || LPAD(gs::TEXT, 6, '0'),
    CASE WHEN random() < 0.68 THEN 'Male' ELSE 'Female' END,
    (1 + FLOOR(random() * (SELECT COUNT(*) FROM districts)))::INT,
    (1 + FLOOR(random() * (SELECT COUNT(*) FROM academic_backgrounds)))::INT,
    random() < 0.12,
    ROUND((650 + random() * 430)::NUMERIC, 2),
    1100,
    ROUND((650 + random() * 520)::NUMERIC, 2),
    1200
FROM generate_series(1, 10000) AS gs;

-- 9. Generate 10,000 fictional admission records.
-- Each record's application date matches its selected admission session.
WITH generated AS (
    SELECT
        s.student_id,
        (1 + FLOOR(random() * (SELECT COUNT(*) FROM programs)))::INT AS program_id,
        (1 + FLOOR(random() * (SELECT COUNT(*) FROM admission_sessions)))::INT AS session_id,
        ROUND((45 + random() * 54.99)::NUMERIC, 2) AS aggregate,
        random() AS category_roll,
        random() AS status_roll,
        FLOOR(random() * 365)::INT AS day_offset
    FROM students s
)
INSERT INTO admissions (
    student_id, program_id, session_id, aggregate,
    admission_category, application_status, enrollment_status, application_date
)
SELECT
    g.student_id,
    g.program_id,
    g.session_id,
    g.aggregate,
    CASE
        WHEN g.category_roll < 0.72 THEN 'Open Merit'
        WHEN g.category_roll < 0.88 THEN 'Reserved Seat'
        ELSE 'Self Finance'
    END,
    CASE
        WHEN g.status_roll < 0.48 THEN 'Enrolled'
        WHEN g.status_roll < 0.66 THEN 'Offered'
        WHEN g.status_roll < 0.82 THEN 'Rejected'
        WHEN g.status_roll < 0.92 THEN 'Waitlisted'
        ELSE 'Applied'
    END,
    CASE
        WHEN g.status_roll < 0.48 THEN 'Enrolled'
        ELSE 'Not Enrolled'
    END,
    make_date(se.session_year, 1, 1) + g.day_offset
FROM generated g
JOIN admission_sessions se ON se.session_id = g.session_id;

-- 10. Useful indexes for reporting and filtering
CREATE INDEX idx_admissions_session ON admissions(session_id);
CREATE INDEX idx_admissions_program ON admissions(program_id);
CREATE INDEX idx_admissions_status ON admissions(application_status);
CREATE INDEX idx_students_district ON students(district_id);
CREATE INDEX idx_students_background ON students(background_id);

-- 11. Power BI-ready SQL views
CREATE VIEW vw_admission_overview AS
SELECT
    se.session_year,
    COUNT(a.admission_id) AS total_applicants,
    COUNT(*) FILTER (WHERE a.application_status = 'Enrolled') AS total_enrolled,
    COUNT(*) FILTER (WHERE a.application_status = 'Offered') AS total_offers,
    COUNT(*) FILTER (WHERE a.application_status = 'Rejected') AS total_rejected,
    ROUND(AVG(a.aggregate), 2) AS average_aggregate,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE a.application_status = 'Enrolled')
        / NULLIF(COUNT(*), 0), 2
    ) AS enrollment_rate_percent
FROM admissions a
JOIN admission_sessions se ON a.session_id = se.session_id
GROUP BY se.session_year;

CREATE VIEW vw_department_enrollment AS
SELECT
    se.session_year,
    d.department_name,
    p.program_name,
    p.total_seats,
    COUNT(a.admission_id) AS total_applicants,
    COUNT(*) FILTER (WHERE a.application_status = 'Enrolled') AS enrolled_students,
    ROUND(AVG(a.aggregate), 2) AS average_aggregate
FROM admissions a
JOIN programs p ON a.program_id = p.program_id
JOIN departments d ON p.department_id = d.department_id
JOIN admission_sessions se ON a.session_id = se.session_id
GROUP BY se.session_year, d.department_name, p.program_name, p.total_seats;

CREATE VIEW vw_student_background AS
SELECT
    se.session_year,
    ab.background_name,
    s.gender,
    s.is_hafiz,
    COUNT(a.admission_id) AS total_applicants,
    COUNT(*) FILTER (WHERE a.application_status = 'Enrolled') AS enrolled_students,
    ROUND(AVG(a.aggregate), 2) AS average_aggregate
FROM admissions a
JOIN students s ON a.student_id = s.student_id
JOIN academic_backgrounds ab ON s.background_id = ab.background_id
JOIN admission_sessions se ON a.session_id = se.session_id
GROUP BY se.session_year, ab.background_name, s.gender, s.is_hafiz;

CREATE VIEW vw_district_enrollment AS
SELECT
    se.session_year,
    di.district_name,
    COUNT(a.admission_id) AS total_applicants,
    COUNT(*) FILTER (WHERE a.application_status = 'Enrolled') AS enrolled_students
FROM admissions a
JOIN students s ON a.student_id = s.student_id
JOIN districts di ON s.district_id = di.district_id
JOIN admission_sessions se ON a.session_id = se.session_id
GROUP BY se.session_year, di.district_name;

CREATE VIEW vw_merit_analysis AS
SELECT
    se.session_year,
    d.department_name,
    p.program_name,
    ROUND(AVG(a.aggregate), 2) AS average_aggregate,
    MAX(a.aggregate) AS highest_aggregate,
    MIN(a.aggregate) AS lowest_aggregate,
    COUNT(*) AS total_applicants,
    COUNT(*) FILTER (WHERE a.application_status = 'Enrolled') AS enrolled_students
FROM admissions a
JOIN programs p ON a.program_id = p.program_id
JOIN departments d ON p.department_id = d.department_id
JOIN admission_sessions se ON a.session_id = se.session_id
GROUP BY se.session_year, d.department_name, p.program_name;

-- 12. Verify the generated data
SELECT 'departments' AS table_name, COUNT(*) AS row_count FROM departments
UNION ALL
SELECT 'programs', COUNT(*) FROM programs
UNION ALL
SELECT 'students', COUNT(*) FROM students
UNION ALL
SELECT 'admissions', COUNT(*) FROM admissions
UNION ALL
SELECT 'districts', COUNT(*) FROM districts
UNION ALL
SELECT 'academic_backgrounds', COUNT(*) FROM academic_backgrounds
UNION ALL
SELECT 'admission_sessions', COUNT(*) FROM admission_sessions;

-- Preview a few records
SELECT * FROM vw_admission_overview ORDER BY session_year;
SELECT * FROM vw_department_enrollment ORDER BY session_year, department_name;
