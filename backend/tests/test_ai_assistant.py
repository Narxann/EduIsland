"""AI tuslah (Phase 5). LLM-iig monkeypatch-aar orluulna (sulzeegui). Nuutslal: prompt-d ner, kod ochihgui."""
import json
import os
import time

os.environ["SQLITE_PATH"] = ":memory:"
os.environ.pop("SUPABASE_URL", None)

from fastapi.testclient import TestClient  # noqa: E402

from app import llm  # noqa: E402
from app.main import app  # noqa: E402

client = TestClient(app)


def setup():
    c = client.post("/teacher/classes", json={"name": "8Е"}).json()
    code, h = c["class_code"], {"Authorization": f"Bearer {c['teacher_token']}"}
    now = time.time()
    codes = []
    for n, nick in enumerate(["Тэмүүлэн", "Сараа"]):
        ev = [{"event_id": f"ai-{code}-{n}-{i}", "type": "attempt", "subject": "physics", "chapter": 1, "room": 1,
               "skill_id": "2.1 Жигд хөдөлгөөн", "qid": "q", "attempts": 1 if i % 2 else 2, "hints_used": 0, "sec": 30,
               "ts": now - 3600 + i} for i in range(6)]
        codes.append(client.post("/sync", json={"student_code": "local-x", "class_code": code, "nickname": nick, "events": ev}).json()["student_code"])
    return code, h, codes


def test_report_privacy_and_storage(monkeypatch):
    code, h, codes = setup()
    seen = {}

    def fake(prompt, max_tokens=400):
        seen["p"] = prompt
        return 'Тайлан: {"summary": "Анги дунд зэрэг.", "strengths": ["Идэвх сайн"], "weaknesses": ["Жигд хөдөлгөөн"], "trends": "", "strategies": ["Давтлага", "Бүлгээр ажиллах"]}'
    monkeypatch.setattr(llm, "ask", fake)
    r = client.post(f"/teacher/classes/{code}/ai/report", json={"period": "week", "kind": "weekly"}, headers=h)
    assert r.status_code == 200
    rep = r.json()
    assert rep["content"]["summary"] == "Анги дунд зэрэг." and len(rep["content"]["strategies"]) == 2
    assert rep["stats"]["overview"]["attempts"] == 12 and len(rep["stats"]["activity_series"]) == 7
    p = seen["p"]
    for v in ["Тэмүүлэн", "Сараа", *codes]:
        assert v not in p                                 # ner, kod LLM ruu ochihgui
    assert '"dasgal": 12' in p and "coin" not in p.lower()
    lst = client.get(f"/teacher/classes/{code}/ai/reports", headers=h).json()
    assert len(lst) == 1 and lst[0]["kind"] == "weekly"
    one = client.get(f"/teacher/classes/{code}/ai/reports/{rep['report_id']}", headers=h).json()
    assert one["content"] == rep["content"]
    other = client.post("/teacher/classes", json={"name": "8Ж"}).json()
    oh = {"Authorization": f"Bearer {other['teacher_token']}"}
    assert client.get(f"/teacher/classes/{other['class_code']}/ai/reports/{rep['report_id']}", headers=oh).status_code == 404


def test_report_non_json_fallback(monkeypatch):
    code, h, _ = setup()
    monkeypatch.setattr(llm, "ask", lambda p, max_tokens=400: "Энгийн текст хариулт")
    rep = client.post(f"/teacher/classes/{code}/ai/report", json={"period": "all"}, headers=h).json()
    assert rep["content"]["summary"] == "Энгийн текст хариулт" and rep["content"]["strategies"] == []


def test_ask_redacts_names_and_handles_unavailable(monkeypatch):
    code, h, codes = setup()
    seen = {}

    def fake(prompt, max_tokens=400):
        seen["p"] = prompt
        return "Хариулт"
    monkeypatch.setattr(llm, "ask", fake)
    r = client.post(f"/teacher/classes/{code}/ai/ask", headers=h, json={
        "question": "Тэмүүлэн яагаад сул байна вэ?", "history": [{"role": "teacher", "text": f"{codes[1]} ямар вэ"}]}).json()
    assert r["answer"] == "Хариулт" and r["redacted"] is True
    assert "Тэмүүлэн" not in seen["p"] and codes[1] not in seen["p"] and "[сурагч] яагаад" in seen["p"]

    def down(prompt, max_tokens=400):
        raise llm.LLMUnavailable("GEMINI_API_KEY tohiruulaagui")
    monkeypatch.setattr(llm, "ask", down)
    assert client.post(f"/teacher/classes/{code}/ai/ask", headers=h, json={"question": "Сайн уу"}).status_code == 503
    assert client.post(f"/teacher/classes/{code}/ai/report", headers=h, json={}).status_code == 503
    assert client.get(f"/teacher/classes/{code}/ai/reports", headers=h).json() == []      # amjiltgui tailan hadgalagdahgui
