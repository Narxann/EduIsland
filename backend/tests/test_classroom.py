"""Teacher Web v2 virtual angiin API-iin test. Ugugdul zuvhun :memory: SQLite-d (production-d hurehgui)."""
import os
import time

os.environ["SQLITE_PATH"] = ":memory:"
os.environ.pop("SUPABASE_URL", None)

from fastapi.testclient import TestClient  # noqa: E402

from app import main  # noqa: E402
from app.classroom import knowledge_points, today_start  # noqa: E402

client = TestClient(main.app)


def new_class(name="8Б"):
    c = client.post("/teacher/classes", json={"name": name}).json()
    return c["class_code"], {"Authorization": f"Bearer {c['teacher_token']}"}


def add_student(code, nick, events=()):
    r = client.post("/sync", json={"student_code": "local-x", "class_code": code, "nickname": nick,
                                   "avatar": {"skin": 1, "hair": 0, "hair_col": 0, "shirt": "#2f6fde", "wear": {}},
                                   "events": list(events)})
    assert r.status_code == 200
    return r.json()["student_code"]


def att(i, ts, attempts=1, hints=0, subject="physics", ch=1, room=1, skill="2.1", sec=30.0):
    return {"event_id": f"{subject}-{i}-{ts}", "type": "attempt", "subject": subject, "chapter": ch, "room": room,
            "skill_id": skill, "qid": f"q{i}", "difficulty": 1, "correct": True, "attempts": attempts,
            "hints_used": hints, "sec": sec, "ts": ts}


def test_knowledge_rule_matches_game():
    assert knowledge_points({"attempts": 1, "hints_used": 0}) == 10
    assert knowledge_points({"attempts": 3, "hints_used": 0}) == 5
    assert knowledge_points({"attempts": 1, "hints_used": 2}) == 3


def test_classroom_requires_teacher_token_and_isolates_classes():
    a, ha = new_class("8А")
    b, hb = new_class("8В")
    sa = add_student(a, "Тэмүүлэн")
    assert client.get(f"/teacher/classes/{a}/classroom").status_code == 401
    # B angiin bagsh A angiig harj chadahgui
    assert client.get(f"/teacher/classes/{a}/classroom", headers=hb).status_code == 401
    assert client.get(f"/teacher/classes/{b}/students/{sa}", headers=hb).status_code == 404
    assert client.get(f"/teacher/classes/{a}/students/{sa}", headers=ha).status_code == 200


def test_presence_only_from_heartbeat_not_last_activity():
    code, h = new_class()
    s = add_student(code, "Анар", [att(1, time.time() - 5)])   # dunguj sayahan uildel hiisen
    d = client.get(f"/teacher/classes/{code}/classroom", headers=h).json()
    st = d["students"][0]
    assert st["presence"]["status"] == "unknown"          # heartbeat baihgui = medeelel alga
    assert d["presence_supported"] is False and d["board"]["active_students"] is None

    sid = "sess-aaaa-0001"
    assert client.post("/presence/heartbeat", json={"student_code": s, "class_code": code,
                                                    "session_id": sid}).status_code == 200
    d = client.get(f"/teacher/classes/{code}/classroom", headers=h).json()
    assert d["students"][0]["presence"]["status"] == "online" and d["board"]["active_students"] == 1

    client.post("/presence/heartbeat", json={"student_code": s, "class_code": code, "session_id": sid, "state": "ended"})
    d = client.get(f"/teacher/classes/{code}/classroom", headers=h).json()
    assert d["students"][0]["presence"]["status"] == "offline" and d["board"]["active_students"] == 0


def test_stale_heartbeat_is_offline():
    code, h = new_class()
    s = add_student(code, "Болд")
    client.post("/presence/heartbeat", json={"student_code": s, "class_code": code, "session_id": "sess-old-00001"})
    import app.classroom as cm
    later = time.time() + 600   # 10 minutiin daraa heartbeat ireegui
    d = cm.build_classroom(main.store.get_class(code), main.store.class_students(code),
                           main.store.class_events(code), main.store.class_presence(code), now=later)
    assert d["students"][0]["presence"]["status"] == "offline"


def test_heartbeat_rejects_unknown_student_and_class():
    code, _ = new_class()
    r = client.post("/presence/heartbeat", json={"student_code": "S-NOPE00", "class_code": code, "session_id": "sess-xxxx-1"})
    assert r.status_code == 404
    r = client.post("/presence/heartbeat", json={"student_code": "S-NOPE00", "class_code": "ZZ-0000", "session_id": "sess-xxxx-1"})
    assert r.status_code == 404


def test_classroom_metrics_and_no_game_points():
    code, h = new_class()
    now = time.time()
    t0 = today_start(now)
    s = add_student(code, "Сараа", [
        att(1, t0 + 60, attempts=1, sec=40),                 # 10
        att(2, t0 + 120, attempts=2, sec=20, room=2),        # 5
        att(3, t0 - 86400, attempts=1, hints=1, sec=100),    # 3, uchigdur
    ])
    d = client.get(f"/teacher/classes/{code}/classroom", headers=h).json()
    st = d["students"][0]
    assert st["knowledge_score"] == 18 and st["today_active_sec"] == 60
    assert st["progress"]["rooms_practiced"] == 2 and st["progress"]["rooms_total"] == 13  # mat 3.2, 3.3 nemegdsen
    assert d["board"]["class_avg_knowledge"] == 18
    assert d["board"]["today_assignment"]["count"] == 0 and d["board"]["assignment_completion"]["value"] is None
    flat = str(d).lower()
    assert "coin" not in flat and "game_points" not in flat

    det = client.get(f"/teacher/classes/{code}/students/{s}", headers=h).json()
    assert det["overview"]["knowledge_score"] == 18 and det["knowledge_series"][-1]["total"] == 18
    phys = next(x for x in det["subjects"] if x["subject"] == "physics")
    assert phys["rooms_practiced"] == 2 and phys["rooms_total"] == 8
    assert det["wrong_answer_detail_available"] is False
    assert {a["type"] for a in det["activity"]} == {"exercise_completed", "room_started"}


def test_registration_order_and_50_students():
    code, h = new_class()
    codes = [add_student(code, f"Сурагч {i:02d}") for i in range(50)]
    t = time.perf_counter()
    d = client.get(f"/teacher/classes/{code}/classroom", headers=h).json()
    assert time.perf_counter() - t < 1.0
    assert [s["student_code"] for s in d["students"]] == codes
    assert [s["order"] for s in d["students"]] == list(range(1, 51))


def test_period_filter_series_and_summary():
    code, h = new_class()
    now = time.time()
    t0 = today_start(now)
    s = add_student(code, "Ганаа", [
        att(1, t0 + 30, attempts=1),                 # unuudur 10
        att(2, t0 - 3 * 86400, attempts=2),          # 3 honogiin umnu 5
        att(3, t0 - 20 * 86400, attempts=1),         # 20 honogiin umnu 10
        att(4, t0 - 60 * 86400, attempts=1),         # 60 honogiin umnu 10
    ])
    url = f"/teacher/classes/{code}/students/{s}"
    day = client.get(url + "?period=day", headers=h).json()
    assert len(day["knowledge_series"]) == 24 and day["period_summary"]["knowledge_gained"] == 10
    assert day["knowledge_series"][-1]["total"] == 35            # umnuh onoo hurimtlagdana
    week = client.get(url + "?period=week", headers=h).json()
    assert len(week["knowledge_series"]) == 7 and week["period_summary"]["knowledge_gained"] == 15
    month = client.get(url + "?period=month", headers=h).json()
    assert len(month["knowledge_series"]) == 30 and month["period_summary"]["attempts"] == 3
    allp = client.get(url + "?period=all", headers=h).json()
    assert allp["period_summary"]["knowledge_gained"] == 35 and allp["knowledge_series"][0]["total"] == 10
    assert client.get(url + "?period=year", headers=h).status_code == 422


def test_question_enrichment_and_room_completion():
    code, h = new_class()
    now = time.time()
    # physics ch1 room2 = quiz (phy-1-001..), physics ch1 room1 = lab3d (4 alham + asuult = s5)
    ev = [
        {**att(1, now - 500, attempts=3, hints=1, ch=1, room=2), "qid": "phy-1-001", "skill_id": "2.1"},
        {**att(2, now - 400, attempts=2, ch=1, room=2), "qid": "phy-1-002", "skill_id": "2.1"},
        {**att(3, now - 300, attempts=1, ch=1, room=1), "qid": "physics-1.1-s5", "skill_id": "2.1"},
    ]
    s = add_student(code, "Хонгор", ev)
    d = client.get(f"/teacher/classes/{code}/students/{s}", headers=h).json()
    weak = d["weak_skills"][0]
    first = next(i for i in weak["items"] if i["qid"] == "phy-1-001")
    assert first["question"]["text"].startswith("Машин 2 цагт") and first["question"]["correct_answer"] == "60 км/ц"
    assert first["first_try"] is False and first["attempts"] == 3
    types = [a["type"] for a in d["activity"]]
    assert "room_completed" in types                       # lab3d tugsgoliin asuult = uruu duussan
    room1 = d["subjects"][0]["chapters"][0]["rooms"][0]
    assert room1["completed"] is True and room1["title"]
    assert d["overview"]["rooms_completed"] == 1
