import os
import time

os.environ["SQLITE_PATH"] = ":memory:"
os.environ.pop("SUPABASE_URL", None)

from fastapi.testclient import TestClient  # noqa: E402

from app.features import FEATURES, make_features  # noqa: E402
from app.main import app  # noqa: E402

client = TestClient(app)


def test_health():
    r = client.get("/health")
    assert r.status_code == 200 and r.json()["ok"]


def test_features_no_history():
    row = make_features([], "1.2", 1, time.time())
    f = dict(zip(FEATURES, row))
    assert f["u_n"] == 0 and f["u_acc"] == 0.5 and f["s_last3"] == 0.5 and f["s_att_mean"] == 1.0


def test_features_history():
    t = 1_000_000.0
    hist = [
        {"skill_id": "1.2", "correct": True, "attempts": 1, "hints_used": 0, "sec": 20, "ts": t},
        {"skill_id": "1.2", "correct": True, "attempts": 4, "hints_used": 1, "sec": 80, "ts": t + 60},
        {"skill_id": "4.3", "correct": True, "attempts": 1, "hints_used": 0, "sec": 30, "ts": t + 120},
    ]
    f = dict(zip(FEATURES, make_features(hist, "1.2", 0, t + 180)))
    assert abs(f["s_acc"] - (1 + 1) / (2 + 2)) < 1e-9      # 1 anh udaa zuv / 2 oroldlogo
    assert f["s_last3"] == 0.5 and f["s_hint_rate"] == 0.5 and f["s_att_mean"] == 2.5


def test_predict():
    r = client.post("/predict", json={"skill_id": "1.2", "difficulty": 1, "history": []})
    assert r.status_code == 200 and 0 <= r.json()["p_correct"] <= 1


def test_full_flow():
    c = client.post("/teacher/classes", json={"name": "8А"}).json()
    code, token = c["class_code"], c["teacher_token"]

    t = time.time() - 7200
    events = [{"event_id": f"e{i}", "type": "attempt", "skill_id": "1.2" if i % 2 else "6.4",
               "difficulty": 1, "correct": True, "attempts": 1 if i % 3 else 3,
               "hints_used": 0 if i % 3 else 1, "sec": 30, "ts": t + i * 60} for i in range(12)]
    events.append({"event_id": "h1", "type": "help", "subject": "math", "level": 1, "qid": "math-1.2-003", "ts": t})
    av = {"skin": 1, "hair": 2, "hair_col": 0, "shirt": "#c2378a", "wear": {"face": "glasses"}, "hack": "x"}
    r = client.post("/sync", json={"student_code": "local-1", "class_code": code, "nickname": "Од", "avatar": av, "events": events})
    assert r.status_code == 200
    body = r.json()
    assert len(body["accepted"]) == 13 and body["student_code"].startswith("S-")

    # dahin ilgeehed davhardahgui
    client.post("/sync", json={"student_code": body["student_code"], "class_code": code, "events": events})

    assert client.get(f"/teacher/classes/{code}/summary").status_code == 401
    s = client.get(f"/teacher/classes/{code}/summary", headers={"Authorization": f"Bearer {token}"}).json()
    st = s["students"][0]
    assert st["attempts"] == 12 and st["activity"] == "red" and len(st["help_requests"]) == 1
    assert st["ml_group"] in ("red", "yellow", "green")
    assert st["total_sec"] == 12 * 30 and st["last_active"] is not None
    assert st["avatar"]["wear"]["face"] == "glasses" and "hack" not in st["avatar"]   # zuvhun medegdsen talbar
    names = [t["skill_id"] for t in s["weak_topics"]] + [t["skill_id"] for t in s["strong_topics"]]
    assert len(names) == 2 and len(set(names)) == 2   # neg sedev hoyuland ni orohgui


def test_sync_unknown_class():
    r = client.post("/sync", json={"student_code": "local-2", "class_code": "XX-0000", "events": []})
    assert r.status_code == 404

def test_student_ml_clustering():
    payload = {
        "total_questions": 14,
        "accuracy": 0.65,
        "avg_time": 45.0,
        "avg_attempts": 1.5,
        "hint_rate": 0.1,
        "avg_hints": 0.3,
    }
    r = client.post("/student/ml", json=payload)
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["status"] == "success"
    assert isinstance(body["cluster_id"], int)
    assert isinstance(body["cluster_name"], str) and body["cluster_name"]



def test_student_ml_validation_and_missing_model(monkeypatch):
    from app import student_clustering as sc

    bad = {"total_questions": 14, "accuracy": 1.5, "avg_time": 45, "avg_attempts": 1.5, "hint_rate": 0.1, "avg_hints": 0.3}
    assert client.post("/student/ml", json=bad).status_code == 422          # accuracy 0-1
    ok = {**bad, "accuracy": 0.65}
    assert client.post("/student/ml", json=ok).json()["cluster_name_mn"]

    def boom():
        raise sc.ModelUnavailable("test")

    monkeypatch.setattr(sc, "_model", boom)
    assert client.post("/student/ml", json=ok).status_code == 503         # server unahgvi
