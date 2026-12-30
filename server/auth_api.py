import hashlib
import hmac
import json
import re
import secrets
import sqlite3
import time
import urllib.request
import urllib.error

from datetime import datetime, timedelta
from pathlib import Path
from uuid import uuid4
from flask import request, jsonify


OTP_TEMPLATE = "142"
OTP_VALID_SECONDS = 180
OTP_RESEND_SECONDS = 60
OTP_MAX_ATTEMPTS = 5
SESSION_VALID_DAYS = 30

PHONE_PATTERN = re.compile(r"^09[0-9]{9}$")


def register_auth_routes(app, connect_db, base_dir):

    token_file = Path(base_dir) / "arianet_token.txt"

    def normalize_phone(phone):
        phone = str(phone or "").strip()
        phone = phone.replace(" ", "").replace("-", "")

        if phone.startswith("+98"):
            phone = "0" + phone[3:]
        elif phone.startswith("0098"):
            phone = "0" + phone[4:]

        if not PHONE_PATTERN.fullmatch(phone):
            return None

        return phone

    secret_file = Path(base_dir) / "auth_secret.txt"

    if not secret_file.exists():
        raise RuntimeError("Authentication secret file is missing")

    auth_secret = secret_file.read_bytes().strip()

    if len(auth_secret) < 32:
        raise RuntimeError("Authentication secret is invalid")

    def hash_value(value):
        return hmac.new(
            auth_secret,
            value.encode("utf-8"),
            hashlib.sha256
        ).hexdigest()

    def get_current_user():
        authorization = request.headers.get("Authorization", "")

        if not authorization.startswith("Bearer "):
            return None

        token = authorization[7:].strip()
        if not token:
            return None

        now = int(time.time())
        conn = connect_db()
        try:
            row = conn.execute("""
                SELECT p.id, p.full_name, p.phone,
                       p.phone_verified, p.status
                FROM user_sessions s
                JOIN profiles p ON p.id = s.profile_id
                WHERE s.token_hash = ? AND s.expires_at > ?
            """, (hash_value(token), now)).fetchone()

            return dict(row) if row else None
        finally:
            conn.close()

    def create_auth_tables():
        conn = connect_db()
        try:
            conn.execute("""
                CREATE TABLE IF NOT EXISTS otp_codes (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    phone TEXT NOT NULL,
                    full_name TEXT NOT NULL,
                    code_hash TEXT NOT NULL,
                    expires_at INTEGER NOT NULL,
                    attempts INTEGER NOT NULL DEFAULT 0,
                    created_at INTEGER NOT NULL,
                    used INTEGER NOT NULL DEFAULT 0
                )
            """)

            conn.execute("""
                CREATE INDEX IF NOT EXISTS idx_otp_phone
                ON otp_codes(phone, created_at)
            """)

            conn.execute("""
                CREATE TABLE IF NOT EXISTS user_sessions (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    profile_id INTEGER NOT NULL,
                    token_hash TEXT NOT NULL UNIQUE,
                    expires_at INTEGER NOT NULL,
                    created_at INTEGER NOT NULL,
                    FOREIGN KEY(profile_id) REFERENCES profiles(id)
                )
            """)

            conn.execute("""
                CREATE INDEX IF NOT EXISTS idx_sessions_profile
                ON user_sessions(profile_id)
            """)

            conn.commit()
        finally:
            conn.close()

    def send_sms(phone, code):
        if not token_file.exists():
            raise RuntimeError("SMS token file is missing")

        token = token_file.read_text().strip()
        if not token:
            raise RuntimeError("SMS token is empty")

        payload = {
            "receptor": phone,
            "template": OTP_TEMPLATE,
            "tokens": {"code": code},
            "client_reference": "atlas-otp-" + uuid4().hex
        }

        req = urllib.request.Request(
            "https://api.ariaservice.net/sms/v1/verify/lookup",
            data=json.dumps(payload).encode("utf-8"),
            headers={
                "Authorization": "Bearer " + token,
                "Content-Type": "application/json"
            },
            method="POST"
        )

        with urllib.request.urlopen(req, timeout=25) as response:
            result = json.loads(response.read().decode("utf-8"))
            return response.status, result

    @app.route("/auth/send-code", methods=["POST"])
    def auth_send_code():
        data = request.get_json(silent=True) or {}

        phone = normalize_phone(data.get("phone"))

        if not phone:
            return jsonify({"error": "شماره موبایل معتبر نیست"}), 400

        now = int(time.time())
        conn = connect_db()

        try:
            profile = conn.execute(
                "SELECT full_name FROM profiles WHERE phone = ?",
                (phone,)
            ).fetchone()

            if profile:
                full_name = profile["full_name"]
            else:
                full_name = " ".join(
                    str(data.get("full_name") or "").strip().split()
                )
                if (
                    len(full_name) < 3
                    or len(full_name) > 100
                    or not re.fullmatch(r'^[اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی]+(?: [اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی]+)*$', full_name)
                ):
                    return jsonify({"error": "نام و نام خانوادگی را فقط با حروف فارسی وارد کنید"}), 400

            recent = conn.execute("""
                SELECT created_at
                FROM otp_codes
                WHERE phone = ?
                ORDER BY id DESC LIMIT 1
            """, (phone,)).fetchone()

            if recent and now - recent["created_at"] < OTP_RESEND_SECONDS:
                return jsonify({
                    "error": "لطفاً کمی بعد دوباره درخواست دهید"
                }), 429

            daily_count = conn.execute("""
                SELECT COUNT(*) AS total
                FROM otp_codes
                WHERE phone = ? AND created_at > ?
            """, (phone, now - 86400)).fetchone()["total"]

            if daily_count >= 10:
                return jsonify({
                    "error": "محدودیت روزانه ارسال کد"
                }), 429

            conn.execute("""
                UPDATE otp_codes
                SET used = 1
                WHERE phone = ? AND used = 0
            """, (phone,))

            code = str(secrets.randbelow(90000) + 10000)
            code_hash = hash_value(code)

            conn.execute("""
                INSERT INTO otp_codes
                (phone, full_name, code_hash, expires_at,
                 attempts, created_at, used)
                VALUES (?, ?, ?, ?, 0, ?, 0)
            """, (
                phone,
                full_name,
                code_hash,
                now + OTP_VALID_SECONDS,
                now
            ))
            conn.commit()

            try:
                status, result = send_sms(phone, code)
            except urllib.error.HTTPError as error:
                app.logger.error(
                    "SMS provider HTTP error: %s", error.code
                )
                conn.execute("""
                    UPDATE otp_codes SET used = 1
                    WHERE phone = ? AND created_at = ?
                """, (phone, now))
                conn.commit()
                return jsonify({
                    "error": "ارسال پیامک انجام نشد"
                }), 502
            except Exception:
                app.logger.exception("SMS provider connection error")
                # Network errors may happen after the provider accepted
                # the SMS. Keep this OTP valid until its normal expiry.
                return jsonify({
                    "error": "وضعیت ارسال پیامک مشخص نیست؛ کمی بعد کد را امتحان کنید"
                }), 503

            return jsonify({
                "message": "کد تأیید ارسال شد",
                "expires_in": OTP_VALID_SECONDS,
                "resend_after": OTP_RESEND_SECONDS,
                "provider_status": status
            }), 200

        finally:
            conn.close()

    @app.route("/auth/verify-code", methods=["POST"])
    def auth_verify_code():
        data = request.get_json(silent=True) or {}

        phone = normalize_phone(data.get("phone"))
        code = str(data.get("code") or "").strip()

        if not phone or not re.fullmatch(r"[0-9]{5}", code):
            return jsonify({"error": "اطلاعات واردشده معتبر نیست"}), 400

        now = int(time.time())
        conn = connect_db()

        try:
            otp = conn.execute("""
                SELECT *
                FROM otp_codes
                WHERE phone = ? AND used = 0
                ORDER BY id DESC LIMIT 1
            """, (phone,)).fetchone()

            if not otp:
                return jsonify({"error": "کد معتبر نیست یا منقضی شده"}), 400

            if otp["expires_at"] < now:
                conn.execute(
                    "UPDATE otp_codes SET used = 1 WHERE id = ?",
                    (otp["id"],)
                )
                conn.commit()
                return jsonify({"error": "زمان کد به پایان رسیده است"}), 400

            if otp["attempts"] >= OTP_MAX_ATTEMPTS:
                conn.execute(
                    "UPDATE otp_codes SET used = 1 WHERE id = ?",
                    (otp["id"],)
                )
                conn.commit()
                return jsonify({"error": "تعداد تلاش‌ها بیش از حد مجاز است"}), 429

            if not hmac.compare_digest(
                otp["code_hash"], hash_value(code)
            ):
                conn.execute("""
                    UPDATE otp_codes
                    SET attempts = attempts + 1
                    WHERE id = ?
                """, (otp["id"],))
                conn.commit()
                return jsonify({"error": "کد تأیید اشتباه است"}), 400

            profile = conn.execute("""
                SELECT id, full_name, phone, phone_verified, status
                FROM profiles WHERE phone = ?
            """, (phone,)).fetchone()

            if profile:
                profile_id = profile["id"]
                conn.execute("""
                    UPDATE profiles
                    SET phone_verified = 1
                    WHERE id = ?
                """, (profile_id,))
            else:
                full_name = otp["full_name"]
                cursor = conn.execute("""
                    INSERT INTO profiles
                    (full_name, phone, phone_verified,
                     allow_phone, status, created_at)
                    VALUES (?, ?, 1, 0, 'pending', ?)
                """, (
                    full_name,
                    phone,
                    datetime.now().isoformat()
                ))
                profile_id = cursor.lastrowid

            conn.execute(
                "UPDATE otp_codes SET used = 1 WHERE id = ?",
                (otp["id"],)
            )

            session_token = secrets.token_urlsafe(48)
            token_hash = hash_value(session_token)
            session_expiry = now + SESSION_VALID_DAYS * 86400

            conn.execute("""
                INSERT INTO user_sessions
                (profile_id, token_hash, expires_at, created_at)
                VALUES (?, ?, ?, ?)
            """, (
                profile_id,
                token_hash,
                session_expiry,
                now
            ))

            conn.commit()

            return jsonify({
                "message": "شماره موبایل تأیید شد",
                "token": session_token,
                "expires_in": SESSION_VALID_DAYS * 86400,
                "profile": {
                    "id": profile_id,
                    "full_name": profile["full_name"] if profile else otp["full_name"],
                    "phone": phone,
                    "phone_verified": True
                }
            }), 200

        finally:
            conn.close()

    @app.route("/auth/me", methods=["GET"])
    def auth_me():
        profile = get_current_user()
        if not profile:
            return jsonify({"error": "نشست منقضی یا نامعتبر است"}), 401
        return jsonify({"profile": profile}), 200

    @app.route("/auth/logout", methods=["POST"])
    def auth_logout():
        authorization = request.headers.get("Authorization", "")
        if not authorization.startswith("Bearer "):
            return jsonify({"error": "نیاز به ورود مجدد است"}), 401

        token = authorization[7:].strip()
        if not token:
            return jsonify({"error": "نشست معتبر نیست"}), 401

        conn = connect_db()
        try:
            cursor = conn.execute(
                "DELETE FROM user_sessions WHERE token_hash = ?",
                (hash_value(token),)
            )
            conn.commit()

            if cursor.rowcount == 0:
                return jsonify({"error": "نشست معتبر نیست"}), 401

            return jsonify({"message": "با موفقیت از حساب خارج شدید"}), 200
        finally:
            conn.close()

    create_auth_tables()
    return get_current_user
