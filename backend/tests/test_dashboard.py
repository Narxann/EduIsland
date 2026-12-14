"""Dashboard (Phase 4). Ugugdul zuvhun :memory: SQLite-d."""
import os
import time

os.environ["SQLITE_PATH"] = ":memory:"
os.environ.pop("SUPABASE_URL", None)

from fastapi.testclient import TestClient  # noqa: E402

from app.classroom import today_start  # noqa: E402
from app.main import app  # noqa: E402

client = TestClient(app)


def setup():
    c = client.post("/teacher/classes", json={"name": "8Д"}).json()
    return c["class_code"], {"Authorization": f"Bearer {c['teacher_token']}"}


def ev(code, i, ts, ft=True, subject="physics", skill="2.1", hints=0):
    return {"event_id": f"db-{code}-{i}-{ts}", "type": "attempt", "subject": subject, "chapter": 1, "room": 1 + i % 3,
            "skill_id": skill, "qid": f"q{i}", "difficulty": 1, "correct": True, "attempts": 1 if ft else 3,
            "hints_used": hints, "sec": 60, "ts": ts}


def test_dashboard_overview_trends_topics_risk():
    code, h = setup()
    now = time.time()
    t0 = today_start(now)
    # A: 12 dasgal, ihenh ni buruu -> ML (baseline s_acc) ersdeltei
    a = [ev(code, i, t0 + 60 + i, ft=(i % 4 == 0), skill="2.1") for i in range(12)]
    client.post("/sync", json={"student_code": "local-a", "class_code": code, "nickname": "А", "events": a})
    # B: 8 honogiin umnu l idevhtei -> idevhgui
    b = [ev(code, 100 + i, now - 8 * 86400 + i, ft=True, subject="math", skill="1.3") for i in range(3)]
    client.post("/sync", json={"student_code": "local-b", "class_code": code, "nickname": "Б", "events": b})
    client.post("/sync", json={"student_code": "local-c", "class_code": code, "nickname": "В", "events": []})
    d = client.get(f"/teacher/classes/{code}/dashboard?period=week", headers=h).json()
    assert d["student_count"] == 3 and d["overview"]["attempts"] == 12 and d["overview"]["active_students"] == 1
    assert d["overview"]["students_never_active"] == 1
    assert d["previous"]["attempts"] == 3                                  # umnuh 7 honog
    assert len(d["activity_series"]) == 7 and sum(x["attempts"] for x in d["activity_series"]) == 12
    t = d["weak_topics"][0]
    assert t["skill_id"] == "2.1" and t["first_try_acc"] == 0.25 and t["struggling_students"] == 1
    reasons = {r["nickname"]: {x["code"] for x in r["reasons"]} for r in d["at_risk"]}
    assert "low_predicted_success" in reasons["А"] and reasons["Б"] == {"inactive"} and "В" not in reasons
    phys = next(s for s in d["subjects"] if s["subject"] == "physics")
    assert phys["attempts"] == 12 and phys["rooms_total"] == 8
    assert "coin" not in str(d).lower() and d["grading"]["enabled"] is False and d["grading"]["rows"] is None
    day = client.get(f"/teacher/classes/{code}/dashboard?period=day", headers=h).json()
    assert len(day["activity_series"]) == 24
    assert client.get(f"/teacher/classes/{code}/dashboard?period=x", headers=h).status_code == 422


def test_grading_disabled_by_default_requires_approval_max_20():
    code, h = setup()
    client.post("/sync", json={"student_code": "local-a", "class_code": code, "nickname": "А",
                               "events": [ev(code, i, time.time() - 100 + i) for i in range(15)]})   # 150 onoo
    g = client.get(f"/teacher/classes/{code}/grading", headers=h).json()
    assert g["enabled"] is False and g["max_weight"] == 20
    url = f"/teacher/classes/{code}/grading"
    assert client.put(url, json={"enabled": True, "weight": 20, "target": 300}, headers=h).status_code == 422   # batlaagui
    assert client.put(url, json={"enabled": True, "weight": 25, "target": 300, "approved": True}, headers=h).status_code == 422
    g = client.put(url, json={"enabled": True, "weight": 20, "target": 300, "approved": True}, headers=h).json()
    assert g["enabled"] and g["approved_at"]
    d = client.get(f"/teacher/classes/{code}/dashboard?period=all", headers=h).json()
    assert d["grading"]["rows"] == [{"student_code": d["grading"]["rows"][0]["student_code"], "nickname": "А", "knowledge": 150, "points": 10.0}]
    g = client.put(url, json={"enabled": False, "weight": 20, "target": 300}, headers=h).json()
    assert g["enabled"] is False and g["approved_at"] is None
    other, oh = setup()
    assert client.get(f"/teacher/classes/{code}/grading", headers=oh).status_code == 401
