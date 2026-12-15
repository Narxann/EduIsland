"""Phase 6: burtgel, admin, olon angi, elselt. Ugugdul zuvhun :memory: SQLite-d."""
import os
import secrets
import time

os.environ["SQLITE_PATH"] = ":memory:"
os.environ.pop("SUPABASE_URL", None)

from fastapi.testclient import TestClient  # noqa: E402

from app import main  # noqa: E402
from app.accounts import hash_password  # noqa: E402

client = TestClient(main.app)
H = lambda t: {"Authorization": f"Bearer {t}"}


def make_admin():
    uname = "admin" + secrets.token_hex(3)
    main.store.insert("teachers", {"teacher_id": "T-" + secrets.token_hex(4), "username": uname, "display_name": "Админ",
                                   "password_hash": hash_password("adminpass1"), "role": "admin", "active": True,
                                   "must_change_password": False, "created_at": time.time()})
    return client.post("/auth/login", json={"username": uname, "password": "adminpass1"}).json()["token"]


def make_teacher(admin_tok, uname):
    r = client.post("/admin/teachers", json={"username": uname, "display_name": "Багш " + uname}, headers=H(admin_tok)).json()
    tok = client.post("/auth/login", json={"username": uname, "password": r["temporary_password"]}).json()
    return r, tok


def test_admin_creates_teacher_and_classes_access_control():
    adm = make_admin()
    t1, l1 = make_teacher(adm, "bat" + secrets.token_hex(2))
    t2, l2 = make_teacher(adm, "dorj" + secrets.token_hex(2))
    assert l1["user"]["must_change_password"] is True
    row = main.store.select("teachers", {"teacher_id": t1["teacher_id"]})[0]
    assert row["password_hash"].startswith("pbkdf2$") and t1["temporary_password"] not in row["password_hash"]
    assert client.post("/auth/password", json={"old_password": "x", "new_password": "newpass123"}, headers=H(l1["token"])).status_code == 401
    assert client.post("/auth/password", json={"old_password": t1["temporary_password"], "new_password": "newpass123"}, headers=H(l1["token"])).status_code == 200
    # neg bagsh olon angi
    a = client.post("/admin/classes", json={"name": "8А", "teacher_ids": [t1["teacher_id"]]}, headers=H(adm)).json()
    b = client.post("/admin/classes", json={"name": "8Б", "teacher_ids": [t1["teacher_id"], t2["teacher_id"]]}, headers=H(adm)).json()
    me1 = client.get("/auth/me", headers=H(l1["token"])).json()
    assert {c["class_code"] for c in me1["classes"]} == {a["class_code"], b["class_code"]}
    assert client.get(f"/teacher/classes/{a['class_code']}/classroom", headers=H(l1["token"])).status_code == 200
    assert client.get(f"/teacher/classes/{a['class_code']}/classroom", headers=H(l2["token"])).status_code == 401   # uur angi
    assert client.get(f"/teacher/classes/{b['class_code']}/classroom", headers=H(l2["token"])).status_code == 200
    # admin angiin hicheel/daalgavar handahgui, bagsh admin API handahgui
    assert client.get(f"/teacher/classes/{a['class_code']}/classroom", headers=H(adm)).status_code == 401
    assert client.get(f"/teacher/classes/{a['class_code']}/assignments", headers=H(adm)).status_code == 401
    assert client.get("/admin/teachers", headers=H(l1["token"])).status_code == 403
    # bagshiig angias hasah -> erh alga
    client.put(f"/admin/classes/{b['class_code']}/teachers", json={"teacher_ids": [t1["teacher_id"]]}, headers=H(adm))
    assert client.get(f"/teacher/classes/{b['class_code']}/classroom", headers=H(l2["token"])).status_code == 401
    # idevhgui bolgoh -> session huchingui
    client.patch(f"/admin/teachers/{t2['teacher_id']}", json={"active": False}, headers=H(adm))
    assert client.get("/auth/me", headers=H(l2["token"])).status_code == 401
    r = client.patch(f"/admin/teachers/{t1['teacher_id']}", json={"reset_password": True}, headers=H(adm)).json()
    assert r["temporary_password"] and client.get("/auth/me", headers=H(l1["token"])).status_code == 401


def test_join_request_pending_approve_reject():
    adm = make_admin()
    t, lt = make_teacher(adm, "sar" + secrets.token_hex(2))
    c = client.post("/admin/classes", json={"name": "8В", "teacher_ids": [t["teacher_id"]]}, headers=H(adm)).json()
    code, tok = c["class_code"], lt["token"]
    ev = [{"event_id": f"jr-{code}-1", "type": "attempt", "subject": "physics", "chapter": 1, "room": 1, "skill_id": "2.1",
           "attempts": 1, "hints_used": 0, "sec": 10, "ts": time.time()}]
    r = client.post("/sync", json={"student_code": "local-1", "class_code": code, "nickname": "Анар", "events": ev}).json()
    assert r["enrollment"] == "pending" and r["accepted"] == [f"jr-{code}-1"]           # ugugdul aldagdahgui
    s = r["student_code"]
    assert client.get(f"/teacher/classes/{code}/classroom", headers=H(tok)).json()["students"] == []
    assert client.post("/presence/heartbeat", json={"student_code": s, "class_code": code, "session_id": "sess-pending-01"}).status_code == 404
    assert client.get("/student/assignments", params={"class_code": code, "student_code": s}).status_code == 404
    en = client.get(f"/teacher/classes/{code}/enrollment", headers=H(tok)).json()
    assert en["join_approval"] is True and en["students"][0]["status"] == "pending"
    assert client.post(f"/teacher/classes/{code}/enrollment/{s}", json={"status": "active"}, headers=H(tok)).json()["status"] == "active"
    cr = client.get(f"/teacher/classes/{code}/classroom", headers=H(tok)).json()
    assert len(cr["students"]) == 1 and cr["students"][0]["knowledge_score"] == 10     # umnuh dasgal haragdana
    r2 = client.post("/sync", json={"student_code": s, "class_code": code, "nickname": "Анар", "events": []}).json()
    assert r2["enrollment"] == "active"
    # tatgalzah
    r3 = client.post("/sync", json={"student_code": "local-2", "class_code": code, "nickname": "Хэн нэгэн", "events": []}).json()
    client.post(f"/teacher/classes/{code}/enrollment/{r3['student_code']}", json={"status": "rejected"}, headers=H(tok))
    assert client.post("/sync", json={"student_code": r3["student_code"], "class_code": code, "nickname": "Хэн нэгэн", "events": []}).json()["enrollment"] == "rejected"
    assert len(client.get(f"/teacher/classes/{code}/classroom", headers=H(tok)).json()["students"]) == 1
    # batlah shaardlagagui bolgoh -> shuud active
    client.put(f"/teacher/classes/{code}/join-approval", json={"join_approval": False}, headers=H(tok))
    assert client.post("/sync", json={"student_code": "local-3", "class_code": code, "nickname": "Тэнгис", "events": []}).json()["enrollment"] == "active"


def test_manual_add_is_claimed_by_game_profile():
    adm = make_admin()
    t, lt = make_teacher(adm, "oyu" + secrets.token_hex(2))
    c = client.post("/admin/classes", json={"name": "8Г", "teacher_ids": [t["teacher_id"]]}, headers=H(adm)).json()
    code, tok = c["class_code"], lt["token"]
    m = client.post(f"/teacher/classes/{code}/students", json={"nickname": "Билгүүн"}, headers=H(tok)).json()
    assert m["status"] == "active" and m["manual"] is True
    assert client.post(f"/teacher/classes/{code}/students", json={"nickname": " билгүүн "}, headers=H(tok)).status_code == 409
    r = client.post("/sync", json={"student_code": "local-9", "class_code": code, "nickname": "Билгүүн", "events": []}).json()
    assert r["student_code"] == m["student_code"] and r["enrollment"] == "active"
    # dahin ijil neree uur utasnaas orvol shine (pending) huselt bolno
    r2 = client.post("/sync", json={"student_code": "local-8", "class_code": code, "nickname": "Билгүүн", "events": []}).json()
    assert r2["student_code"] != m["student_code"] and r2["enrollment"] == "pending"


def test_legacy_class_unchanged_and_login_rate_limit_and_transfer():
    old = client.post("/teacher/classes", json={"name": "8Д"}).json()
    r = client.post("/sync", json={"student_code": "local-1", "class_code": old["class_code"], "nickname": "Хуучин", "events": []}).json()
    assert r["enrollment"] == "active"                                 # huuchin angi: shuud elsene
    assert client.get(f"/teacher/classes/{old['class_code']}/classroom", headers=H(old["teacher_token"])).status_code == 200
    for _ in range(5):
        assert client.post("/auth/login", json={"username": "nobody", "password": "x"}).status_code == 401
    assert client.post("/auth/login", json={"username": "nobody", "password": "x"}).status_code == 429
    adm = make_admin()
    new = client.post("/admin/classes", json={"name": "8Е"}, headers=H(adm)).json()
    tr = client.post(f"/admin/students/{r['student_code']}/transfer", json={"class_code": new["class_code"]}, headers=H(adm)).json()
    assert tr["class_code"] == new["class_code"]
    lst = client.get("/admin/students", params={"class_code": new["class_code"]}, headers=H(adm)).json()
    assert [x["student_code"] for x in lst] == [r["student_code"]]
    assert client.post(f"/admin/students/{r['student_code']}/status", json={"status": "removed"}, headers=H(adm)).json()["status"] == "removed"
    classes = {c["class_code"]: c for c in client.get("/admin/classes", headers=H(adm)).json()}
    assert classes[new["class_code"]]["counts"]["removed"] == 1


def test_legacy_class_create_requires_admin_when_not_dev(monkeypatch):
    # production-d (flag ugui) nevtrelgui angi uusgej bolohgui
    monkeypatch.delenv("ALLOW_OPEN_CLASS_CREATE", raising=False)
    assert client.post("/teacher/classes", json={"name": "8Х"}).status_code == 401
    adm = make_admin()
    t, lt = make_teacher(adm, "tuya" + secrets.token_hex(2))
    assert client.post("/teacher/classes", json={"name": "8Х"}, headers=H(lt["token"])).status_code == 403
    r = client.post("/teacher/classes", json={"name": "8Х"}, headers=H(adm))
    assert r.status_code == 200 and r.json()["teacher_token"]
