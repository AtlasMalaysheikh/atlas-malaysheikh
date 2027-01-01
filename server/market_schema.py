from datetime import datetime


MARKET_CATEGORIES = [
    {
        "code": "dairy",
        "name": "لبنیات و فرآورده‌های شیری",
        "children": [
            ("milk", "شیر محلی"),
            ("yogurt", "ماست"),
            ("doogh", "دوغ"),
            ("butter", "کره"),
            ("cheese", "پنیر"),
            ("other", "سایر موارد"),
        ],
    },
    {
        "code": "agriculture",
        "name": "محصولات کشاورزی و باغی",
        "children": [
            ("vegetables", "سبزیجات"),
            ("fruits", "میوه"),
            ("crops", "غلات و محصولات زراعی"),
            ("garden", "محصولات باغی"),
            ("other", "سایر موارد"),
        ],
    },
    {
        "code": "livestock",
        "name": "محصولات دامی، طیور و پروتئینی",
        "children": [
            ("eggs", "تخم‌مرغ محلی و صنعتی"),
            ("poultry", "مرغ و طیور"),
            ("livestock", "دام"),
            ("meat", "گوشت و فرآورده‌های پروتئینی"),
            ("other", "سایر موارد"),
        ],
    },
    {
        "code": "natural",
        "name": "عسل، گیاهان طبیعی و فرآورده‌های بومی",
        "children": [
            ("honey", "عسل"),
            ("medicinal_plants", "گیاهان دارویی"),
            ("natural_products", "فرآورده‌های طبیعی"),
            ("other", "سایر موارد"),
        ],
    },
    {
        "code": "homemade_food",
        "name": "نان، شیرینی و غذاهای خانگی",
        "children": [
            ("bread", "نان محلی"),
            ("sweets", "شیرینی خانگی"),
            ("homemade_food", "غذاهای خانگی"),
            ("other", "سایر موارد"),
        ],
    },
    {
        "code": "processed_food",
        "name": "محصولات غذایی فرآوری‌شده",
        "children": [
            ("pickles", "ترشی"),
            ("jam", "مربا"),
            ("tomato_products", "رب و فرآورده‌های گوجه"),
            ("other", "سایر موارد"),
        ],
    },
    {
        "code": "handicrafts",
        "name": "صنایع دستی و هنرهای بومی",
        "children": [
            ("turkmen_handicrafts", "صنایع دستی ترکمنی"),
            ("carpet", "فرش و قالی"),
            ("handmade_art", "هنرهای دست‌ساز"),
            ("other", "سایر موارد"),
        ],
    },
    {
        "code": "textiles",
        "name": "پوشاک، منسوجات و محصولات دست‌دوز",
        "children": [
            ("clothing", "پوشاک"),
            ("textiles", "منسوجات"),
            ("sewing", "محصولات دست‌دوز"),
            ("other", "سایر موارد"),
        ],
    },
    {
        "code": "home_workshop",
        "name": "تولیدات خانگی، کارگاهی و محصولات متفرقه",
        "children": [
            ("home_production", "تولیدات خانگی"),
            ("workshop", "تولیدات کارگاهی"),
            ("other", "سایر موارد"),
        ],
    },
    {
        "code": "personal_goods",
        "name": "کالاهای شخصی نو و دست‌دوم",
        "children": [
            ("home_appliances", "لوازم منزل و آشپزخانه"),
            ("furniture", "مبلمان و دکوراسیون"),
            ("electronics", "لوازم برقی و الکترونیکی"),
            ("tools", "ابزار و تجهیزات فنی"),
            ("farm_machinery", "ماشین‌آلات و ادوات کشاورزی"),
            ("vehicles", "خودرو و موتورسیکلت"),
            ("spare_parts", "قطعات و لوازم یدکی"),
            ("building_materials", "مصالح و تجهیزات ساختمانی"),
            ("personal_items", "پوشاک و وسایل شخصی"),
            ("animals", "دام و طیور"),
            ("other", "سایر کالاها"),
        ],
    },
]


def init_market_schema(conn, village_id=1):
    now = datetime.now().isoformat()

    conn.execute("""
        CREATE TABLE IF NOT EXISTS market_ads (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            profile_id INTEGER NOT NULL,
            ad_type TEXT NOT NULL,
            title TEXT NOT NULL,
            category TEXT,
            description TEXT,
            price TEXT,
            quantity TEXT,
            condition TEXT,
            address TEXT,
            contact_phone TEXT,
            allow_phone INTEGER DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'pending',
            created_at TEXT NOT NULL,
            expires_at TEXT,
            FOREIGN KEY(profile_id) REFERENCES profiles(id)
                ON DELETE CASCADE
        )
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS market_categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            village_id INTEGER NOT NULL,
            parent_id INTEGER,
            code TEXT NOT NULL,
            name TEXT NOT NULL,
            active INTEGER NOT NULL DEFAULT 1,
            sort_order INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            FOREIGN KEY(parent_id) REFERENCES market_categories(id),
            FOREIGN KEY(village_id) REFERENCES villages(id)
        )
    """)

    conn.execute("""
        CREATE UNIQUE INDEX IF NOT EXISTS
        idx_market_categories_village_parent_code
        ON market_categories(village_id, parent_id, code)
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS market_ad_images (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ad_id INTEGER NOT NULL,
            image_path TEXT NOT NULL,
            sort_order INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            FOREIGN KEY(ad_id) REFERENCES market_ads(id)
                ON DELETE CASCADE
        )
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS market_favorites (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            profile_id INTEGER NOT NULL,
            ad_id INTEGER NOT NULL,
            created_at TEXT NOT NULL,
            UNIQUE(profile_id, ad_id),
            FOREIGN KEY(profile_id) REFERENCES profiles(id)
                ON DELETE CASCADE,
            FOREIGN KEY(ad_id) REFERENCES market_ads(id)
                ON DELETE CASCADE
        )
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS market_reports (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ad_id INTEGER NOT NULL,
            reporter_profile_id INTEGER NOT NULL,
            reason TEXT NOT NULL,
            description TEXT,
            status TEXT NOT NULL DEFAULT 'pending',
            created_at TEXT NOT NULL,
            reviewed_at TEXT,
            FOREIGN KEY(ad_id) REFERENCES market_ads(id),
            FOREIGN KEY(reporter_profile_id) REFERENCES profiles(id)
        )
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS market_conversations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ad_id INTEGER,
            buyer_profile_id INTEGER NOT NULL,
            seller_profile_id INTEGER NOT NULL,
            status TEXT NOT NULL DEFAULT 'open',
            created_at TEXT NOT NULL,
            updated_at TEXT,
            FOREIGN KEY(ad_id) REFERENCES market_ads(id),
            FOREIGN KEY(buyer_profile_id) REFERENCES profiles(id),
            FOREIGN KEY(seller_profile_id) REFERENCES profiles(id)
        )
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS market_messages (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            conversation_id INTEGER NOT NULL,
            sender_profile_id INTEGER NOT NULL,
            message TEXT NOT NULL,
            created_at TEXT NOT NULL,
            read_at TEXT,
            FOREIGN KEY(conversation_id) REFERENCES market_conversations(id)
                ON DELETE CASCADE,
            FOREIGN KEY(sender_profile_id) REFERENCES profiles(id)
        )
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS market_transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ad_id INTEGER,
            buyer_profile_id INTEGER NOT NULL,
            seller_profile_id INTEGER NOT NULL,
            status TEXT NOT NULL DEFAULT 'requested',
            created_at TEXT NOT NULL,
            updated_at TEXT,
            FOREIGN KEY(ad_id) REFERENCES market_ads(id),
            FOREIGN KEY(buyer_profile_id) REFERENCES profiles(id),
            FOREIGN KEY(seller_profile_id) REFERENCES profiles(id)
        )
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS market_reviews (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            transaction_id INTEGER NOT NULL,
            reviewer_profile_id INTEGER NOT NULL,
            reviewed_profile_id INTEGER NOT NULL,
            rating INTEGER NOT NULL CHECK(rating BETWEEN 1 AND 5),
            comment TEXT,
            status TEXT NOT NULL DEFAULT 'pending',
            created_at TEXT NOT NULL,
            UNIQUE(transaction_id, reviewer_profile_id),
            FOREIGN KEY(transaction_id) REFERENCES market_transactions(id),
            FOREIGN KEY(reviewer_profile_id) REFERENCES profiles(id),
            FOREIGN KEY(reviewed_profile_id) REFERENCES profiles(id)
        )
    """)

    conn.execute("""
        CREATE TABLE IF NOT EXISTS market_saved_searches (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            profile_id INTEGER NOT NULL,
            search_text TEXT,
            category_id INTEGER,
            filters_json TEXT,
            active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL,
            FOREIGN KEY(profile_id) REFERENCES profiles(id)
                ON DELETE CASCADE,
            FOREIGN KEY(category_id) REFERENCES market_categories(id)
        )
    """)

    ad_columns = {
        row["name"]
        for row in conn.execute("PRAGMA table_info(market_ads)")
    }

    migrations = {
        "village_id": "INTEGER REFERENCES villages(id)",
        "category_id": "INTEGER REFERENCES market_categories(id)",
        "subcategory_id": "INTEGER REFERENCES market_categories(id)",
        "custom_category_name": "TEXT",
        "deleted_at": "TEXT",
        "updated_at": "TEXT",
    }

    for column, definition in migrations.items():
        if column not in ad_columns:
            conn.execute(
                f"ALTER TABLE market_ads ADD COLUMN {column} {definition}"
            )

    conn.execute("""
        UPDATE market_ads
        SET village_id = ?
        WHERE village_id IS NULL
    """, (village_id,))

    conn.execute("""
        CREATE INDEX IF NOT EXISTS idx_market_ads_village_status
        ON market_ads(village_id, status, created_at)
    """)

    conn.execute("""
        CREATE INDEX IF NOT EXISTS idx_market_ads_category
        ON market_ads(category_id, subcategory_id)
    """)

    conn.execute("""
        CREATE INDEX IF NOT EXISTS idx_market_messages_conversation
        ON market_messages(conversation_id, created_at)
    """)

    for root_order, category in enumerate(MARKET_CATEGORIES, start=1):
        parent = conn.execute("""
            SELECT id FROM market_categories
            WHERE village_id = ? AND parent_id IS NULL AND code = ?
        """, (village_id, category["code"])).fetchone()

        if parent is None:
            conn.execute("""
                INSERT INTO market_categories
                (village_id, parent_id, code, name, sort_order, created_at)
                VALUES (?, NULL, ?, ?, ?, ?)
            """, (
                village_id, category["code"], category["name"],
                root_order, now,
            ))

            parent = conn.execute("""
                SELECT id FROM market_categories
                WHERE village_id = ? AND parent_id IS NULL AND code = ?
            """, (village_id, category["code"])).fetchone()

        for child_order, (code, name) in enumerate(
            category["children"], start=1
        ):
            exists = conn.execute("""
                SELECT id FROM market_categories
                WHERE village_id = ? AND parent_id = ? AND code = ?
            """, (village_id, parent["id"], code)).fetchone()

            if exists is None:
                conn.execute("""
                    INSERT INTO market_categories
                    (village_id, parent_id, code, name, sort_order, created_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                """, (
                    village_id, parent["id"], code, name,
                    child_order, now,
                ))
