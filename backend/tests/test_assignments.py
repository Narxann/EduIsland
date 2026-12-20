"""Daalgavriin sistem (Phase 3). Ugugdul zuvhun :memory: SQLite-d."""
import os
import time

os.environ["SQLITE_PATH"] = ":memory:"
os.environ.pop("SUPABASE_URL", None)

from fastapi.testclient import TestClient  # noqa: E402

from app import assignments as asg  # noqa: E402
from app import llm  # noqa: E402
from app.main import app  # noqa: E402

client = TestClient(app)


def setup_class(n=3):
    c = client.post("/teacher/classes", json={"name": "8В"}).json()
    code, h = c["class_code"], {"Authorization": f"Bearer {c['teacher_token']}"}
    codes = []
    for i in range(n):
        r = client.post("/sync", json={"student_code": "local-x", "class_code": code, "nickname": f"С{i}", "events": []})
        codes.append(r.json()["student_code"])
    return code, h, codes


CUSTOM = {"kind": "custom", "title": "Хурд", "instructions": "Бод", "target_kind": "class",
          "questions": [{"text": "120 км-ийг 2 цагт. Хурд?", "answer": "60 км/ц", "score": 2},
                        {"text": "x + 3 = 7, x = ?", "answer": "4", "score": 1},
                        {"text": "Сонго", "answer": "B", "options": ["A", "B"], "score": 1}]}


def test_answers_match():
    assert asg.answers_match(" 60 КМ/Ц ", "60 км/ц")
    assert asg.answers_match("4.0", "4") and asg.answers_match("1,5", "1.5")
    assert asg.answers_match("1.5", "1.5 м/с")              # negjgui too
    assert not asg.answers_match("1.5 см", "1.5 м/с")
    assert not asg.answers_match("5", "4") and not asg.answers_match("", "4")


def test_custom_flow_draft_publish_submit_review():
    code, h, s = setup_class()
    base = f"/teacher/classes/{code}/assignments"
    a = client.post(base, json=CUSTOM, headers=h).json()
    assert a["status"] == "draft" and a["total_score"] == 4
    # noorog suragchid haragdahgui
    assert client.get("/student/assignments", params={"class_code": code, "student_code": s[0]}).json()["assignments"] == []
    assert client.post(f"{base}/{a['assignment_id']}/publish", json={}, headers=h).status_code == 422   # batlaagui
    assert client.post(f"{base}/{a['assignment_id']}/publish", json={"approved": True}, headers=h).json()["status"] == "published"
    lst = client.get("/student/assignments", params={"class_code": code, "student_code": s[0]}).json()["assignments"]
    assert len(lst) == 1 and "answer" not in str(lst[0]["questions"])        # zuv hariult ilgeehgui
    # avtomat dun: buh zuv
    r = client.post(f"/student/assignments/{a['assignment_id']}/submit", json={"class_code": code, "student_code": s[0], "answers": ["60 км/ц", "4", "B"]}).json()
    assert r == {"status": "graded", "score": 4, "total_score": 4}
    # 1 buruu -> bagsh shalgana
    r = client.post(f"/student/assignments/{a['assignment_id']}/submit", json={"class_code": code, "student_code": s[1], "answers": ["60 km/h", "4", "A"]}).json()
    assert r["status"] == "needs_review" and r["score"] is None
    d = client.get(f"{base}/{a['assignment_id']}", headers=h).json()
    st = {p["student_code"]: p["status"] for p in d["per_student"]}
    assert st == {s[0]: "graded", s[1]: "needs_review", s[2]: "not_submitted"} and d["completion"] == round(2 / 3, 3)
    # bagsh unelne: 60 km/h zuv gej 2 onoo
    rv = client.post(f"{base}/{a['assignment_id']}/submissions/{s[1]}/review", json={"scores": [2, None, 0]}, headers=h)
    assert rv.status_code == 200 and rv.json()["total_score"] == 3 and rv.json()["status"] == "graded"
    assert client.post(f"{base}/{a['assignment_id']}/submissions/{s[1]}/review", json={"scores": [5, None, 0]}, headers=h).status_code == 422
    # unelsnii daraa dahin ilgeehgui
    assert client.post(f"/student/assignments/{a['assignment_id']}/submit", json={"class_code": code, "student_code": s[1], "answers": ["x"]}).status_code == 409
    # board
    b = client.get(f"/teacher/classes/{code}/classroom", headers=h).json()["board"]
    assert b["today_assignment"]["count"] == 1 and b["assignment_completion"]["done"] == 2 and b["assignment_completion"]["total"] == 3


def test_targets_students_and_groups_and_isolation():
    code, h, s = setup_class(4)
    other_code, oh, os_ = setup_class(1)
    base = f"/teacher/classes/{code}/assignments"
    assert client.post(base, json={**CUSTOM, "target_kind": "students", "target_ids": [os_[0]]}, headers=h).status_code == 422
    g = client.post(f"/teacher/classes/{code}/groups", json={"name": "Хүчтэй", "members": [s[2], s[3]]}, headers=h).json()
    a1 = client.post(base, json={**CUSTOM, "target_kind": "students", "target_ids": [s[0]]}, headers=h).json()
    a2 = client.post(base, json={**CUSTOM, "target_kind": "group", "target_ids": [g["group_id"]]}, headers=h).json()
    for a in (a1, a2):
        client.post(f"{base}/{a['assignment_id']}/publish", json={"approved": True}, headers=h)
    see = lambda c: [x["assignment_id"] for x in client.get("/student/assignments", params={"class_code": code, "student_code": c}).json()["assignments"]]
    assert see(s[0]) == [a1["assignment_id"]] and see(s[1]) == [] and see(s[3]) == [a2["assignment_id"]]
    # uur angiin bagsh harj chadahgui, uur angiin suragch ilgeej chadahgui
    assert client.get(f"{base}/{a1['assignment_id']}", headers=oh).status_code == 401
    assert client.get(f"/teacher/classes/{other_code}/assignments/{a1['assignment_id']}", headers=oh).status_code == 404
    assert client.post(f"/student/assignments/{a1['assignment_id']}/submit", json={"class_code": code, "student_code": s[1], "answers": ["1"]}).status_code == 404


def test_game_level_completion_from_sync():
    code, h, s = setup_class(2)
    base = f"/teacher/classes/{code}/assignments"
    assert client.post(base, json={"kind": "game_level", "title": "x", "target_kind": "class", "subject": "physics", "chapter": 9, "room": 1}, headers=h).status_code == 422
    a = client.post(base, json={"kind": "game_level", "title": "Бөмбөгний хурд", "target_kind": "class", "subject": "physics", "chapter": 1, "room": 1, "deadline": time.time() + 86400}, headers=h).json()
    client.post(f"{base}/{a['assignment_id']}/publish", json={"approved": True}, headers=h)
    now = time.time()
    ev = [{"event_id": f"gl-{code}-{i}", "type": "attempt", "subject": "physics", "chapter": 1, "room": 1, "skill_id": "2.1",
           "qid": f"physics-1.1-s{i}", "attempts": 1, "hints_used": 0, "sec": 10, "ts": now + i} for i in range(1, 6)]
    client.post("/sync", json={"student_code": s[0], "class_code": code, "events": ev})                   # s5 = tugsgol
    client.post("/sync", json={"student_code": s[1], "class_code": code, "events": [{**ev[0], "event_id": f"gl-{code}-z1"}]})
    d = client.get(f"{base}/{a['assignment_id']}", headers=h).json()
    st = {p["student_code"]: p["status"] for p in d["per_student"]}
    assert st == {s[0]: "completed", s[1]: "in_progress"}
    assert client.post(f"/student/assignments/{a['assignment_id']}/submit", json={"class_code": code, "student_code": s[0], "answers": []}).status_code == 422


def test_edit_only_draft_and_delete_rules():
    code, h, s = setup_class(1)
    base = f"/teacher/classes/{code}/assignments"
    a = client.post(base, json=CUSTOM, headers=h).json()
    assert client.put(f"{base}/{a['assignment_id']}", json={**CUSTOM, "title": "Шинэ"}, headers=h).json()["title"] == "Шинэ"
    client.post(f"{base}/{a['assignment_id']}/publish", json={"approved": True}, headers=h)
    assert client.put(f"{base}/{a['assignment_id']}", json=CUSTOM, headers=h).status_code == 409
    assert client.delete(f"{base}/{a['assignment_id']}", headers=h).status_code == 409
    assert client.post(f"{base}/{a['assignment_id']}/archive", headers=h).json()["status"] == "archived"
    assert client.get("/student/assignments", params={"class_code": code, "student_code": s[0]}).json()["assignments"] == []
    bad = {**CUSTOM, "questions": [{"text": "q", "answer": "C", "options": ["A", "B"]}]}
    assert client.post(base, json=bad, headers=h).status_code == 422


def test_ai_generate_returns_drafts_only(monkeypatch):
    code, h, _ = setup_class(1)
    seen = {}

    def fake_ask(prompt, max_tokens=400):
        seen["prompt"] = prompt
        return 'Энд: [{"text": "2+2?", "answer": "4", "options": ["3","4"], "score": 1}, {"text": "bad", "answer": "9", "options": ["1","2"]}]'
    monkeypatch.setattr(llm, "ask", fake_ask)
    r = client.post(f"/teacher/classes/{code}/assignments/generate", headers=h,
                    json={"subject": "math", "topic": "Тэгшитгэл", "difficulty": "easy", "count": 2, "question_type": "multiple_choice"})
    assert r.status_code == 200 and r.json()["questions"] == [{"text": "2+2?", "answer": "4", "options": ["3", "4"], "score": 1}]
    assert "С0" not in seen["prompt"]                                   # suragchiin ner LLM ruu ochihgui
    assert client.get(f"/teacher/classes/{code}/assignments", headers=h).json() == []   # hadgalagdaagui

    def down(prompt, max_tokens=400):
        raise llm.LLMUnavailable("GEMINI_API_KEY tohiruulaagui")
    monkeypatch.setattr(llm, "ask", down)
    assert client.post(f"/teacher/classes/{code}/assignments/generate", headers=h,
                       json={"subject": "math", "topic": "x+1", "difficulty": "easy", "count": 1, "question_type": "short_answer"}).status_code == 503


def test_ai_generate_uses_textbook_rag(monkeypatch):
    """RAG: sedevt hamaaraltai suragh bichgiin huudas prompt-d orj, eh surwalj butsaana."""
    code, h, _ = setup_class(1)
    seen = {}

    def fake_ask(prompt, max_tokens=400):
        seen["prompt"] = prompt
        return '[{"text": "Катет 6, 8 бол гипотенуз?", "answer": "10", "score": 1}]'
    monkeypatch.setattr(llm, "ask", fake_ask)
    body = {"subject": "math", "topic": "Пифагорын теорем", "difficulty": "medium", "count": 1, "question_type": "short_answer"}
    r = client.post(f"/teacher/classes/{code}/assignments/generate", headers=h, json=body).json()
    assert 101 in [s["page"] for s in r["sources"]]                    # Matematik VIII, x.101 Pifagoryn teorem
    assert "[х.101]" in seen["prompt"] and "Пифагор" in seen["prompt"]
    # use_rag=False -> suragh bichiggvi (eval-d haritsuulna)
    r2 = client.post(f"/teacher/classes/{code}/assignments/generate", headers=h, json={**body, "use_rag": False}).json()
    assert r2["sources"] == [] and "[х." not in seen["prompt"]
