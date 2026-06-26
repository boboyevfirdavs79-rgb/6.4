-- 1.task
-- 1. Function
CREATE OR REPLACE FUNCTION get_student_age(p_student_id INT)
RETURNS INT AS $$
DECLARE
    birth DATE;
    age   INT;
BEGIN
    SELECT birth_date INTO birth FROM students WHERE id = p_student_id;
    age := EXTRACT(YEAR FROM AGE(NOW(), birth));
    RETURN age;
END;
$$ LANGUAGE plpgsql;

-- 2. Procedure
CREATE OR REPLACE PROCEDURE enroll_students(p_course_id INT, p_student_ids INT[])
LANGUAGE plpgsql AS $$
DECLARE
    s_id INT;
BEGIN
    FOREACH s_id IN ARRAY p_student_ids LOOP
        INSERT INTO enrollments (student_id, course_id)
        VALUES (s_id, p_course_id)
        ON CONFLICT (student_id, course_id) DO NOTHING;
    END LOOP;
END;
$$;

-- 3. Trigger
CREATE OR REPLACE FUNCTION notify_grade_decrease()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.grade < OLD.grade THEN
        INSERT INTO notifications (student_id, message)
        VALUES (NEW.id, 'Sizning baho pastlashdi');
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_grade_decrease
AFTER UPDATE ON students
FOR EACH ROW
EXECUTE FUNCTION notify_grade_decrease();

-- 4. Function
CREATE OR REPLACE FUNCTION get_avg_grade(p_course_id INT)
RETURNS NUMERIC AS $$
DECLARE
    avg_grade NUMERIC;
END;
$$ LANGUAGE plpgsql;

-- 5. Trigger 
CREATE OR REPLACE FUNCTION check_duplicate_enrollment()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM enrollments
        WHERE student_id = NEW.student_id AND course_id = NEW.course_id
    ) THEN
        RAISE EXCEPTION 'Talaba bu kursga allaqachon yozilgan!';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_duplicate_enrollment
BEFORE INSERT ON enrollments
FOR EACH ROW
EXECUTE FUNCTION check_duplicate_enrollment();
-- 2.task
-- 1. Function
CREATE OR REPLACE FUNCTION get_best_student(p_course_id INT)
RETURNS TABLE(full_name VARCHAR, grade NUMERIC, enrolled_at TIMESTAMP) AS $$
BEGIN
    RETURN QUERY
    SELECT s.full_name, s.grade, e.enrolled_at
    FROM enrollments e
    JOIN students s ON e.student_id = s.id
    WHERE e.course_id = p_course_id
    ORDER BY s.grade DESC
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- 2. Procedure
CREATE OR REPLACE PROCEDURE count_enrolled_students(p_course_id INT, OUT total INT)
LANGUAGE plpgsql AS $$
BEGIN
    SELECT COUNT(*) INTO total FROM enrollments WHERE course_id = p_course_id;
END;
$$;

-- 3. Trigger
CREATE OR REPLACE FUNCTION notify_enrollment()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO notifications (student_id, message)
    VALUES (NEW.student_id, 'Sizning royxatdan otishingiz muvaffaqiyatli amalga oshdi');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_enrollment_notify
AFTER INSERT ON enrollments
FOR EACH ROW
EXECUTE FUNCTION notify_enrollment();