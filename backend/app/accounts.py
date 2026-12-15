"""
Phase 6: bagsh/adminii burtgel, olon angi, elselt.
  - Bagshiin burtgeliig ZUVHUN admin uusgene (tools/create_admin.py-aar anhnii admin).
  - Neg bagsh olon angi udirdana (teacher_classes). Zuvhun uuriin angid handana.
  - Suragch neg angid hariyaalagdana. Togloomoos angiin kodoor elseh huselt irne:
    angid "bagsh batlah" idevhtei bol pending, ugui bol shuud active.
  - Bagsh huseltiig batlah/tatgalzah, suragchiig garaar nemeh, hasah.
    Garaar nemsen suragchiig togloomoos ijil nereer orj irehed ter burtgeltei holbono.
  - Admin: bagsh, angi, suragchiin burtgel, elselt. Hicheeliin aguulga, daalgavar, dund handahgui.
  - Huuchin "angiin kod + tulhuur" nevtrelt heveer ajillana (backward compatible).
Nuuts ug: PBKDF2-SHA256 (200k), session token-iig zuvhun sha256 helbereer hadgalna.
"""
import hashlib
import hmac
import secrets
import time
from collections import defaultdict

from fastapi import APIRouter, Depends, Header, HTTPException
from pydantic import BaseModel, Field

SESSION_TTL = 12 * 3600
PBKDF2_ITER = 200_000
MAX_FAILS = 5
FAIL_WINDOW = 300
STATUSES = ("pending", "active", "rejected", "removed")


# ---------- nuuts ug, token ----------

def hash_password(pw: str) -> str:
    salt = secrets.token_bytes(16)
    h = hashlib.pbkdf2_hmac("sha256", pw.encode(), salt, PBKDF2_ITER)
    return f"pbkdf2${PBKDF2_ITER}${salt.hex()}${h.hex()}"


def check_password(pw: str, stored: str) -> bool:
    try:
        _, it, salt, h = stored.split("$")
        got = hashlib.pbkdf2_hmac("sha256", pw.encode(), bytes.fromhex(salt), int(it))
        return hmac.compare_digest(got.hex(), h)
    except (ValueError, AttributeError):
        return False


def _sha(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def norm_name(s: str) -> str:
    return " ".join((s or "").lower().split())


# ---------- schema ----------

class LoginIn(BaseModel):
    username: str = Field(min_length=1, max_length=60)
    password: str = Field(min_length=1, max_length=200)


class PasswordIn(BaseModel):
    old_password: str = Field(max_length=200)
    new_password: str = Field(min_length=8, max_length=200)


class TeacherIn(BaseModel):
    username: str = Field(min_length=3, max_length=60, pattern=r"^[a-zA-Z0-9._-]+$")
    display_name: str = Field(min_length=1, max_length=80)
    role: str = Field(default="teacher", pattern="^(teacher|admin)$")


class TeacherPatch(BaseModel):
    display_name: str | None = Field(default=None, max_length=80)
    active: bool | None = None
    reset_password: bool = False


class ClassIn(BaseModel):
    name: str = Field(min_length=1, max_length=20)
    grade: int = Field(default=8, ge=1, le=12)
    teacher_ids: list[str] = Field(default_factory=list, max_length=20)


class ClassTeachersIn(BaseModel):
    teacher_ids: list[str] = Field(max_length=20)


class StudentIn(BaseModel):
    nickname: str = Field(min_length=1, max_length=30)


class StatusIn(BaseModel):
    status: str = Field(pattern="^(active|rejected|removed)$")


class TransferIn(BaseModel):
    class_code: str


class JoinSettingIn(BaseModel):
    join_approval: bool


# ---------- elselt (sync-ees duudna) ----------

def join_approval(store, class_code: str) -> bool:
    rows = store.select("class_settings", {"class_code": class_code})
    v = rows[0].get("join_approval") if rows else None
    # admin-ii uusgesen angi: anhnaasaa True (create_class bichne). Huuchin angi (tohirgoogui): umnuh shig shuud elsene
    return False if v is None else bool(v)


def resolve_student(store, cls: dict, student_code: str, nickname: str, avatar: dict | None) -> tuple[str, str]:
    """Togloomoos irsen suragchiig oloh/uusgeh. Butsaah: (student_code, enrollment_status)."""
    code = student_code or ""
    if code and not code.startswith("local-"):
        st = store.get_student(code)
        if st:
            store.upsert_student(code, st["class_code"], nickname[:30] or st.get("nickname") or "", avatar)
            return code, st.get("status") or "active"
    # shine suragch: bagsh garaar nemsen, holbogdoogui ijil nertei burtgel baival tuund holbono
    nn = norm_name(nickname)
    if nn:
        for s in store.class_students_all(cls["class_code"]):
            if s.get("manual") and norm_name(s.get("nickname", "")) == nn and (s.get("status") or "active") == "active":
                store.update("students", "student_code", s["student_code"], {"manual": False})
                store.upsert_student(s["student_code"], cls["class_code"], nickname[:30], avatar)
                return s["student_code"], "active"
    if not code or code.startswith("local-"):
        code = "S-" + secrets.token_hex(3).upper()
    status = "pending" if join_approval(store, cls["class_code"]) else "active"
    store.new_student({"student_code": code, "class_code": cls["class_code"], "nickname": nickname[:30],
                       "avatar": avatar, "status": status, "manual": 0, "requested_at": time.time()})
    return code, status


# ---------- nevtrelt ----------

class Auth:
    def __init__(self, store):
        self.store = store
        self.fails: dict[str, list[float]] = defaultdict(list)

    def user_from_token(self, token: str) -> dict | None:
        if not token:
            return None
        rows = self.store.select("auth_sessions", {"token_hash": _sha(token)})
        if not rows or rows[0]["expires_at"] < time.time():
            return None
        t = self.store.select("teachers", {"teacher_id": rows[0]["teacher_id"]})
        if not t or not t[0].get("active"):
            return None
        return t[0]

    def classes_of(self, teacher_id: str) -> list[str]:
        return [r["class_code"] for r in self.store.select("teacher_classes", {"teacher_id": teacher_id})]


def public_user(t: dict) -> dict:
    return {"teacher_id": t["teacher_id"], "username": t["username"], "display_name": t["display_name"],
            "role": t["role"], "active": bool(t.get("active")), "must_change_password": bool(t.get("must_change_password"))}


def make_router(store, auth: Auth) -> APIRouter:
    r = APIRouter()

    def current(authorization: str = Header(default="")) -> dict:
        u = auth.user_from_token(authorization.removeprefix("Bearer ").strip())
        if not u:
            raise HTTPException(401, "Нэвтрэх шаардлагатай")
        return u

    def admin(u: dict = Depends(current)) -> dict:
        if u["role"] != "admin":
            raise HTTPException(403, "Зөвхөн админ")
        return u

    def class_view(c: dict) -> dict:
        return {"class_code": c["class_code"], "name": c["name"], "grade": c["grade"]}

    # ---- auth ----
    @r.post("/auth/login")
    def login(body: LoginIn):
        uname = body.username.strip().lower()
        now = time.time()
        auth.fails[uname] = [t for t in auth.fails[uname] if now - t < FAIL_WINDOW]
        if len(auth.fails[uname]) >= MAX_FAILS:
            raise HTTPException(429, "Олон удаа буруу оролдсон. 5 минутын дараа дахин оролдоно уу")
        rows = store.select("teachers", {"username": uname})
        t = rows[0] if rows else None
        if not t or not t.get("active") or not check_password(body.password, t["password_hash"]):
            auth.fails[uname].append(now)
            raise HTTPException(401, "Нэвтрэх нэр эсвэл нууц үг буруу")
        auth.fails.pop(uname, None)
        token = secrets.token_urlsafe(32)
        store.insert("auth_sessions", {"token_hash": _sha(token), "teacher_id": t["teacher_id"],
                                       "created_at": now, "expires_at": now + SESSION_TTL})
        return {"token": token, "expires_at": now + SESSION_TTL, "user": public_user(t)}

    @r.post("/auth/logout")
    def logout(authorization: str = Header(default="")):
        tok = authorization.removeprefix("Bearer ").strip()
        if tok:
            store.delete("auth_sessions", "token_hash", _sha(tok))
        return {"ok": True}

    @r.get("/auth/me")
    def me(u: dict = Depends(current)):
        classes = []
        if u["role"] == "teacher":
            for code in auth.classes_of(u["teacher_id"]):
                c = store.get_class(code)
                if c:
                    classes.append(class_view(c))
        return {"user": public_user(u), "classes": classes}

    @r.post("/auth/password")
    def change_password(body: PasswordIn, u: dict = Depends(current)):
        if not check_password(body.old_password, u["password_hash"]):
            raise HTTPException(401, "Одоогийн нууц үг буруу")
        store.update("teachers", "teacher_id", u["teacher_id"],
                     {"password_hash": hash_password(body.new_password), "must_change_password": False})
        return {"ok": True}

    # ---- bagsh: elselt ----
    def teacher_cls(class_code: str, u: dict = Depends(current)) -> dict:
        c = store.get_class(class_code.upper())
        if not c or u["role"] != "teacher" or c["class_code"] not in auth.classes_of(u["teacher_id"]):
            raise HTTPException(404, "Анги олдсонгүй")
        return c

    def student_in(c: dict, code: str) -> dict:
        s = store.get_student(code)
        if not s or s["class_code"] != c["class_code"]:
            raise HTTPException(404, "Сурагч олдсонгүй")
        return s

    def student_view(s: dict) -> dict:
        return {"student_code": s["student_code"], "nickname": s.get("nickname") or "", "class_code": s["class_code"],
                "status": s.get("status") or "active", "manual": bool(s.get("manual")),
                "created_at": s.get("created_at"), "requested_at": s.get("requested_at"), "decided_at": s.get("decided_at")}

    def set_status(s: dict, status: str) -> dict:
        store.update("students", "student_code", s["student_code"], {"status": status, "decided_at": time.time()})
        return {**student_view(s), "status": status}

    @r.get("/teacher/classes/{class_code}/enrollment")
    def enrollment(c: dict = Depends(teacher_cls)):
        rows = [student_view(s) for s in store.class_students_all(c["class_code"])]
        return {"class": class_view(c), "join_approval": join_approval(store, c["class_code"]), "students": rows}

    @r.post("/teacher/classes/{class_code}/enrollment/{student_code}")
    def decide(student_code: str, body: StatusIn, c: dict = Depends(teacher_cls)):
        return set_status(student_in(c, student_code), body.status)

    @r.post("/teacher/classes/{class_code}/students")
    def add_student(body: StudentIn, c: dict = Depends(teacher_cls)):
        nn = norm_name(body.nickname)
        if any(norm_name(s.get("nickname", "")) == nn and (s.get("status") or "active") in ("active", "pending")
               for s in store.class_students_all(c["class_code"])):
            raise HTTPException(409, "Энэ нэртэй сурагч ангид аль хэдийн байна")
        code = "S-" + secrets.token_hex(3).upper()
        store.new_student({"student_code": code, "class_code": c["class_code"], "nickname": body.nickname.strip(),
                           "avatar": None, "status": "active", "manual": 1, "requested_at": None})
        return student_view(store.get_student(code))

    @r.put("/teacher/classes/{class_code}/join-approval")
    def set_join(body: JoinSettingIn, c: dict = Depends(teacher_cls)):
        rows = store.select("class_settings", {"class_code": c["class_code"]})
        if rows:
            store.update("class_settings", "class_code", c["class_code"], {"join_approval": body.join_approval, "updated_at": time.time()})
        else:
            store.insert("class_settings", {"class_code": c["class_code"], "grading_enabled": False, "knowledge_weight": 0,
                                            "knowledge_target": 300, "approved_at": None, "updated_at": time.time(),
                                            "join_approval": body.join_approval})
        return {"join_approval": body.join_approval}

    # ---- admin ----
    @r.get("/admin/teachers")
    def list_teachers(_: dict = Depends(admin)):
        out = []
        for t in store.select("teachers", {"role": "teacher"}, "created_at") + store.select("teachers", {"role": "admin"}, "created_at"):
            out.append({**public_user(t), "classes": auth.classes_of(t["teacher_id"]), "created_at": t["created_at"]})
        return out

    @r.post("/admin/teachers")
    def create_teacher(body: TeacherIn, _: dict = Depends(admin)):
        uname = body.username.lower()
        if store.select("teachers", {"username": uname}):
            raise HTTPException(409, "Энэ нэвтрэх нэр бүртгэлтэй")
        temp = secrets.token_urlsafe(9)
        row = {"teacher_id": "T-" + secrets.token_hex(4), "username": uname, "display_name": body.display_name.strip(),
               "password_hash": hash_password(temp), "role": body.role, "active": True, "must_change_password": True,
               "created_at": time.time()}
        store.insert("teachers", row)
        # tur nuuts ugiig NEG L UDAA haruulna (hadgalahgui)
        return {**public_user(row), "classes": [], "temporary_password": temp}

    @r.patch("/admin/teachers/{teacher_id}")
    def patch_teacher(teacher_id: str, body: TeacherPatch, me_: dict = Depends(admin)):
        rows = store.select("teachers", {"teacher_id": teacher_id})
        if not rows:
            raise HTTPException(404, "Багш олдсонгүй")
        if teacher_id == me_["teacher_id"] and body.active is False:
            raise HTTPException(422, "Өөрийгөө идэвхгүй болгох боломжгүй")
        fields: dict = {}
        if body.display_name is not None:
            fields["display_name"] = body.display_name.strip()
        if body.active is not None:
            fields["active"] = body.active
        temp = None
        if body.reset_password:
            temp = secrets.token_urlsafe(9)
            fields["password_hash"] = hash_password(temp)
            fields["must_change_password"] = True
        if fields:
            store.update("teachers", "teacher_id", teacher_id, fields)
        if body.active is False or body.reset_password:
            for s in store.select("auth_sessions", {"teacher_id": teacher_id}):
                store.delete("auth_sessions", "token_hash", s["token_hash"])
        t = store.select("teachers", {"teacher_id": teacher_id})[0]
        return {**public_user(t), "classes": auth.classes_of(teacher_id), **({"temporary_password": temp} if temp else {})}

    def teachers_of(code: str) -> list[str]:
        return [r_["teacher_id"] for r_ in store.select("teacher_classes", {"class_code": code})]

    def set_class_teachers(code: str, ids: list[str]) -> None:
        valid = {t["teacher_id"] for t in store.select("teachers", {"role": "teacher"})}
        if any(i not in valid for i in ids):
            raise HTTPException(422, "Багш олдсонгүй")
        for tid in teachers_of(code):
            if tid not in ids:
                for row in store.select("teacher_classes", {"teacher_id": tid, "class_code": code}):
                    _delete_link(row)
        have = set(teachers_of(code))
        for tid in ids:
            if tid not in have:
                store.insert("teacher_classes", {"teacher_id": tid, "class_code": code})

    def _delete_link(row: dict) -> None:
        if hasattr(store, "base"):
            rr = store.c.delete(f"{store.base}/teacher_classes", headers=store.h,
                                params={"teacher_id": f"eq.{row['teacher_id']}", "class_code": f"eq.{row['class_code']}"})
            rr.raise_for_status()
        else:
            with store.lock:
                store.db.execute("delete from teacher_classes where teacher_id=? and class_code=?", (row["teacher_id"], row["class_code"]))
                store.db.commit()

    @r.get("/admin/classes")
    def list_classes(_: dict = Depends(admin)):
        out = []
        for c in store.all_classes():
            st = store.class_students_all(c["class_code"])
            cnt = {k: sum(1 for s in st if (s.get("status") or "active") == k) for k in STATUSES}
            out.append({**class_view(c), "teacher_ids": teachers_of(c["class_code"]), "counts": cnt,
                        "join_approval": join_approval(store, c["class_code"])})
        return out

    @r.post("/admin/classes")
    def create_class(body: ClassIn, _: dict = Depends(admin)):
        code = f"{body.grade}{body.name.strip()[-1:].upper()}-{secrets.randbelow(9000) + 1000}"
        while store.get_class(code):
            code = f"{body.grade}{body.name.strip()[-1:].upper()}-{secrets.randbelow(9000) + 1000}"
        # huuchin tulhuuriin bagana shaardlagatai: sanamsargui utga, hend ch uguhgui (bagsh burtgeleer nevterne)
        store.create_class({"class_code": code, "grade": body.grade, "name": body.name.strip(), "student_count": 30,
                            "token_hash": _sha(secrets.token_urlsafe(24))})
        set_class_teachers(code, body.teacher_ids)
        store.insert("class_settings", {"class_code": code, "grading_enabled": False, "knowledge_weight": 0,
                                        "knowledge_target": 300, "approved_at": None, "updated_at": time.time(),
                                        "join_approval": True})
        return {**class_view(store.get_class(code)), "teacher_ids": teachers_of(code), "join_approval": True}

    @r.put("/admin/classes/{class_code}/teachers")
    def class_teachers(class_code: str, body: ClassTeachersIn, _: dict = Depends(admin)):
        c = store.get_class(class_code.upper())
        if not c:
            raise HTTPException(404, "Анги олдсонгүй")
        set_class_teachers(c["class_code"], body.teacher_ids)
        return {**class_view(c), "teacher_ids": teachers_of(c["class_code"])}

    @r.get("/admin/students")
    def admin_students(class_code: str | None = None, status: str | None = None, q: str = "", _: dict = Depends(admin)):
        rows = store.class_students_all(class_code.upper()) if class_code else store.all_students()
        names = {c["class_code"]: c["name"] for c in store.all_classes()}
        out = []
        for s in rows:
            v = student_view(s)
            if status and v["status"] != status:
                continue
            if q and norm_name(q) not in norm_name(v["nickname"]) and q.upper() not in v["student_code"]:
                continue
            out.append({**v, "class_name": names.get(v["class_code"], "")})
        return out[:1000]

    @r.post("/admin/students/{student_code}/status")
    def admin_status(student_code: str, body: StatusIn, _: dict = Depends(admin)):
        s = store.get_student(student_code)
        if not s:
            raise HTTPException(404, "Сурагч олдсонгүй")
        return set_status(s, body.status)

    @r.post("/admin/students/{student_code}/transfer")
    def transfer(student_code: str, body: TransferIn, _: dict = Depends(admin)):
        s = store.get_student(student_code)
        c = store.get_class(body.class_code.upper())
        if not s or not c:
            raise HTTPException(404, "Сурагч эсвэл анги олдсонгүй")
        # suragch neg angid: umnuh angiin ugugdul (event) ter angid uldene, shine angid shinees ehelne
        store.update("students", "student_code", student_code, {"class_code": c["class_code"], "decided_at": time.time()})
        return student_view(store.get_student(student_code))

    return r
