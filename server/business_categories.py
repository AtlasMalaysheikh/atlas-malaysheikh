from datetime import datetime
from flask import request, jsonify

TAXONOMY = [
    ("technical_building", "خدمات فنی و ساختمانی", [
        ("builder", "بنا", 0),
        ("plasterer", "گچ‌کار", 0),
        ("tile_worker", "کاشی‌کار و سرامیک‌کار", 0),
        ("electrician", "برق‌کار ساختمان و صنعتی", 0),
        ("plumber", "لوله‌کش و تأسیسات‌کار", 0),
        ("welder", "جوشکار و آهنگر", 0),
        ("door_window", "درب و پنجره‌ساز", 0),
        ("carpenter", "کابینت‌ساز و نجار", 0),
        ("painter", "نقاش ساختمان", 0),
        ("appliance_repair", "تعمیرکار پکیج، کولر و لوازم خانگی", 0),
        ("security_installer", "نصاب دوربین و دزدگیر", 0),
    ]),
    ("transport_machinery", "حمل‌ونقل و ماشین‌آلات", [
        ("taxi", "رانندگان سواری و تاکسی", 0),
        ("pickup", "وانت و نیسان", 0),
        ("truck", "کامیون و تریلی", 0),
        ("bus", "مینی‌بوس و اتوبوس", 0),
        ("tractor", "تراکتور و کمباین", 0),
        ("cargo", "حمل بار و اثاثیه", 0),
        ("school_transport", "سرویس مدارس و رفت‌وآمد", 0),
        ("loading", "بارگیری و تخلیه", 0),
    ]),
    ("agriculture_livestock", "کشاورزی و دامداری", [
        ("farm_inputs", "فروش بذر، کود و سم", 0),
        ("farm_operations", "کاشت، داشت و برداشت", 0),
        ("farm_rental", "اجاره تراکتور و ادوات کشاورزی", 0),
        ("farm_repair", "تعمیر ماشین‌آلات کشاورزی", 0),
        ("veterinary", "دامپزشکی و تلقیح دام", 1),
        ("livestock_trade", "خریدوفروش دام و طیور", 0),
        ("animal_feed", "تأمین خوراک دام", 0),
        ("greenhouse", "باغبانی و گلخانه", 0),
    ]),
    ("health_hygiene", "سلامت و بهداشت", [
        ("doctor", "پزشک و خدمات درمانی", 1),
        ("nursing", "پرستار و مراقب بیمار", 1),
        ("injection", "تزریقات و پانسمان با ارائه‌دهنده مجاز", 1),
        ("physiotherapy", "فیزیوتراپی", 1),
        ("dentistry", "دندان‌پزشکی", 1),
        ("pharmacy", "داروخانه و تجهیزات پزشکی", 1),
        ("elderly_care", "مراقبت از سالمندان", 0),
        ("health_consulting", "مشاوره سلامت", 1),
    ]),
    ("education_skills", "آموزش و مهارت‌آموزی", [
        ("private_tutor", "معلم خصوصی", 0),
        ("school_education", "آموزش ابتدایی و متوسطه", 0),
        ("language", "آموزش زبان", 0),
        ("computer_training", "آموزش کامپیوتر", 0),
        ("art_training", "آموزش قرآن و هنر", 0),
        ("technical_training", "آموزش فنی و حرفه‌ای", 0),
        ("sports_training", "کلاس‌های ورزشی", 0),
        ("business_training", "آموزش مهارت‌های کسب‌وکار", 0),
    ]),
    ("home_daily", "خدمات منزل و زندگی روزمره", [
        ("cleaning", "نظافت منزل", 0),
        ("carpet_washing", "قالی‌شویی و مبل‌شویی", 0),
        ("tailoring", "خیاطی و تعمیر لباس", 0),
        ("hairdressing", "آرایشگری زنانه و مردانه", 0),
        ("gardening", "خدمات باغبانی", 0),
        ("childcare", "نگهداری کودک", 0),
        ("home_repair", "تعمیر لوازم خانگی", 0),
        ("event_services", "خدمات مجالس و پذیرایی", 0),
    ]),
    ("legal_admin_finance", "خدمات حقوقی، اداری و مالی", [
        ("lawyer", "وکیل و مشاور حقوقی", 1),
        ("property", "مشاور امور ثبتی و ملکی", 0),
        ("accounting", "حسابدار و مشاور مالیاتی", 0),
        ("computer_services", "خدمات اینترنتی و کامپیوتری", 0),
        ("printing", "تایپ، چاپ و تکثیر", 0),
        ("insurance", "خدمات بیمه", 0),
        ("bank_admin", "مشاوره امور بانکی و اداری", 0),
    ]),
    ("shops_goods", "فروشگاه‌ها و تأمین کالا", [
        ("grocery", "سوپرمارکت و خواربار", 0),
        ("bakery", "نانوایی", 0),
        ("meat_shop", "قصابی و مرغ‌فروشی", 0),
        ("farm_shop", "فروشگاه لوازم کشاورزی", 0),
        ("building_materials", "مصالح ساختمانی", 0),
        ("auto_parts", "لوازم یدکی خودرو", 0),
        ("clothing", "پوشاک و کفش", 0),
        ("home_appliances", "لوازم خانگی", 0),
        ("tools", "ابزار و تجهیزات فنی", 0),
    ]),
    ("vehicle_equipment", "خدمات خودرو و تجهیزات", [
        ("mechanic", "مکانیکی", 0),
        ("auto_electrician", "برق خودرو", 0),
        ("battery", "باتری‌سازی", 0),
        ("tire", "پنچرگیری و لاستیک‌فروشی", 0),
        ("body_repair", "صافکاری و نقاشی", 0),
        ("motorcycle", "تعمیر موتورسیکلت", 0),
        ("pump_repair", "تعمیر پمپ آب و موتورهای کشاورزی", 0),
        ("tool_repair", "تعمیر ابزارآلات", 0),
    ]),
]


def init_business_categories(conn):
    conn.execute("""
        CREATE TABLE IF NOT EXISTS business_categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            parent_id INTEGER,
            code TEXT NOT NULL,
            name TEXT NOT NULL,
            requires_license INTEGER NOT NULL DEFAULT 0,
            active INTEGER NOT NULL DEFAULT 1,
            sort_order INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            FOREIGN KEY(parent_id) REFERENCES business_categories(id),
            UNIQUE(parent_id, code)
        )
    """)

    columns = {
        row["name"] for row in conn.execute("PRAGMA table_info(businesses)")
    }

    if "category_id" not in columns:
        conn.execute("ALTER TABLE businesses ADD COLUMN category_id INTEGER")

    if "subcategory_id" not in columns:
        conn.execute("ALTER TABLE businesses ADD COLUMN subcategory_id INTEGER")

    if "custom_subcategory_name" not in columns:
        conn.execute(
            "ALTER TABLE businesses ADD COLUMN custom_subcategory_name TEXT"
        )

    for category_order, (code, name, children) in enumerate(TAXONOMY, 1):
        conn.execute("""
            INSERT OR IGNORE INTO business_categories
            (parent_id, code, name, sort_order, created_at)
            VALUES (NULL, ?, ?, ?, ?)
        """, (code, name, category_order, datetime.now().isoformat()))

        parent = conn.execute("""
            SELECT id FROM business_categories
            WHERE parent_id IS NULL AND code = ?
        """, (code,)).fetchone()

        parent_id = parent["id"]

        for child_order, (child_code, child_name, license_required) in enumerate(
            children, 1
        ):
            conn.execute("""
                INSERT OR IGNORE INTO business_categories
                (parent_id, code, name, requires_license,
                 sort_order, created_at)
                VALUES (?, ?, ?, ?, ?, ?)
            """, (
                parent_id, child_code, child_name,
                license_required, child_order,
                datetime.now().isoformat()
            ))

        conn.execute("""
            INSERT OR IGNORE INTO business_categories
            (parent_id, code, name, sort_order, created_at)
            VALUES (?, 'other', 'سایر موارد', 999, ?)
        """, (parent_id, datetime.now().isoformat()))


def register_business_category_routes(app, connect_db, admin_required):

    @app.route("/business-categories", methods=["GET"])
    def get_business_categories():
        conn = connect_db()
        try:
            parents = conn.execute("""
                SELECT id, code, name, sort_order
                FROM business_categories
                WHERE parent_id IS NULL AND active = 1
                ORDER BY sort_order, id
            """).fetchall()

            result = []
            for parent in parents:
                children = conn.execute("""
                    SELECT id, code, name, requires_license, sort_order
                    FROM business_categories
                    WHERE parent_id = ? AND active = 1
                    ORDER BY sort_order, id
                """, (parent["id"],)).fetchall()

                item = dict(parent)
                item["subcategories"] = [dict(row) for row in children]
                result.append(item)

            return jsonify(result)
        finally:
            conn.close()

    @app.route("/admin/business-categories", methods=["POST"])
    @admin_required
    def add_business_category():
        data = request.get_json(silent=True) or {}
        name = str(data.get("name", "")).strip()
        code = str(data.get("code", "")).strip()
        parent_id = data.get("parent_id")

        if not name or not code:
            return jsonify({"error": "نام و کد الزامی است"}), 400

        conn = connect_db()
        try:
            if parent_id is not None:
                parent = conn.execute("""
                    SELECT id FROM business_categories
                    WHERE id = ? AND parent_id IS NULL
                """, (parent_id,)).fetchone()
                if not parent:
                    return jsonify({"error": "رسته اصلی معتبر نیست"}), 400

            cursor = conn.execute("""
                INSERT INTO business_categories
                (parent_id, code, name, requires_license,
                 sort_order, created_at)
                VALUES (?, ?, ?, ?, ?, ?)
            """, (
                parent_id, code, name,
                1 if data.get("requires_license") else 0,
                int(data.get("sort_order", 0)),
                datetime.now().isoformat()
            ))
            conn.commit()
            return jsonify({"id": cursor.lastrowid, "message": "ثبت شد"}), 201
        except Exception:
            conn.rollback()
            return jsonify({"error": "ثبت ناموفق؛ کد ممکن است تکراری باشد"}), 400
        finally:
            conn.close()

    @app.route("/admin/business-categories/<int:category_id>", methods=["PUT"])
    @admin_required
    def update_business_category(category_id):
        data = request.get_json(silent=True) or {}
        allowed = {"name", "active", "sort_order", "requires_license"}
        updates = {key: data[key] for key in allowed if key in data}

        if not updates:
            return jsonify({"error": "موردی برای تغییر ارسال نشده است"}), 400

        if "name" in updates:
            updates["name"] = str(updates["name"]).strip()
            if not updates["name"]:
                return jsonify({"error": "نام نمی‌تواند خالی باشد"}), 400

        if "active" in updates:
            updates["active"] = int(bool(updates["active"]))

        if "requires_license" in updates:
            updates["requires_license"] = int(bool(updates["requires_license"]))

        sql = ", ".join(f"{key} = ?" for key in updates)
        conn = connect_db()
        try:
            cursor = conn.execute(
                f"UPDATE business_categories SET {sql} WHERE id = ?",
                list(updates.values()) + [category_id]
            )
            if cursor.rowcount == 0:
                return jsonify({"error": "دسته‌بندی پیدا نشد"}), 404
            conn.commit()
            return jsonify({"message": "ویرایش انجام شد"})
        finally:
            conn.close()
