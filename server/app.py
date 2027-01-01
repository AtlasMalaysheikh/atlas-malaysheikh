import json
import re
from flask import Flask, request, jsonify
import sqlite3
import hmac
from pathlib import Path
from datetime import datetime
from functools import wraps
from uuid import uuid4
from flask import send_from_directory
from jobs_api import register_jobs_routes
from auth_api import register_auth_routes
from business_categories import (
    init_business_categories,
    register_business_category_routes,
)
from market_schema import init_market_schema
from market_api import register_market_routes

app = Flask(__name__)

BASE_DIR = Path(__file__).resolve().parent
DB = BASE_DIR / "atlas.db"
TOKEN_FILE = BASE_DIR / "admin_token.txt"


def connect_db():
    conn = sqlite3.connect(DB, timeout=30)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    conn.execute("PRAGMA busy_timeout = 30000")
    return conn


get_current_user = register_auth_routes(app, connect_db, BASE_DIR)
app.config["VILLAGE_ID"] = 1
register_jobs_routes(app, connect_db, get_current_user)




PHOTO_DIR = BASE_DIR / "uploads" / "profiles"
PHOTO_DIR.mkdir(parents=True, exist_ok=True)
app.config["MAX_CONTENT_LENGTH"] = 52 * 1024 * 1024

@app.route("/profiles/<int:profile_id>/photo", methods=["POST"])
def upload_profile_photo(profile_id):
    current_user = get_current_user()
    if not current_user:
        return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

    if current_user["id"] != profile_id:
        return jsonify({"error": "اجازه تغییر عکس این پروفایل را ندارید"}), 403

    uploaded = request.files.get("photo")
    if not uploaded or not uploaded.filename:
        return jsonify({"error": "فایلی انتخاب نشده است"}), 400

    if len(uploaded.read(5 * 1024 * 1024 + 1)) > 5 * 1024 * 1024:
        return jsonify({"error": "حجم عکس پروفایل نباید بیشتر از ۵ مگابایت باشد"}), 413
    uploaded.stream.seek(0)

    ext = Path(uploaded.filename).suffix.lower()
    if ext not in (".jpg", ".jpeg", ".png", ".webp"):
        return jsonify({"error": "فرمت عکس مجاز نیست"}), 400

    conn = connect_db()
    try:
        profile = conn.execute(
            "SELECT id FROM profiles WHERE id = ?", (profile_id,)
        ).fetchone()

        if not profile:
            return jsonify({"error": "پروفایل پیدا نشد"}), 404

        filename = f"{uuid4().hex}{ext}"
        uploaded.save(PHOTO_DIR / filename)

        photo_path = f"uploads/profiles/{filename}"
        conn.execute(
            "UPDATE profiles SET photo_path = ? WHERE id = ?",
            (photo_path, profile_id)
        )
        conn.commit()

        return jsonify({
            "message": "عکس پروفایل با موفقیت ذخیره شد",
            "photo_path": photo_path,
            "photo_url": f"/profile-photos/{filename}"
        }), 200
    except Exception:
        conn.rollback()
        app.logger.exception("خطا در ذخیره عکس پروفایل")
        return jsonify({"error": "ذخیره عکس انجام نشد"}), 500
    finally:
        conn.close()


@app.route("/profile-photos/<filename>", methods=["GET"])
def get_profile_photo(filename):
    return send_from_directory(PHOTO_DIR, filename)


@app.route("/profiles/<int:profile_id>/photo", methods=["GET"])
def public_profile_photo_info(profile_id):
    conn = connect_db()
    try:
        profile = conn.execute(
            "SELECT photo_path FROM profiles WHERE id = ?",
            (profile_id,)
        ).fetchone()

        if not profile:
            return jsonify({"error": "پروفایل پیدا نشد"}), 404

        photo_url = None
        if profile["photo_path"]:
            photo_url = f"/profile-photos/{Path(profile['photo_path']).name}"

        return jsonify({"photo_url": photo_url}), 200
    finally:
        conn.close()


def create_table():
    conn = connect_db()

    conn.execute("""
        CREATE TABLE IF NOT EXISTS businesses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            owner TEXT NOT NULL,
            phone TEXT NOT NULL,
            category TEXT NOT NULL,
            address TEXT,
            description TEXT,
            allow_phone INTEGER DEFAULT 0,
            status TEXT DEFAULT 'pending',
            created_at TEXT
        )
    """)
    conn.execute("""
        CREATE TABLE IF NOT EXISTS profiles (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            full_name TEXT NOT NULL,
            phone TEXT NOT NULL UNIQUE,
            phone_verified INTEGER DEFAULT 0,
            photo_path TEXT,
            bio TEXT,
            address TEXT,
            allow_phone INTEGER DEFAULT 0,
            status TEXT DEFAULT 'pending',
            created_at TEXT NOT NULL
        )
    """)
    columns = [
        row["name"]
        for row in conn.execute("PRAGMA table_info(businesses)").fetchall()
    ]

    if "profile_id" not in columns:
        conn.execute("ALTER TABLE businesses ADD COLUMN profile_id INTEGER")

    conn.execute("""
        CREATE TABLE IF NOT EXISTS profile_edit_requests (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            profile_id INTEGER NOT NULL,
            new_full_name TEXT,
            new_bio TEXT,
            new_address TEXT,
            new_allow_phone INTEGER,
            status TEXT NOT NULL DEFAULT 'pending',
            created_at TEXT NOT NULL,
            reviewed_at TEXT,
            FOREIGN KEY(profile_id) REFERENCES profiles(id)
        )
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS admin_audit_log (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            action TEXT NOT NULL,
            business_id INTEGER,
            details TEXT,
            created_at TEXT NOT NULL
        )
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS business_edit_requests (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            business_id INTEGER NOT NULL,
            profile_id INTEGER NOT NULL,
            request_type TEXT NOT NULL CHECK(
                request_type IN ('edit', 'delete')
            ),
            new_data TEXT,
            status TEXT NOT NULL DEFAULT 'pending',
            created_at TEXT NOT NULL,
            reviewed_at TEXT,
            FOREIGN KEY(business_id) REFERENCES businesses(id),
            FOREIGN KEY(profile_id) REFERENCES profiles(id)
        )
    """)

    init_business_categories(conn)
    init_market_schema(conn, village_id=app.config["VILLAGE_ID"])
    conn.commit()
    conn.close()


def log_action(conn, action, business_id, details=""):
    conn.execute("""
        INSERT INTO admin_audit_log
        (action, business_id, details, created_at)
        VALUES (?, ?, ?, ?)
    """, (action, business_id, details, datetime.now().isoformat()))


def admin_required(func):
    @wraps(func)
    def wrapper(*args, **kwargs):
        if not TOKEN_FILE.exists():
            return jsonify({"error": "کلید مدیر تنظیم نشده است"}), 503

        saved_token = TOKEN_FILE.read_text().strip()
        received_token = request.headers.get("Authorization", "")

        if not received_token.startswith("Bearer "):
            return jsonify({"error": "دسترسی غیرمجاز"}), 401

        received_token = received_token[7:]

        if not saved_token or not hmac.compare_digest(
            received_token, saved_token
        ):
            return jsonify({"error": "دسترسی غیرمجاز"}), 401

        return func(*args, **kwargs)
    return wrapper



register_business_category_routes(app, connect_db, admin_required)

register_market_routes(app, connect_db, get_current_user, admin_required)


# مدیریت درخواست‌های کاریابی
ADMIN_JOB_TABLES = {
    "seekers": (
        "job_seekers",
        """j.id, j.profile_id, j.skills, j.experience, j.job_type,
           j.description, j.activity_area, j.availability_status,
           j.status, j.created_at, j.expires_at"""
    ),
    "groups": (
        "worker_groups",
        """j.id, j.profile_id, j.specialty, j.worker_count,
           j.activity_area, j.status, j.created_at, j.expires_at"""
    ),
    "drivers": (
        "driver_profiles",
        """j.id, j.profile_id, j.vehicle_type, j.activity_area,
           j.status, j.created_at, j.expires_at"""
    ),
    "postings": (
        "job_postings",
        """j.id, j.profile_id, j.title, j.workplace, j.description,
           j.required_skills, j.worker_count, j.job_type, j.address,
           j.duration, j.start_time, j.status, j.created_at, j.expires_at"""
    ),
}


@app.route("/admin/jobs/<kind>", methods=["GET"])
@admin_required
def admin_list_jobs(kind):
    if kind not in ADMIN_JOB_TABLES:
        return jsonify({"error": "نوع درخواست نامعتبر است"}), 404

    status = request.args.get("status", "pending")
    allowed_statuses = ("pending", "approved", "rejected", "all")
    if status not in allowed_statuses:
        return jsonify({"error": "وضعیت نامعتبر است"}), 400

    table, fields = ADMIN_JOB_TABLES[kind]
    village_id = request.args.get("village_id", 1, type=int)

    conn = connect_db()
    try:
        sql = f"""
            SELECT {fields},
                   p.full_name,
                   CASE
                     WHEN p.allow_phone = 1 AND p.phone_verified = 1
                     THEN p.phone ELSE ''
                   END AS contact_phone
            FROM {table} j
            JOIN profiles p ON p.id = j.profile_id
            WHERE j.village_id = ?
        """
        params = [village_id]

        if status != "all":
            sql += " AND j.status = ?"
            params.append(status)

        sql += " ORDER BY j.created_at DESC"
        rows = conn.execute(sql, params).fetchall()
        return jsonify([dict(row) for row in rows])
    finally:
        conn.close()


@app.route(
    "/admin/jobs/<kind>/<int:record_id>/<action>",
    methods=["POST"]
)
@admin_required
def admin_review_job(kind, record_id, action):
    if kind not in ADMIN_JOB_TABLES:
        return jsonify({"error": "نوع درخواست نامعتبر است"}), 404

    if action not in ("approve", "reject"):
        return jsonify({"error": "عملیات نامعتبر است"}), 400

    table, _ = ADMIN_JOB_TABLES[kind]
    new_status = "approved" if action == "approve" else "rejected"

    conn = connect_db()
    try:
        cursor = conn.execute(
            f"""
            UPDATE {table}
            SET status = ?
            WHERE id = ? AND village_id = ? AND status = 'pending'
            """,
            (new_status, record_id, 1)
        )

        if cursor.rowcount == 0:
            conn.rollback()
            return jsonify({
                "error": "درخواست پیدا نشد یا قبلاً بررسی شده است"
            }), 404

        conn.commit()
        return jsonify({
            "message": "وضعیت درخواست تغییر کرد",
            "id": record_id,
            "status": new_status
        })
    except Exception:
        conn.rollback()
        app.logger.exception("Job review failed")
        return jsonify({"error": "بررسی درخواست انجام نشد"}), 500
    finally:
        conn.close()


# مدیریت پروفایل‌های کاربران
@app.route("/admin/profiles", methods=["GET"])
@admin_required
def admin_list_profiles():
    status = request.args.get("status", "pending")
    if status not in ("pending", "approved", "rejected", "all"):
        return jsonify({"error": "وضعیت نامعتبر است"}), 400

    conn = connect_db()
    try:
        sql = """
            SELECT id, full_name, phone_verified, photo_path,
                   bio, created_at, status
            FROM profiles
        """
        params = []

        if status != "all":
            sql += " WHERE status = ?"
            params.append(status)

        sql += " ORDER BY created_at DESC"
        rows = conn.execute(sql, params).fetchall()
        return jsonify([dict(row) for row in rows])
    finally:
        conn.close()


@app.route("/admin/profiles/<int:profile_id>/<action>", methods=["POST"])
@admin_required
def admin_review_profile(profile_id, action):
    if action not in ("approve", "reject"):
        return jsonify({"error": "عملیات نامعتبر است"}), 400

    new_status = "approved" if action == "approve" else "rejected"
    conn = connect_db()

    try:
        cursor = conn.execute(
            """
            UPDATE profiles
            SET status = ?
            WHERE id = ? AND status = 'pending'
            """,
            (new_status, profile_id)
        )

        if cursor.rowcount == 0:
            conn.rollback()
            return jsonify({
                "error": "پروفایل پیدا نشد یا قبلاً بررسی شده است"
            }), 404

        conn.commit()
        return jsonify({
            "message": "وضعیت پروفایل تغییر کرد",
            "id": profile_id,
            "status": new_status
        })
    except Exception:
        conn.rollback()
        app.logger.exception("Profile review failed")
        return jsonify({"error": "بررسی پروفایل انجام نشد"}), 500
    finally:
        conn.close()


@app.route("/")
def home():
    return jsonify({
        "project": "اطلس جامع مالای‌شیخ",
        "status": "server_online"
    })


@app.route("/health")
def health():
    return jsonify({"status": "ok"})


@app.route("/businesses", methods=["POST"])
def add_business():
    current_user = get_current_user()
    if not current_user:
        return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

    data = request.get_json(silent=True) or {}
    name = str(data.get("name", "")).strip()

    if not name:
        return jsonify({"error": "نام کسب‌وکار الزامی است"}), 400

    profile_id = current_user["id"]
    owner = current_user["full_name"]
    phone = current_user["phone"]
    now = datetime.now().isoformat()

    category_id = data.get("category_id")
    subcategory_id = data.get("subcategory_id")
    custom_name = str(data.get("custom_subcategory_name", "")).strip()

    conn = connect_db()
    try:
        profile = conn.execute(
            "SELECT id FROM profiles WHERE id = ?",
            (profile_id,)
        ).fetchone()

        if not profile:
            return jsonify({"error": "پروفایل صاحب حساب پیدا نشد"}), 404

        if category_id is not None or subcategory_id is not None:
            try:
                category_id = int(category_id)
                subcategory_id = int(subcategory_id)
            except (TypeError, ValueError):
                return jsonify({"error": "رسته و زیرشاخه معتبر نیستند"}), 400

            parent = conn.execute("""
                SELECT id, name
                FROM business_categories
                WHERE id = ? AND parent_id IS NULL AND active = 1
            """, (category_id,)).fetchone()

            if not parent:
                return jsonify({"error": "رسته اصلی معتبر نیست"}), 400

            child = conn.execute("""
                SELECT id, code, name
                FROM business_categories
                WHERE id = ? AND parent_id = ? AND active = 1
            """, (subcategory_id, category_id)).fetchone()

            if not child:
                return jsonify({"error": "زیرشاخه انتخاب‌شده متعلق به این رسته نیست"}), 400

            if child["code"] == "other" and not custom_name:
                return jsonify({"error": "عنوان دلخواه را وارد کنید"}), 400

            category = parent["name"]

        else:
            category = str(data.get("category", "")).strip()
            if not category:
                return jsonify({"error": "دسته شغلی الزامی است"}), 400

            category_id = None
            subcategory_id = None
            custom_name = None

        cursor = conn.execute("""
            INSERT INTO businesses
            (name, owner, phone, category, address, description,
             allow_phone, status, created_at, profile_id,
             category_id, subcategory_id, custom_subcategory_name)
            VALUES (?, ?, ?, ?, ?, ?, ?, 'pending', ?, ?, ?, ?, ?)
        """, (
            name,
            owner,
            phone,
            category,
            str(data.get("address", "")).strip(),
            str(data.get("description", "")).strip(),
            1 if data.get("allow_phone") else 0,
            now,
            profile_id,
            category_id,
            subcategory_id,
            custom_name
        ))

        business_id = cursor.lastrowid
        conn.commit()

    except Exception:
        conn.rollback()
        app.logger.exception("Business registration failed")
        return jsonify({"error": "ثبت درخواست انجام نشد"}), 500
    finally:
        conn.close()

    return jsonify({
        "message": "درخواست ثبت شد و منتظر تأیید مدیر است",
        "id": business_id,
        "profile_id": profile_id,
        "status": "pending"
    }), 201


@app.route("/businesses", methods=["GET"])
def list_businesses():
    conn = connect_db()
    try:
        rows = conn.execute("""
            SELECT
                b.id,
                b.profile_id,
                b.name,
                b.owner,
                b.category,
                b.category_id,
                b.subcategory_id,
                b.custom_subcategory_name,
                c.name AS category_name,
                s.name AS subcategory_name,
                b.address,
                b.description,
                CASE
                    WHEN b.allow_phone = 1
                     AND p.allow_phone = 1
                     AND p.phone_verified = 1
                    THEN b.phone
                    ELSE NULL
                END AS phone
            FROM businesses b
            LEFT JOIN profiles p ON p.id = b.profile_id
            LEFT JOIN business_categories c ON c.id = b.category_id
            LEFT JOIN business_categories s ON s.id = b.subcategory_id
            WHERE b.status = 'approved'
            ORDER BY b.id DESC
        """).fetchall()

        return jsonify([dict(row) for row in rows])
    finally:
        conn.close()


@app.route("/admin/businesses/pending", methods=["GET"])
@admin_required
def pending_businesses():
    conn = connect_db()
    rows = conn.execute("""
        SELECT * FROM businesses
        WHERE status = 'pending'
        ORDER BY id DESC
    """).fetchall()
    conn.close()
    return jsonify([dict(row) for row in rows])


# مشاهده همه مشاغل با فیلتر وضعیت، تاریخ و جست‌وجو
@app.route("/admin/businesses", methods=["GET"])
@admin_required
def all_businesses():
    status = request.args.get("status", "all")
    date_from = request.args.get("from", "")
    date_to = request.args.get("to", "")
    q = request.args.get("q", "").strip()

    allowed_statuses = ["all", "pending", "approved", "rejected", "deleted"]

    if status not in allowed_statuses:
        return jsonify({"error": "وضعیت نامعتبر است"}), 400

    sql = "SELECT * FROM businesses WHERE 1=1"
    params = []

    if status != "all":
        sql += " AND status = ?"
        params.append(status)

    if date_from:
        sql += " AND date(created_at) >= date(?)"
        params.append(date_from)

    if date_to:
        sql += " AND date(created_at) <= date(?)"
        params.append(date_to)

    if q:
        sql += """
            AND (
                name LIKE ? OR owner LIKE ? OR
                phone LIKE ? OR category LIKE ?
            )
        """
        term = f"%{q}%"
        params.extend([term, term, term, term])

    sql += " ORDER BY id DESC"

    conn = connect_db()
    rows = conn.execute(sql, params).fetchall()
    conn.close()

    return jsonify([dict(row) for row in rows])


# آمار داشبورد
@app.route("/admin/stats", methods=["GET"])
@admin_required
def admin_stats():
    conn = connect_db()

    total = conn.execute("""
        SELECT COUNT(*) FROM businesses WHERE status != 'deleted'
    """).fetchone()[0]

    pending = conn.execute("""
        SELECT COUNT(*) FROM businesses WHERE status = 'pending'
    """).fetchone()[0]

    approved = conn.execute("""
        SELECT COUNT(*) FROM businesses WHERE status = 'approved'
    """).fetchone()[0]

    rejected = conn.execute("""
        SELECT COUNT(*) FROM businesses WHERE status = 'rejected'
    """).fetchone()[0]

    deleted = conn.execute("""
        SELECT COUNT(*) FROM businesses WHERE status = 'deleted'
    """).fetchone()[0]

    today = conn.execute("""
        SELECT COUNT(*) FROM businesses
        WHERE date(created_at) = date('now', 'localtime')
    """).fetchone()[0]

    month = conn.execute("""
        SELECT COUNT(*) FROM businesses
        WHERE strftime('%Y-%m', created_at) =
              strftime('%Y-%m', 'now', 'localtime')
    """).fetchone()[0]

    conn.close()

    return jsonify({
        "total": total,
        "pending": pending,
        "approved": approved,
        "rejected": rejected,
        "deleted": deleted,
        "today": today,
        "month": month
    })


# ویرایش اطلاعات کسب‌وکار
@app.route("/admin/businesses/<int:business_id>", methods=["PUT"])
@admin_required
def edit_business(business_id):
    data = request.get_json(silent=True) or {}

    allowed_fields = [
        "name", "owner", "phone", "category",
        "address", "description", "allow_phone"
    ]

    updates = {
        key: data[key]
        for key in allowed_fields
        if key in data
    }

    if not updates:
        return jsonify({"error": "اطلاعاتی برای ویرایش ارسال نشده است"}), 400

    for key in ["name", "owner", "phone", "category"]:
        if key in updates and not str(updates[key]).strip():
            return jsonify({"error": "فیلدهای ضروری نمی‌توانند خالی باشند"}), 400

    if "allow_phone" in updates:
        updates["allow_phone"] = 1 if updates["allow_phone"] else 0

    conn = connect_db()

    exists = conn.execute(
        "SELECT id FROM businesses WHERE id = ? AND status != 'deleted'",
        (business_id,)
    ).fetchone()

    if not exists:
        conn.close()
        return jsonify({"error": "کسب‌وکار پیدا نشد"}), 404

    fields = ", ".join(f"{key} = ?" for key in updates)
    values = list(updates.values()) + [business_id]

    conn.execute(
        f"UPDATE businesses SET {fields} WHERE id = ?",
        values
    )

    log_action(conn, "edit", business_id, ",".join(updates.keys()))
    conn.commit()
    conn.close()

    return jsonify({"message": "اطلاعات ویرایش شد", "id": business_id})


# حذف نرم
@app.route("/admin/businesses/<int:business_id>", methods=["DELETE"])
@admin_required
def delete_business(business_id):
    conn = connect_db()

    cursor = conn.execute("""
        UPDATE businesses SET status = 'deleted'
        WHERE id = ? AND status != 'deleted'
    """, (business_id,))

    if cursor.rowcount == 0:
        conn.close()
        return jsonify({"error": "کسب‌وکار پیدا نشد یا قبلاً حذف شده است"}), 404

    log_action(conn, "delete", business_id)
    conn.commit()
    conn.close()

    return jsonify({"message": "کسب‌وکار به بخش حذف‌شده‌ها منتقل شد"})


# بازیابی کسب‌وکار حذف‌شده
@app.route("/admin/businesses/<int:business_id>/restore", methods=["POST"])
@admin_required
def restore_business(business_id):
    conn = connect_db()

    cursor = conn.execute("""
        UPDATE businesses SET status = 'pending'
        WHERE id = ? AND status = 'deleted'
    """, (business_id,))

    if cursor.rowcount == 0:
        conn.close()
        return jsonify({"error": "مورد حذف‌شده پیدا نشد"}), 404

    log_action(conn, "restore", business_id)
    conn.commit()
    conn.close()

    return jsonify({
        "message": "کسب‌وکار بازیابی شد و برای بررسی به صف انتظار برگشت"
    })


@app.route("/admin/businesses/<int:business_id>/approve",
           methods=["POST"])
@admin_required
def approve_business(business_id):
    conn = connect_db()

    cursor = conn.execute("""
        UPDATE businesses SET status = 'approved'
        WHERE id = ? AND status = 'pending'
    """, (business_id,))

    if cursor.rowcount == 0:
        conn.close()
        return jsonify({
            "error": "درخواست پیدا نشد یا قبلاً بررسی شده است"
        }), 404

    log_action(conn, "approve", business_id)
    conn.commit()
    conn.close()

    return jsonify({
        "message": "کسب‌وکار تأیید شد",
        "id": business_id,
        "status": "approved"
    })


@app.route("/admin/businesses/<int:business_id>/reject",
           methods=["POST"])
@admin_required
def reject_business(business_id):
    conn = connect_db()

    cursor = conn.execute("""
        UPDATE businesses SET status = 'rejected'
        WHERE id = ? AND status = 'pending'
    """, (business_id,))

    if cursor.rowcount == 0:
        conn.close()
        return jsonify({
            "error": "درخواست پیدا نشد یا قبلاً بررسی شده است"
        }), 404

    log_action(conn, "reject", business_id)
    conn.commit()
    conn.close()

    return jsonify({
        "message": "درخواست رد شد",
        "id": business_id,
        "status": "rejected"
    })


# مشاهده سوابق اقدامات مدیر
@app.route("/admin/logs", methods=["GET"])
@admin_required
def admin_logs():
    conn = connect_db()
    rows = conn.execute("""
        SELECT * FROM admin_audit_log
        ORDER BY id DESC LIMIT 200
    """).fetchall()
    conn.close()
    return jsonify([dict(row) for row in rows])


# مشاهده و جست‌وجوی تخصص‌های افراد
@app.route("/admin/profile-skills", methods=["GET"])
@admin_required
def admin_profile_skills():
    status = request.args.get("status", "all")
    q = request.args.get("q", "").strip()

    conn = connect_db()

    sql = """
        SELECT s.*, p.full_name, p.phone
        FROM profile_skills s
        JOIN profiles p ON p.id = s.profile_id
        WHERE 1=1
    """
    params = []

    if status != "all":
        sql += " AND s.status = ?"
        params.append(status)

    if q:
        sql += " AND (s.skill_name LIKE ? OR p.full_name LIKE ?)"
        params.extend([f"%{q}%", f"%{q}%"])

    sql += " ORDER BY s.id DESC"

    rows = conn.execute(sql, params).fetchall()
    conn.close()

    return jsonify([dict(row) for row in rows])


# تأیید تخصص
@app.route("/admin/profile-skills/<int:skill_id>/approve",
           methods=["POST"])
@admin_required
def approve_profile_skill(skill_id):
    conn = connect_db()

    cursor = conn.execute("""
        UPDATE profile_skills
        SET status = 'approved'
        WHERE id = ? AND status = 'pending'
    """, (skill_id,))

    if cursor.rowcount == 0:
        conn.close()
        return jsonify({"error": "تخصص پیدا نشد یا قبلاً بررسی شده است"}), 404

    log_action(conn, "approve_skill", skill_id, "تأیید تخصص")
    conn.commit()
    conn.close()

    return jsonify({
        "message": "تخصص تأیید شد",
        "id": skill_id,
        "status": "approved"
    })


# رد تخصص
@app.route("/admin/profile-skills/<int:skill_id>/reject",
           methods=["POST"])
@admin_required
def reject_profile_skill(skill_id):
    conn = connect_db()

    cursor = conn.execute("""
        UPDATE profile_skills
        SET status = 'rejected'
        WHERE id = ? AND status = 'pending'
    """, (skill_id,))

    if cursor.rowcount == 0:
        conn.close()
        return jsonify({"error": "تخصص پیدا نشد یا قبلاً بررسی شده است"}), 404

    log_action(conn, "reject_skill", skill_id, "رد تخصص")
    conn.commit()
    conn.close()

    return jsonify({
        "message": "تخصص رد شد",
        "id": skill_id,
        "status": "rejected"
    })


# نمایش پروفایل عمومی و فعالیت‌های تأییدشده شخص

# جست‌وجوی آزمایشی پروفایل با شماره موبایل؛ فقط دسترسی محلی
@app.route("/profiles/lookup", methods=["GET"])
def lookup_profile():
    if request.remote_addr not in ("127.0.0.1", "::1"):
        return jsonify({"error": "دسترسی غیرمجاز"}), 403

    phone = request.args.get("phone", "").strip()
    if not phone:
        return jsonify({"error": "شماره موبایل وارد نشده است"}), 400

    conn = connect_db()
    try:
        profile = conn.execute(
            "SELECT id, full_name FROM profiles WHERE phone = ?",
            (phone,)
        ).fetchone()

        if not profile:
            return jsonify({"exists": False}), 200

        return jsonify({
            "exists": True,
            "profile_id": profile["id"],
            "full_name": profile["full_name"]
        }), 200
    finally:
        conn.close()


@app.route("/profiles/<int:profile_id>", methods=["GET"])
def public_profile(profile_id):
    conn = connect_db()

    try:
        profile = conn.execute("""
            SELECT id, full_name, bio, address,
                   allow_phone, phone, phone_verified, status, photo_path
            FROM profiles
            WHERE id = ?
        """, (profile_id,)).fetchone()

        if not profile or profile["status"] != "approved":
            return jsonify({"error": "پروفایل عمومی پیدا نشد"}), 404

        show_phone = (
            profile["allow_phone"] == 1
            and profile["phone_verified"] == 1
        )

        result = {
            "id": profile["id"],
            "full_name": profile["full_name"],
            "photo_url": (
                f"/profile-photos/{Path(profile['photo_path']).name}"
                if profile["photo_path"] else None
            ),
            "bio": profile["bio"],
            "address": None,  # نشانی شخصی در پروفایل عمومی نمایش داده نمی‌شود
            "phone": profile["phone"] if show_phone else None,
            "businesses": [],
            "skills": [],
            "roles": [],
            "activities": []
        }

        # نقش‌های ثبت‌شده شخص
        role_rows = conn.execute("""
            SELECT role
            FROM profile_roles
            WHERE profile_id = ?
            ORDER BY id
        """, (profile_id,)).fetchall()

        result["roles"] = [
            {
                "role": row["role"],
                "title": ALLOWED_PROFILE_ROLES.get(
                    row["role"], row["role"]
                )
            }
            for row in role_rows
        ]

        businesses = conn.execute("""
            SELECT id, name, category, address, description,
                   phone, allow_phone
            FROM businesses
            WHERE profile_id = ? AND status = 'approved'
            ORDER BY id DESC
        """, (profile_id,)).fetchall()

        for item in businesses:
            data = dict(item)
            if not (show_phone and data["allow_phone"] == 1):
                data["phone"] = None
            result["businesses"].append(data)

        skills = conn.execute("""
            SELECT id, skill_name, description
            FROM profile_skills
            WHERE profile_id = ? AND status = 'approved'
            ORDER BY id DESC
        """, (profile_id,)).fetchall()

        result["skills"] = [dict(item) for item in skills]

        records = conn.execute("""
            SELECT r.id, r.module_id, r.data_json,
                   r.created_at, r.expires_at,
                   m.slug, m.title
            FROM module_records r
            JOIN modules m ON m.id = r.module_id
            WHERE r.profile_id = ?
              AND r.status = 'approved'
              AND r.visibility = 'public'
              AND r.deleted_at IS NULL
              AND m.enabled = 1
              AND (r.expires_at IS NULL OR r.expires_at > ?)
            ORDER BY r.id DESC
        """, (profile_id, datetime.now().isoformat())).fetchall()

        for record in records:
            fields = conn.execute("""
                SELECT field_key
                FROM module_fields
                WHERE module_id = ?
                  AND enabled = 1
                  AND public_visible = 1
            """, (record["module_id"],)).fetchall()

            allowed_keys = {field["field_key"] for field in fields}

            try:
                raw_data = __import__("json").loads(record["data_json"])
                public_data = {
                    key: value
                    for key, value in raw_data.items()
                    if key in allowed_keys
                }
            except (ValueError, AttributeError):
                public_data = {}

            result["activities"].append({
                "id": record["id"],
                "module": record["slug"],
                "title": record["title"],
                "data": public_data,
                "created_at": record["created_at"],
                "expires_at": record["expires_at"]
            })

        return jsonify(result)

    finally:
        conn.close()





# پروفایل شخصی آزمایشی؛ فقط دسترسی محلی
@app.route("/profiles/<int:profile_id>/private", methods=["GET"])
def private_profile(profile_id):
    current_user = get_current_user()

    if not current_user:
        return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

    if current_user["id"] != profile_id:
        return jsonify({"error": "اجازه مشاهده این پروفایل را ندارید"}), 403

    conn = connect_db()
    try:
        profile = conn.execute("""
            SELECT id, full_name, phone, phone_verified,
                   bio, address, allow_phone, status, created_at, photo_path
            FROM profiles
            WHERE id = ?
        """, (profile_id,)).fetchone()

        if not profile:
            return jsonify({"error": "پروفایل پیدا نشد"}), 404

        businesses = conn.execute("""
            SELECT id, name, owner, phone, category, address,
                   description, allow_phone, status, created_at
            FROM businesses
            WHERE profile_id = ? AND status != 'deleted'
            ORDER BY id DESC
        """, (profile_id,)).fetchall()

        skills = conn.execute("""
            SELECT id, skill_name, description, status, created_at
            FROM profile_skills
            WHERE profile_id = ?
            ORDER BY id DESC
        """, (profile_id,)).fetchall()

        roles = conn.execute("""
            SELECT id, role, created_at
            FROM profile_roles
            WHERE profile_id = ?
            ORDER BY id DESC
        """, (profile_id,)).fetchall()

        records = conn.execute("""
            SELECT r.id, r.module_id, r.data_json,
                   r.status, r.visibility, r.created_at,
                   r.updated_at, r.expires_at, r.deleted_at,
                   m.slug, m.title
            FROM module_records r
            LEFT JOIN modules m ON m.id = r.module_id
            WHERE r.profile_id = ?
            ORDER BY r.id DESC
        """, (profile_id,)).fetchall()

        return jsonify({
            "profile": dict(profile),
            "businesses": [dict(x) for x in businesses],
            "skills": [dict(x) for x in skills],
            "roles": [dict(x) for x in roles],
            "activities": [dict(x) for x in records]
        })

    finally:
        conn.close()



# ثبت درخواست ویرایش پروفایل؛ فقط برای نمونه محلی
@app.route("/profiles/<int:profile_id>/edit-request", methods=["POST"])
def create_profile_edit_request(profile_id):
    current_user = get_current_user()

    if not current_user:
        return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

    if current_user["id"] != profile_id:
        return jsonify({"error": "اجازه ویرایش این پروفایل را ندارید"}), 403

    data = request.get_json(silent=True) or {}

    allowed_fields = {"full_name", "bio", "address", "allow_phone"}
    if not data or not set(data.keys()).issubset(allowed_fields):
        return jsonify({"error": "اطلاعات ارسالی نامعتبر است"}), 400

    if "full_name" in data:
        new_name = " ".join(str(data["full_name"]).strip().split())
        if not re.fullmatch(r'^[اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی]+(?: [اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی]+)*$', new_name):
            return jsonify({"error": "نام و نام خانوادگی را فقط با حروف فارسی وارد کنید"}), 400
        data["full_name"] = new_name

    now = datetime.now().isoformat()
    conn = connect_db()

    try:
        profile = conn.execute(
            "SELECT id FROM profiles WHERE id = ?",
            (profile_id,)
        ).fetchone()

        if not profile:
            return jsonify({"error": "پروفایل پیدا نشد"}), 404

        cursor = conn.execute("""
            INSERT INTO profile_edit_requests
            (profile_id, new_full_name, new_bio, new_address,
             new_allow_phone, status, created_at)
            VALUES (?, ?, ?, ?, ?, 'pending', ?)
        """, (
            profile_id,
            data.get("full_name"),
            data.get("bio"),
            data.get("address"),
            (1 if data["allow_phone"] else 0)
                if "allow_phone" in data else None,
            now
        ))

        conn.commit()

        return jsonify({
            "message": "درخواست ویرایش برای بررسی مدیر ثبت شد",
            "request_id": cursor.lastrowid,
            "status": "pending"
        }), 201

    except Exception:
        conn.rollback()
        return jsonify({"error": "ثبت درخواست ناموفق بود"}), 500

    finally:
        conn.close()



# مشاهده درخواست‌های ویرایش پروفایل
@app.route("/admin/profile-edit-requests", methods=["GET"])
@admin_required
def admin_profile_edit_requests():
    conn = connect_db()
    try:
        rows = conn.execute("""
            SELECT r.*, p.full_name AS current_name, p.phone
            FROM profile_edit_requests r
            JOIN profiles p ON p.id = r.profile_id
            WHERE r.status = 'pending'
            ORDER BY r.id DESC
        """).fetchall()

        return jsonify([dict(row) for row in rows])
    finally:
        conn.close()


# تأیید درخواست ویرایش پروفایل
@app.route("/admin/profile-edit-requests/<int:request_id>/approve",
           methods=["POST"])
@admin_required
def approve_profile_edit_request(request_id):
    conn = connect_db()
    try:
        row = conn.execute("""
            SELECT * FROM profile_edit_requests
            WHERE id = ? AND status = 'pending'
        """, (request_id,)).fetchone()

        if not row:
            return jsonify({"error": "درخواست در انتظار تأیید پیدا نشد"}), 404

        fields = {
            "full_name": row["new_full_name"],
            "bio": row["new_bio"],
            "address": row["new_address"],
            "allow_phone": row["new_allow_phone"]
        }

        updates = {key: value for key, value in fields.items()
                   if value is not None}

        if updates:
            sql = ", ".join(f"{key} = ?" for key in updates)
            conn.execute(
                f"UPDATE profiles SET {sql} WHERE id = ?",
                (*updates.values(), row["profile_id"])
            )

        now = datetime.now().isoformat()
        conn.execute("""
            UPDATE profile_edit_requests
            SET status = 'approved', reviewed_at = ?
            WHERE id = ?
        """, (now, request_id))

        log_action(conn, "approve_profile_edit", request_id,
                   f"profile_id={row['profile_id']}")

        conn.commit()
        return jsonify({"message": "درخواست تأیید و اطلاعات اعمال شد"})

    except Exception:
        conn.rollback()
        return jsonify({"error": "تأیید درخواست ناموفق بود"}), 500
    finally:
        conn.close()


# رد درخواست ویرایش پروفایل
@app.route("/admin/profile-edit-requests/<int:request_id>/reject",
           methods=["POST"])
@admin_required
def reject_profile_edit_request(request_id):
    conn = connect_db()
    try:
        row = conn.execute("""
            SELECT id, profile_id FROM profile_edit_requests
            WHERE id = ? AND status = 'pending'
        """, (request_id,)).fetchone()

        if not row:
            return jsonify({"error": "درخواست در انتظار بررسی پیدا نشد"}), 404

        now = datetime.now().isoformat()
        conn.execute("""
            UPDATE profile_edit_requests
            SET status = 'rejected', reviewed_at = ?
            WHERE id = ?
        """, (now, request_id))

        log_action(conn, "reject_profile_edit", request_id,
                   f"profile_id={row['profile_id']}")

        conn.commit()
        return jsonify({"message": "درخواست رد شد"})

    except Exception:
        conn.rollback()
        return jsonify({"error": "رد درخواست ناموفق بود"}), 500
    finally:
        conn.close()


# ---------------- مدیریت نقش‌های پروفایل ----------------

ALLOWED_PROFILE_ROLES = {
    "business_owner": "صاحب کسب‌وکار",
    "job_seeker": "جویای کار",
    "employer": "کارفرما",
    "seller": "فروشنده",
    "buyer": "خریدار",
    "service_provider": "ارائه‌دهنده خدمات",
    "skilled_worker": "متخصص و نیروی ماهر"
}


@app.route("/admin/profiles/<int:profile_id>/roles", methods=["GET"])
@admin_required
def admin_get_profile_roles(profile_id):
    conn = connect_db()
    try:
        profile = conn.execute(
            "SELECT id, full_name FROM profiles WHERE id = ?",
            (profile_id,)
        ).fetchone()

        if not profile:
            return jsonify({"error": "پروفایل پیدا نشد"}), 404

        rows = conn.execute("""
            SELECT id, profile_id, role, created_at
            FROM profile_roles
            WHERE profile_id = ?
            ORDER BY id
        """, (profile_id,)).fetchall()

        roles = []
        for row in rows:
            item = dict(row)
            item["title"] = ALLOWED_PROFILE_ROLES.get(
                item["role"], item["role"]
            )
            roles.append(item)

        return jsonify({
            "profile_id": profile_id,
            "full_name": profile["full_name"],
            "roles": roles
        })

    finally:
        conn.close()


@app.route("/admin/profiles/<int:profile_id>/roles", methods=["POST"])
@admin_required
def admin_add_profile_role(profile_id):
    data = request.get_json(silent=True) or {}
    role = data.get("role")

    if role not in ALLOWED_PROFILE_ROLES:
        return jsonify({"error": "نقش انتخاب‌شده معتبر نیست"}), 400

    conn = connect_db()
    try:
        profile = conn.execute(
            "SELECT id FROM profiles WHERE id = ?",
            (profile_id,)
        ).fetchone()

        if not profile:
            return jsonify({"error": "پروفایل پیدا نشد"}), 404

        existing = conn.execute("""
            SELECT id FROM profile_roles
            WHERE profile_id = ? AND role = ?
        """, (profile_id, role)).fetchone()

        if existing:
            return jsonify({"error": "این نقش قبلاً ثبت شده است"}), 409

        now = datetime.now().isoformat()

        cursor = conn.execute("""
            INSERT INTO profile_roles (profile_id, role, created_at)
            VALUES (?, ?, ?)
        """, (profile_id, role, now))

        log_action(
            conn,
            "add_profile_role",
            None,
            f"profile_id={profile_id}, role={role}"
        )

        conn.commit()

        return jsonify({
            "message": "نقش با موفقیت ثبت شد",
            "id": cursor.lastrowid,
            "profile_id": profile_id,
            "role": role,
            "title": ALLOWED_PROFILE_ROLES[role]
        }), 201

    except Exception:
        conn.rollback()
        app.logger.exception("خطا در ثبت نقش پروفایل")
        return jsonify({"error": "ثبت نقش انجام نشد"}), 500

    finally:
        conn.close()


@app.route("/admin/profile-roles/<int:role_id>", methods=["DELETE"])
@admin_required
def admin_delete_profile_role(role_id):
    conn = connect_db()
    try:
        role_row = conn.execute("""
            SELECT id, profile_id, role
            FROM profile_roles
            WHERE id = ?
        """, (role_id,)).fetchone()

        if not role_row:
            return jsonify({"error": "نقش پیدا نشد"}), 404

        conn.execute(
            "DELETE FROM profile_roles WHERE id = ?",
            (role_id,)
        )

        log_action(
            conn,
            "delete_profile_role",
            None,
            f"profile_id={role_row['profile_id']}, role={role_row['role']}"
        )

        conn.commit()

        return jsonify({"message": "نقش حذف شد"})

    except Exception:
        conn.rollback()
        app.logger.exception("خطا در حذف نقش پروفایل")
        return jsonify({"error": "حذف نقش انجام نشد"}), 500

    finally:
        conn.close()


# ثبت درخواست ویرایش یا حذف کسب‌وکار توسط مالک
@app.route("/businesses/<int:business_id>/edit-request", methods=["POST"])
def business_edit_request(business_id):
    current_user = get_current_user()
    if not current_user:
        return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

    data = request.get_json(silent=True) or {}
    profile_id = current_user["id"]

    allowed = [
        "name", "owner", "phone", "category",
        "address", "description", "allow_phone"
    ]
    new_data = {
        key: data[key] for key in allowed if key in data
    }

    if not new_data:
        return jsonify({"error": "اطلاعات جدیدی ارسال نشده است"}), 400

    conn = connect_db()
    try:
        business = conn.execute("""
            SELECT id FROM businesses
            WHERE id = ? AND profile_id = ? AND status != 'deleted'
        """, (business_id, profile_id)).fetchone()

        if not business:
            return jsonify({"error": "کسب‌وکار متعلق به این پروفایل نیست"}), 404

        pending = conn.execute("""
            SELECT id FROM business_edit_requests
            WHERE business_id = ? AND status = 'pending'
        """, (business_id,)).fetchone()

        if pending:
            return jsonify({"error": "برای این کسب‌وکار درخواست بررسی‌نشده وجود دارد"}), 409

        conn.execute("""
            INSERT INTO business_edit_requests
            (business_id, profile_id, request_type, new_data, created_at)
            VALUES (?, ?, 'edit', ?, ?)
        """, (
            business_id, profile_id,
            json.dumps(new_data, ensure_ascii=False),
            datetime.now().isoformat()
        ))
        conn.commit()
        return jsonify({"message": "درخواست ویرایش برای بررسی مدیر ارسال شد"}), 201

    except Exception:
        conn.rollback()
        app.logger.exception("خطا در ثبت درخواست ویرایش کسب‌وکار")
        return jsonify({"error": "ثبت درخواست انجام نشد"}), 500
    finally:
        conn.close()


@app.route("/businesses/<int:business_id>/delete-request", methods=["POST"])
def business_delete_request(business_id):
    current_user = get_current_user()
    if not current_user:
        return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

    profile_id = current_user["id"]

    conn = connect_db()
    try:
        business = conn.execute("""
            SELECT id FROM businesses
            WHERE id = ? AND profile_id = ? AND status != 'deleted'
        """, (business_id, profile_id)).fetchone()

        if not business:
            return jsonify({"error": "کسب‌وکار متعلق به این پروفایل نیست یا قبلاً حذف شده"}), 404

        conn.execute("""
            UPDATE businesses
            SET status = 'deleted'
            WHERE id = ?
        """, (business_id,))

        conn.execute("""
            UPDATE business_edit_requests
            SET status = 'cancelled', reviewed_at = ?
            WHERE business_id = ? AND status = 'pending'
        """, (datetime.now().isoformat(), business_id))

        conn.commit()
        return jsonify({"message": "کسب‌وکار حذف شد و سابقه آن حفظ گردید"})

    except Exception:
        conn.rollback()
        app.logger.exception("خطا در حذف کسب‌وکار")
        return jsonify({"error": "حذف کسب‌وکار انجام نشد"}), 500
    finally:
        conn.close()


# مشاهده درخواست‌های ویرایش و حذف کسب‌وکار
@app.route("/admin/business-edit-requests", methods=["GET"])
@admin_required
def admin_business_edit_requests():
    conn = connect_db()
    try:
        rows = conn.execute("""
            SELECT r.*, b.name AS business_name,
                   p.full_name AS owner_name
            FROM business_edit_requests r
            JOIN businesses b ON b.id = r.business_id
            JOIN profiles p ON p.id = r.profile_id
            WHERE r.status = 'pending'
            ORDER BY r.id DESC
        """).fetchall()

        result = []
        for row in rows:
            item = dict(row)
            if item.get("new_data"):
                item["new_data"] = json.loads(item["new_data"])
            result.append(item)

        return jsonify(result)
    finally:
        conn.close()


# تأیید درخواست ویرایش یا حذف کسب‌وکار
@app.route("/admin/business-edit-requests/<int:request_id>/approve",
           methods=["POST"])
@admin_required
def approve_business_edit_request(request_id):
    conn = connect_db()
    try:
        row = conn.execute("""
            SELECT * FROM business_edit_requests
            WHERE id = ? AND status = 'pending'
        """, (request_id,)).fetchone()

        if not row:
            return jsonify({"error": "درخواست در انتظار بررسی پیدا نشد"}), 404

        now = datetime.now().isoformat()

        if row["request_type"] == "edit":
            new_data = json.loads(row["new_data"] or "{}")
            allowed = [
                "name", "owner", "phone", "category",
                "address", "description", "allow_phone"
            ]
            updates = {
                key: value for key, value in new_data.items()
                if key in allowed
            }

            for key in ["name", "owner", "phone", "category"]:
                if key in updates and not str(updates[key]).strip():
                    return jsonify({"error": "فیلد ضروری نمی‌تواند خالی باشد"}), 400

            if "allow_phone" in updates:
                updates["allow_phone"] = 1 if updates["allow_phone"] else 0

            if updates:
                fields = ", ".join(f"{key} = ?" for key in updates)
                conn.execute(
                    f"UPDATE businesses SET {fields} WHERE id = ?",
                    (*updates.values(), row["business_id"])
                )

            action = "approve_business_edit"

        elif row["request_type"] == "delete":
            conn.execute("""
                UPDATE businesses SET status = 'deleted'
                WHERE id = ?
            """, (row["business_id"],))
            action = "approve_business_delete"

        else:
            return jsonify({"error": "نوع درخواست نامعتبر است"}), 400

        conn.execute("""
            UPDATE business_edit_requests
            SET status = 'approved', reviewed_at = ?
            WHERE id = ?
        """, (now, request_id))

        log_action(conn, action, row["business_id"],
                   f"request_id={request_id}")

        conn.commit()
        return jsonify({"message": "درخواست تأیید شد و تغییرات اعمال شدند"})

    except Exception:
        conn.rollback()
        app.logger.exception("خطا در تأیید درخواست کسب‌وکار")
        return jsonify({"error": "تأیید درخواست ناموفق بود"}), 500
    finally:
        conn.close()


# رد درخواست ویرایش یا حذف کسب‌وکار
@app.route("/admin/business-edit-requests/<int:request_id>/reject",
           methods=["POST"])
@admin_required
def reject_business_edit_request(request_id):
    conn = connect_db()
    try:
        row = conn.execute("""
            SELECT business_id FROM business_edit_requests
            WHERE id = ? AND status = 'pending'
        """, (request_id,)).fetchone()

        if not row:
            return jsonify({"error": "درخواست در انتظار بررسی پیدا نشد"}), 404

        now = datetime.now().isoformat()
        conn.execute("""
            UPDATE business_edit_requests
            SET status = 'rejected', reviewed_at = ?
            WHERE id = ?
        """, (now, request_id))

        log_action(conn, "reject_business_request",
                   row["business_id"], f"request_id={request_id}")

        conn.commit()
        return jsonify({"message": "درخواست رد شد"})
    except Exception:
        conn.rollback()
        app.logger.exception("خطا در رد درخواست کسب‌وکار")
        return jsonify({"error": "رد درخواست ناموفق بود"}), 500
    finally:
        conn.close()


create_table()


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000, debug=False)
