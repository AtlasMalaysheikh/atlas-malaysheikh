import json
from datetime import datetime
from flask import request, jsonify


VEHICLE_TYPES = [
    "سواری و تاکسی",
    "وانت و نیسان",
    "کامیونت و خاور",
    "کامیون و تریلی",
    "مینی‌بوس و اتوبوس",
    "تراکتور",
    "کمباین",
]

AVAILABILITY = ["available", "busy", "inactive"]


def register_jobs_routes(app, connect_db):

    def local_only():
        return request.remote_addr in ("127.0.0.1", "::1")

    def forbidden_salary(data):
        return "salary" in data or "expected_salary" in data

    def profile_and_village(conn, profile_id, village_id):
        profile = conn.execute(
            "SELECT id FROM profiles WHERE id = ?", (profile_id,)
        ).fetchone()

        village = conn.execute(
            "SELECT id FROM villages WHERE id = ? AND is_active = 1",
            (village_id,)
        ).fetchone()

        return profile is not None and village is not None

    def phone_value(row):
        if row["allow_phone"] == 1 and row["phone_verified"] == 1:
            return row["phone"]
        return None

    @app.route("/jobs/seekers", methods=["POST"])
    def create_job_seeker():
        if not local_only():
            return jsonify({"error": "دسترسی غیرمجاز"}), 403

        data = request.get_json(silent=True) or {}

        if forbidden_salary(data):
            return jsonify({"error": "ثبت دستمزد در سامانه مجاز نیست"}), 400

        required = ["profile_id", "skills", "job_type"]
        if any(not data.get(key) for key in required):
            return jsonify({"error": "اطلاعات ضروری کامل نیست"}), 400

        availability = data.get("availability_status", "available")
        if availability not in AVAILABILITY:
            return jsonify({"error": "وضعیت آمادگی کار نامعتبر است"}), 400

        village_id = data.get("village_id", 1)
        conn = connect_db()
        try:
            if not profile_and_village(conn, data["profile_id"], village_id):
                return jsonify({"error": "پروفایل یا روستا معتبر نیست"}), 400

            now = datetime.now().isoformat()
            cur = conn.execute("""
                INSERT INTO job_seekers
                (profile_id, skills, experience, job_type, description,
                 status, created_at, village_id, activity_area,
                 availability_status)
                VALUES (?, ?, ?, ?, ?, 'pending', ?, ?, ?, ?)
            """, (
                data["profile_id"], data["skills"], data.get("experience"),
                data["job_type"], data.get("description"), now, village_id,
                data.get("activity_area", ""), availability
            ))
            conn.commit()
            return jsonify({
                "message": "اطلاعات نیروی کار ثبت شد و در انتظار تأیید است",
                "id": cur.lastrowid
            }), 201
        except Exception:
            conn.rollback()
            app.logger.exception("create job seeker failed")
            return jsonify({"error": "ثبت اطلاعات ناموفق بود"}), 500
        finally:
            conn.close()

    @app.route("/jobs/seekers", methods=["GET"])
    def list_job_seekers():
        if not local_only():
            return jsonify({"error": "دسترسی غیرمجاز"}), 403

        village_id = request.args.get("village_id", 1, type=int)
        conn = connect_db()
        try:
            rows = conn.execute("""
                SELECT j.id, j.skills, j.experience, j.job_type,
                       j.description, j.activity_area,
                       j.availability_status, p.full_name,
                       p.phone, p.allow_phone, p.phone_verified
                FROM job_seekers j
                JOIN profiles p ON p.id = j.profile_id
                JOIN villages v ON v.id = j.village_id
                WHERE j.status = 'approved'
                  AND p.status = 'approved'
                  AND v.is_active = 1
                  AND j.village_id = ?
                  AND j.availability_status = 'available'
                ORDER BY j.created_at DESC
            """, (village_id,)).fetchall()

            result = []
            for row in rows:
                item = dict(row)
                item["phone"] = phone_value(row)
                item.pop("allow_phone", None)
                item.pop("phone_verified", None)
                result.append(item)

            return jsonify(result)
        finally:
            conn.close()

    @app.route("/jobs/groups", methods=["POST"])
    def create_worker_group():
        if not local_only():
            return jsonify({"error": "دسترسی غیرمجاز"}), 403

        data = request.get_json(silent=True) or {}
        if forbidden_salary(data):
            return jsonify({"error": "ثبت دستمزد مجاز نیست"}), 400

        try:
            count = int(data.get("worker_count", 0))
        except (ValueError, TypeError):
            count = 0

        if not data.get("profile_id") or not data.get("specialty") or count < 1:
            return jsonify({"error": "اطلاعات گروه کامل یا معتبر نیست"}), 400

        village_id = data.get("village_id", 1)
        conn = connect_db()
        try:
            if not profile_and_village(conn, data["profile_id"], village_id):
                return jsonify({"error": "پروفایل یا روستا معتبر نیست"}), 400

            cur = conn.execute("""
                INSERT INTO worker_groups
                (profile_id, village_id, specialty, worker_count,
                 activity_area, status, created_at)
                VALUES (?, ?, ?, ?, ?, 'pending', ?)
            """, (
                data["profile_id"], village_id, data["specialty"],
                count, data.get("activity_area", ""),
                datetime.now().isoformat()
            ))
            conn.commit()
            return jsonify({
                "message": "گروه کارگری ثبت شد و در انتظار تأیید است",
                "id": cur.lastrowid
            }), 201
        except Exception:
            conn.rollback()
            app.logger.exception("create worker group failed")
            return jsonify({"error": "ثبت گروه ناموفق بود"}), 500
        finally:
            conn.close()

    @app.route("/jobs/groups", methods=["GET"])
    def list_worker_groups():
        if not local_only():
            return jsonify({"error": "دسترسی غیرمجاز"}), 403

        village_id = request.args.get("village_id", 1, type=int)
        conn = connect_db()
        try:
            rows = conn.execute("""
                SELECT g.id, g.specialty, g.worker_count,
                       g.activity_area, p.full_name,
                       p.phone, p.allow_phone, p.phone_verified
                FROM worker_groups g
                JOIN profiles p ON p.id = g.profile_id
                JOIN villages v ON v.id = g.village_id
                WHERE g.status = 'approved'
                  AND p.status = 'approved'
                  AND v.is_active = 1
                  AND g.village_id = ?
                ORDER BY g.created_at DESC
            """, (village_id,)).fetchall()

            result = []
            for row in rows:
                item = dict(row)
                item["phone"] = phone_value(row)
                item.pop("allow_phone", None)
                item.pop("phone_verified", None)
                result.append(item)
            return jsonify(result)
        finally:
            conn.close()

    @app.route("/jobs/drivers", methods=["POST"])
    def create_driver():
        if not local_only():
            return jsonify({"error": "دسترسی غیرمجاز"}), 403

        data = request.get_json(silent=True) or {}
        if forbidden_salary(data):
            return jsonify({"error": "ثبت دستمزد مجاز نیست"}), 400

        if data.get("vehicle_type") not in VEHICLE_TYPES:
            return jsonify({"error": "نوع وسیله نقلیه معتبر نیست"}), 400

        if not data.get("profile_id"):
            return jsonify({"error": "شناسه پروفایل لازم است"}), 400

        village_id = data.get("village_id", 1)
        conn = connect_db()
        try:
            if not profile_and_village(conn, data["profile_id"], village_id):
                return jsonify({"error": "پروفایل یا روستا معتبر نیست"}), 400

            cur = conn.execute("""
                INSERT INTO driver_profiles
                (profile_id, village_id, vehicle_type, activity_area,
                 status, created_at)
                VALUES (?, ?, ?, ?, 'pending', ?)
            """, (
                data["profile_id"], village_id, data["vehicle_type"],
                data.get("activity_area", ""),
                datetime.now().isoformat()
            ))
            conn.commit()
            return jsonify({
                "message": "اطلاعات راننده ثبت شد و در انتظار تأیید است",
                "id": cur.lastrowid
            }), 201
        except Exception:
            conn.rollback()
            app.logger.exception("create driver failed")
            return jsonify({"error": "ثبت راننده ناموفق بود"}), 500
        finally:
            conn.close()

    @app.route("/jobs/drivers", methods=["GET"])
    def list_drivers():
        if not local_only():
            return jsonify({"error": "دسترسی غیرمجاز"}), 403

        village_id = request.args.get("village_id", 1, type=int)
        conn = connect_db()
        try:
            rows = conn.execute("""
                SELECT d.id, d.vehicle_type, d.activity_area,
                       p.full_name, p.phone, p.allow_phone,
                       p.phone_verified
                FROM driver_profiles d
                JOIN profiles p ON p.id = d.profile_id
                JOIN villages v ON v.id = d.village_id
                WHERE d.status = 'approved'
                  AND p.status = 'approved'
                  AND v.is_active = 1
                  AND d.village_id = ?
                ORDER BY d.created_at DESC
            """, (village_id,)).fetchall()

            result = []
            for row in rows:
                item = dict(row)
                item["phone"] = phone_value(row)
                item.pop("allow_phone", None)
                item.pop("phone_verified", None)
                result.append(item)
            return jsonify(result)
        finally:
            conn.close()

    @app.route("/jobs/postings", methods=["POST"])
    def create_job_posting():
        if not local_only():
            return jsonify({"error": "دسترسی غیرمجاز"}), 403

        data = request.get_json(silent=True) or {}
        if forbidden_salary(data):
            return jsonify({"error": "ثبت دستمزد مجاز نیست"}), 400

        required = ["profile_id", "title", "required_skills", "worker_count"]
        if any(not data.get(key) for key in required):
            return jsonify({"error": "اطلاعات ضروری درخواست کامل نیست"}), 400

        try:
            count = int(data["worker_count"])
        except (ValueError, TypeError):
            count = 0
        if count < 1:
            return jsonify({"error": "تعداد نیرو باید بیشتر از صفر باشد"}), 400

        village_id = data.get("village_id", 1)
        conn = connect_db()
        try:
            if not profile_and_village(conn, data["profile_id"], village_id):
                return jsonify({"error": "پروفایل یا روستا معتبر نیست"}), 400

            cur = conn.execute("""
                INSERT INTO job_postings
                (profile_id, title, workplace, description,
                 required_skills, worker_count, job_type, address,
                 status, created_at, village_id, duration, start_time)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?, ?, ?, ?)
            """, (
                data["profile_id"], data["title"], data.get("workplace"),
                data.get("description"), data["required_skills"], count,
                data.get("job_type"), data.get("address"),
                datetime.now().isoformat(), village_id,
                data.get("duration"), data.get("start_time")
            ))
            conn.commit()
            return jsonify({
                "message": "درخواست نیرو ثبت شد و در انتظار تأیید است",
                "id": cur.lastrowid
            }), 201
        except Exception:
            conn.rollback()
            app.logger.exception("create job posting failed")
            return jsonify({"error": "ثبت درخواست ناموفق بود"}), 500
        finally:
            conn.close()

    @app.route("/jobs/postings", methods=["GET"])
    def list_job_postings():
        if not local_only():
            return jsonify({"error": "دسترسی غیرمجاز"}), 403

        village_id = request.args.get("village_id", 1, type=int)
        conn = connect_db()
        try:
            rows = conn.execute("""
                SELECT j.id, j.title, j.workplace, j.description,
                       j.required_skills, j.worker_count, j.job_type,
                       j.address, j.duration, j.start_time,
                       p.full_name, p.phone, p.allow_phone,
                       p.phone_verified
                FROM job_postings j
                JOIN profiles p ON p.id = j.profile_id
                JOIN villages v ON v.id = j.village_id
                WHERE j.status = 'approved'
                  AND p.status = 'approved'
                  AND v.is_active = 1
                  AND j.village_id = ?
                ORDER BY j.created_at DESC
            """, (village_id,)).fetchall()

            result = []
            for row in rows:
                item = dict(row)
                item["phone"] = phone_value(row)
                item.pop("allow_phone", None)
                item.pop("phone_verified", None)
                result.append(item)
            return jsonify(result)
        finally:
            conn.close()
