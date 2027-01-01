from datetime import datetime
from pathlib import Path
from io import BytesIO
from uuid import uuid4
from flask import request, jsonify, send_from_directory
from PIL import Image, ImageOps


ALLOWED_AD_TYPES = {"sale", "buy_request", "custom_order"}
ALLOWED_CONDITIONS = {"new", "used", "custom", "unknown"}


def register_market_routes(app, connect_db, get_current_user, admin_required):
    MAX_IMAGE_BYTES = 10 * 1024 * 1024
    MAX_AD_IMAGES = 5

    image_root = Path(app.root_path) / "uploads" / "market_ads"
    original_dir = image_root / "originals"
    thumbnail_dir = image_root / "thumbnails"
    original_dir.mkdir(parents=True, exist_ok=True)
    thumbnail_dir.mkdir(parents=True, exist_ok=True)

    def attach_images(conn, item):
        rows = conn.execute(
            "SELECT id, sort_order FROM market_ad_images WHERE ad_id=? ORDER BY sort_order,id",
            (item["id"],)
        ).fetchall()
        item["images"] = [{
            "id": r["id"],
            "sort_order": r["sort_order"],
            "original_url": f"/market/images/{r['id']}/original",
            "thumbnail_url": f"/market/images/{r['id']}/thumbnail"
        } for r in rows]
        return item

    def village_id():
        return app.config.get("VILLAGE_ID", 1)

    def public_ad(row):
        item = dict(row)
        phone_allowed = (
            item.get("ad_allow_phone") == 1
            and item.get("profile_allow_phone") == 1
            and item.get("phone_verified") == 1
        )
        item["contact_phone"] = item.get("profile_phone") if phone_allowed else None
        item.pop("profile_phone", None)
        item.pop("profile_allow_phone", None)
        item.pop("phone_verified", None)
        item.pop("ad_allow_phone", None)
        return item

    SELECT_AD = """
        SELECT a.id, a.profile_id, a.ad_type, a.title, a.category,
               a.description, a.price, a.quantity, a.condition,
               a.address, a.status, a.created_at, a.expires_at,
               a.category_id, a.subcategory_id, a.custom_category_name,
               p.full_name, p.phone AS profile_phone,
               p.allow_phone AS profile_allow_phone,
               p.phone_verified,
               a.allow_phone AS ad_allow_phone
        FROM market_ads a
        JOIN profiles p ON p.id = a.profile_id
    """

    @app.route("/market/categories", methods=["GET"])
    def market_categories():
        conn = connect_db()
        try:
            parents = conn.execute("""
                SELECT id, code, name, sort_order
                FROM market_categories
                WHERE village_id = ? AND parent_id IS NULL AND active = 1
                ORDER BY sort_order, id
            """, (village_id(),)).fetchall()

            result = []
            for parent in parents:
                item = dict(parent)
                children = conn.execute("""
                    SELECT id, code, name, sort_order
                    FROM market_categories
                    WHERE village_id = ? AND parent_id = ? AND active = 1
                    ORDER BY sort_order, id
                """, (village_id(), parent["id"])).fetchall()
                item["subcategories"] = [dict(row) for row in children]
                result.append(item)

            return jsonify(result)
        finally:
            conn.close()

    @app.route("/market/ads", methods=["POST"])
    def create_market_ad():
        user = get_current_user()
        if not user:
            return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

        data = request.get_json(silent=True) or {}
        ad_type = str(data.get("ad_type", "")).strip()
        title = str(data.get("title", "")).strip()

        if ad_type not in ALLOWED_AD_TYPES:
            return jsonify({"error": "نوع آگهی معتبر نیست"}), 400
        if not title:
            return jsonify({"error": "عنوان آگهی الزامی است"}), 400
        if len(title) > 150:
            return jsonify({"error": "عنوان آگهی بیش از حد طولانی است"}), 400

        condition = data.get("condition")
        if condition is not None:
            condition = str(condition).strip()
            if condition not in ALLOWED_CONDITIONS:
                return jsonify({"error": "وضعیت کالا معتبر نیست"}), 400

        category_id = data.get("category_id")
        subcategory_id = data.get("subcategory_id")
        custom_name = str(data.get("custom_category_name", "")).strip()

        try:
            category_id = int(category_id) if category_id not in (None, "") else None
            subcategory_id = int(subcategory_id) if subcategory_id not in (None, "") else None
        except (TypeError, ValueError):
            return jsonify({"error": "دسته‌بندی انتخاب‌شده معتبر نیست"}), 400

        conn = connect_db()
        try:
            profile = conn.execute("""
                SELECT id, phone, allow_phone, phone_verified
                FROM profiles WHERE id = ?
            """, (user["id"],)).fetchone()

            if not profile:
                return jsonify({"error": "پروفایل صاحب حساب پیدا نشد"}), 404

            category_name = str(data.get("category", "")).strip()

            if category_id is not None:
                parent = conn.execute("""
                    SELECT id, name FROM market_categories
                    WHERE id = ? AND village_id = ?
                      AND parent_id IS NULL AND active = 1
                """, (category_id, village_id())).fetchone()

                if not parent:
                    return jsonify({"error": "دسته اصلی معتبر نیست"}), 400

                category_name = parent["name"]

            if subcategory_id is not None:
                if category_id is None:
                    return jsonify({"error": "ابتدا دسته اصلی را انتخاب کنید"}), 400

                child = conn.execute("""
                    SELECT id, code FROM market_categories
                    WHERE id = ? AND parent_id = ?
                      AND village_id = ? AND active = 1
                """, (subcategory_id, category_id, village_id())).fetchone()

                if not child:
                    return jsonify({"error": "زیرشاخه متعلق به این دسته نیست"}), 400

                if child["code"] == "other" and not custom_name:
                    return jsonify({"error": "عنوان دسته دلخواه را وارد کنید"}), 400

            elif custom_name:
                return jsonify({"error": "برای عنوان دلخواه، زیرشاخه سایر موارد را انتخاب کنید"}), 400

            now = datetime.now().isoformat()
            allow_phone = bool(data.get("allow_phone")) and (
                profile["allow_phone"] == 1 and profile["phone_verified"] == 1
            )

            cursor = conn.execute("""
                INSERT INTO market_ads (
                    profile_id, ad_type, title, category, description,
                    price, quantity, condition, address, contact_phone,
                    allow_phone, status, created_at, village_id,
                    category_id, subcategory_id, custom_category_name
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?,
                        ?, ?, ?, ?)
            """, (
                user["id"],
                ad_type,
                title,
                category_name or None,
                str(data.get("description", "")).strip(),
                str(data.get("price", "")).strip() or None,
                str(data.get("quantity", "")).strip() or None,
                condition,
                str(data.get("address", "")).strip(),
                profile["phone"],
                1 if allow_phone else 0,
                now,
                village_id(),
                category_id,
                subcategory_id,
                custom_name or None
            ))

            conn.commit()
            return jsonify({
                "message": "آگهی ثبت شد و در انتظار بررسی مدیر است",
                "id": cursor.lastrowid,
                "status": "pending"
            }), 201

        except Exception:
            conn.rollback()
            app.logger.exception("Create market ad failed")
            return jsonify({"error": "ثبت آگهی انجام نشد"}), 500
        finally:
            conn.close()

    @app.route("/market/ads", methods=["GET"])
    def list_market_ads():
        conn = connect_db()
        try:
            sql = SELECT_AD + """
                WHERE a.village_id = ?
                  AND a.status = 'approved'
                  AND a.deleted_at IS NULL
                  AND (a.expires_at IS NULL OR a.expires_at > ?)
                  AND p.status = 'approved'
            """
            params = [village_id(), datetime.now().isoformat()]

            ad_type = request.args.get("ad_type", "").strip()
            if ad_type:
                if ad_type not in ALLOWED_AD_TYPES:
                    return jsonify({"error": "نوع آگهی معتبر نیست"}), 400
                sql += " AND a.ad_type = ?"
                params.append(ad_type)

            search = request.args.get("q", "").strip()
            if search:
                sql += " AND (a.title LIKE ? OR a.description LIKE ? OR a.category LIKE ?)"
                term = f"%{search}%"
                params.extend([term, term, term])

            category = request.args.get("category_id", "").strip()
            if category:
                try:
                    category = int(category)
                except ValueError:
                    return jsonify({"error": "دسته‌بندی معتبر نیست"}), 400
                sql += " AND (a.category_id = ? OR a.subcategory_id = ?)"
                params.extend([category, category])

            sql += " ORDER BY a.created_at DESC, a.id DESC LIMIT 100"

            rows = conn.execute(sql, params).fetchall()
            return jsonify([attach_images(conn, public_ad(row)) for row in rows])
        finally:
            conn.close()

    @app.route("/market/ads/<int:ad_id>", methods=["GET"])
    def get_market_ad(ad_id):
        conn = connect_db()
        try:
            row = conn.execute(SELECT_AD + """
                WHERE a.id = ? AND a.village_id = ?
                  AND a.status = 'approved'
                  AND a.deleted_at IS NULL
                  AND (a.expires_at IS NULL OR a.expires_at > ?)
                  AND p.status = 'approved'
            """, (ad_id, village_id(), datetime.now().isoformat())).fetchone()

            if not row:
                return jsonify({"error": "آگهی پیدا نشد"}), 404

            return jsonify(attach_images(conn, public_ad(row)))
        finally:
            conn.close()

    @app.route("/market/my-ads", methods=["GET"])
    def my_market_ads():
        user = get_current_user()
        if not user:
            return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

        conn = connect_db()
        try:
            rows = conn.execute(SELECT_AD + """
                WHERE a.profile_id = ? AND a.village_id = ?
                  AND a.deleted_at IS NULL
                ORDER BY a.created_at DESC, a.id DESC
            """, (user["id"], village_id())).fetchall()

            return jsonify([attach_images(conn, public_ad(row)) for row in rows])
        finally:
            conn.close()

    @app.route("/market/ads/<int:ad_id>", methods=["DELETE"])
    def delete_my_market_ad(ad_id):
        user = get_current_user()
        if not user:
            return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

        conn = connect_db()
        try:
            cursor = conn.execute("""
                UPDATE market_ads
                SET deleted_at = ?, updated_at = ?
                WHERE id = ? AND profile_id = ?
                  AND village_id = ? AND deleted_at IS NULL
            """, (
                datetime.now().isoformat(),
                datetime.now().isoformat(),
                ad_id,
                user["id"],
                village_id()
            ))

            if cursor.rowcount == 0:
                return jsonify({"error": "آگهی پیدا نشد"}), 404

            conn.commit()
            return jsonify({"message": "آگهی از نمایش عمومی خارج شد"})
        except Exception:
            conn.rollback()
            app.logger.exception("Delete market ad failed")
            return jsonify({"error": "حذف آگهی انجام نشد"}), 500
        finally:
            conn.close()

    @app.route("/market/ads/<int:ad_id>/images", methods=["POST"])
    def upload_market_ad_images(ad_id):
        user = get_current_user()
        if not user:
            return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

        files = [f for f in request.files.getlist("images") if f and f.filename]
        if not files:
            return jsonify({"error": "تصویری انتخاب نشده است"}), 400
        if len(files) > MAX_AD_IMAGES:
            return jsonify({"error": "حداکثر ۵ تصویر مجاز است"}), 400

        conn = connect_db()
        saved = []
        try:
            ad = conn.execute(
                "SELECT id FROM market_ads WHERE id=? AND profile_id=? AND village_id=? AND deleted_at IS NULL",
                (ad_id, user["id"], village_id())
            ).fetchone()
            if not ad:
                return jsonify({"error": "آگهی پیدا نشد یا متعلق به شما نیست"}), 404

            count = conn.execute(
                "SELECT COUNT(*) FROM market_ad_images WHERE ad_id=?", (ad_id,)
            ).fetchone()[0]
            if count + len(files) > MAX_AD_IMAGES:
                return jsonify({"error": "هر آگهی حداکثر ۵ تصویر می‌تواند داشته باشد"}), 400

            prepared = []
            allowed = {".jpg": "JPEG", ".jpeg": "JPEG", ".png": "PNG", ".webp": "WEBP"}

            for f in files:
                ext = Path(f.filename).suffix.lower()
                if ext not in allowed:
                    return jsonify({"error": "فرمت JPG، PNG یا WEBP مجاز است"}), 400

                data = f.read(MAX_IMAGE_BYTES + 1)
                if not data:
                    return jsonify({"error": "تصویر خالی است"}), 400
                if len(data) > MAX_IMAGE_BYTES:
                    return jsonify({"error": "حجم هر تصویر حداکثر ۱۰ مگابایت است"}), 413

                try:
                    im = Image.open(BytesIO(data))
                    if im.format != allowed[ext]:
                        return jsonify({"error": "پسوند با فرمت واقعی تصویر مطابقت ندارد"}), 400
                    if im.width * im.height > 40000000:
                        return jsonify({"error": "ابعاد تصویر بیش از حد مجاز است"}), 400
                    im.verify()

                    im = ImageOps.exif_transpose(Image.open(BytesIO(data)))
                    im.thumbnail((700, 700), Image.Resampling.LANCZOS)
                    if im.mode not in ("RGB", "RGBA"):
                        im = im.convert("RGB")
                    buf = BytesIO()
                    im.save(buf, format="WEBP", quality=88)
                    prepared.append((uuid4().hex + ext, data, buf.getvalue()))
                except Exception:
                    return jsonify({"error": "فایل تصویر معتبر نیست"}), 400

            now = datetime.now().isoformat()
            for index, (name, original, thumb) in enumerate(prepared):
                op = original_dir / name
                tp = thumbnail_dir / (Path(name).stem + ".webp")
                op.write_bytes(original)
                tp.write_bytes(thumb)
                saved.extend([op, tp])
                conn.execute(
                    "INSERT INTO market_ad_images(ad_id,image_path,sort_order,created_at) VALUES(?,?,?,?)",
                    (ad_id, name, count + index, now)
                )

            conn.commit()
            rows = conn.execute(
                "SELECT id FROM market_ad_images WHERE ad_id=? ORDER BY sort_order,id",
                (ad_id,)
            ).fetchall()
            return jsonify({
                "message": "تصاویر اصلی بدون فشرده‌سازی ذخیره شدند",
                "images": [{
                    "id": r["id"],
                    "original_url": f"/market/images/{r['id']}/original",
                    "thumbnail_url": f"/market/images/{r['id']}/thumbnail"
                } for r in rows]
            }), 201
        except Exception:
            conn.rollback()
            for p in saved:
                p.unlink(missing_ok=True)
            app.logger.exception("Market image upload failed")
            return jsonify({"error": "ذخیره تصاویر انجام نشد"}), 500
        finally:
            conn.close()

    @app.route("/market/images/<int:image_id>/<kind>", methods=["GET"])
    def get_market_image(image_id, kind):
        if kind not in ("original", "thumbnail"):
            return jsonify({"error": "نوع تصویر معتبر نیست"}), 400

        conn = connect_db()
        try:
            row = conn.execute("""
                SELECT i.image_path,a.profile_id,a.status,a.deleted_at,a.expires_at,
                       p.status AS profile_status
                FROM market_ad_images i
                JOIN market_ads a ON a.id=i.ad_id
                JOIN profiles p ON p.id=a.profile_id
                WHERE i.id=? AND a.village_id=?
            """, (image_id, village_id())).fetchone()

            if not row:
                return jsonify({"error": "تصویر پیدا نشد"}), 404

            public = (
                row["status"] == "approved"
                and row["profile_status"] == "approved"
                and row["deleted_at"] is None
                and (row["expires_at"] is None or row["expires_at"] > datetime.now().isoformat())
            )
            user = get_current_user()
            owner = user and user["id"] == row["profile_id"]
            if not public and not owner:
                return jsonify({"error": "تصویر در دسترس نیست"}), 404

            name = Path(row["image_path"]).name
            if kind == "original":
                return send_from_directory(original_dir, name)
            return send_from_directory(thumbnail_dir, Path(name).stem + ".webp")
        finally:
            conn.close()

    @app.route("/market/ads/<int:ad_id>/images/<int:image_id>", methods=["DELETE"])
    def delete_market_ad_image(ad_id, image_id):
        user = get_current_user()
        if not user:
            return jsonify({"error": "ابتدا وارد حساب شوید"}), 401

        conn = connect_db()
        try:
            row = conn.execute("""
                SELECT i.image_path FROM market_ad_images i
                JOIN market_ads a ON a.id=i.ad_id
                WHERE i.id=? AND a.id=? AND a.profile_id=? AND a.village_id=?
            """, (image_id, ad_id, user["id"], village_id())).fetchone()
            if not row:
                return jsonify({"error": "تصویر پیدا نشد"}), 404

            name = Path(row["image_path"]).name
            conn.execute("DELETE FROM market_ad_images WHERE id=?", (image_id,))
            conn.commit()
            (original_dir / name).unlink(missing_ok=True)
            (thumbnail_dir / (Path(name).stem + ".webp")).unlink(missing_ok=True)
            return jsonify({"message": "تصویر حذف شد"})
        except Exception:
            conn.rollback()
            app.logger.exception("Market image delete failed")
            return jsonify({"error": "حذف تصویر انجام نشد"}), 500
        finally:
            conn.close()


    # مدیریت آگهی‌های بازار روستا توسط مدیر
    @app.route("/admin/market/ads", methods=["GET"])
    @admin_required
    def admin_market_ads():
        status_filter = request.args.get("status", "pending")
        allowed_statuses = {"all", "pending", "approved", "rejected", "deleted"}

        if status_filter not in allowed_statuses:
            return jsonify({"error": "وضعیت نامعتبر است"}), 400

        conn = connect_db()
        try:
            sql = """
                SELECT a.id, a.profile_id, a.ad_type, a.title, a.category,
                       a.description, a.price, a.quantity, a.condition,
                       a.address, a.status, a.created_at, a.expires_at,
                       a.category_id, a.subcategory_id, a.custom_category_name,
                       p.full_name, p.phone AS profile_phone,
                       p.allow_phone AS profile_allow_phone,
                       p.phone_verified, a.allow_phone AS ad_allow_phone,
                       c.name AS category_name, sc.name AS subcategory_name
                FROM market_ads a
                JOIN profiles p ON p.id = a.profile_id
                LEFT JOIN market_categories c ON c.id = a.category_id
                LEFT JOIN market_categories sc ON sc.id = a.subcategory_id
                WHERE a.village_id = ?
            """
            params = [village_id()]

            if status_filter != "all":
                sql += " AND a.status = ?"
                params.append(status_filter)

            sql += " ORDER BY a.created_at DESC, a.id DESC"

            rows = conn.execute(sql, params).fetchall()
            result = []

            for row in rows:
                item = public_ad(row)
                attach_images(conn, item)
                result.append(item)

            return jsonify(result)
        finally:
            conn.close()

    @app.route("/admin/market/ads/<int:ad_id>/<action>", methods=["POST"])
    @admin_required
    def admin_market_ad_action(ad_id, action):
        if action not in ("approve", "reject"):
            return jsonify({"error": "عملیات نامعتبر است"}), 400

        new_status = "approved" if action == "approve" else "rejected"
        now = datetime.now().isoformat()

        conn = connect_db()
        try:
            row = conn.execute("""
                SELECT id, status FROM market_ads
                WHERE id = ? AND village_id = ?
            """, (ad_id, village_id())).fetchone()

            if not row:
                return jsonify({"error": "آگهی پیدا نشد"}), 404

            if row["status"] == "deleted":
                return jsonify({"error": "آگهی حذف‌شده قابل بررسی نیست"}), 400

            conn.execute("""
                UPDATE market_ads
                SET status = ?, updated_at = ?
                WHERE id = ? AND village_id = ?
            """, (new_status, now, ad_id, village_id()))

            conn.commit()
            return jsonify({
                "message": "وضعیت آگهی تغییر کرد",
                "id": ad_id,
                "status": new_status
            })
        except Exception:
            conn.rollback()
            app.logger.exception("Admin market ad action failed")
            return jsonify({"error": "تغییر وضعیت آگهی انجام نشد"}), 500
        finally:
            conn.close()

    @app.route("/admin/market/images/<int:image_id>/<kind>", methods=["GET"])
    @admin_required
    def admin_market_image(image_id, kind):
        if kind not in ("original", "thumbnail"):
            return jsonify({"error": "نوع تصویر معتبر نیست"}), 400

        conn = connect_db()
        try:
            row = conn.execute("""
                SELECT i.image_path
                FROM market_ad_images i
                JOIN market_ads a ON a.id = i.ad_id
                WHERE i.id = ? AND a.village_id = ?
            """, (image_id, village_id())).fetchone()

            if not row:
                return jsonify({"error": "تصویر پیدا نشد"}), 404

            name = Path(row["image_path"]).name

            if kind == "original":
                return send_from_directory(original_dir, name)

            return send_from_directory(
                thumbnail_dir,
                Path(name).stem + ".webp"
            )
        finally:
            conn.close()
