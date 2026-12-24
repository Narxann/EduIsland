"""Eeljit hicheeliin tuluvluguu: katalog, AI garalt shalgah, Word file. Gemini ruu handahgui."""
import io
import json
import os

os.environ["SQLITE_PATH"] = ":memory:"
os.environ.pop("SUPABASE_URL", None)

from fastapi.testclient import TestClient  # noqa: E402

from app import lesson_plan as lp  # noqa: E402
from app import llm  # noqa: E402
from app.main import app  # noqa: E402

client = TestClient(app)


def setup_class():
    c = client.post("/teacher/classes", json={"name": "8В"}).json()
    return c["class_code"], {"Authorization": f"Bearer {c['teacher_token']}"}


def pyth_lesson():
    cat = lp.public_catalog("math")
    for u in cat["units"]:
        for l in u["lessons"]:
            if l["code"] == "8.6г":
                return u, l
    raise AssertionError("8.6г olddoggui")


FAKE = {
    "topic": "Пифагорын теорем",
    "goal": "Пифагорын теоремыг мэдэж, хэрэглэнэ",
    "method": "5-6 баг",
    "materials": "Шугам, цаас",
    "stages": [
        {"name": "Эхлэл", "minutes": 10, "teacher": "ҮА-1: Олсоор 3-4-5 гурвалжин", "student": "Ярилцана", "notes": ""},
        {"name": "Үндсэн", "minutes": 25, "teacher": "ҮА-2: Квадратуудын талбай", "student": "Хэмжинэ", "notes": "СБ х.78"},
        {"name": "Төгсгөл", "minutes": 10, "teacher": "Дүгнэнэ", "student": "Хариулна", "notes": ""},
    ],
    "tasks": {
        "knowledge": [{"text": "a=3, b=4 бол c=?", "answer": "5", "source": "СБ х.78 №1"}],
        "application": [{"text": "Шат 5 м...", "answer": "4 м", "source": "СБ х.999"}],
        "thinking": [],
    },
    "independent": "СБ х.80 №1-5",
    "homework": "СБ х.80 №6-8",
    "criteria": ["Пифагорын теоремыг хэрэглэж чаддаг"],
}


def test_catalog():
    code, h = setup_class()
    r = client.get(f"/teacher/classes/{code}/lesson-plans/catalog", headers=h)
    assert r.status_code == 200
    d = r.json()
    assert sum(u["hours"] for u in d["units"]) == 132          # surguuliin jiliin tuluvlult
    _, l = pyth_lesson()
    assert 78 in l["textbook_pages"]
    assert client.get(f"/teacher/classes/{code}/lesson-plans/catalog").status_code == 401   # nevtrelgui


def test_generate_fixes_minutes_and_sources(monkeypatch):
    code, h = setup_class()
    _, l = pyth_lesson()
    seen = {}

    def fake(prompt, max_tokens=400, json_mode=False):
        seen["prompt"] = prompt
        return json.dumps(FAKE, ensure_ascii=False)

    monkeypatch.setattr(llm, "ask", fake)
    r = client.post(f"/teacher/classes/{code}/lesson-plans/generate", json={"lesson_id": l["id"], "minutes": 40}, headers=h)
    assert r.status_code == 200, r.text
    d = r.json()
    p = d["plan"]
    assert sum(s["minutes"] for s in p["stages"]) == 40           # 45 -> 40 bolgoj zasna
    assert p["code"] == "8.6г" and len(p["stages"]) == 3
    srcs = {t["source"] for t in p["tasks"]["application"]}
    assert srcs == {"AI (хуудсыг шалгана уу)"}                   # baihgvi huudas
    assert any("Сэтгэн бодох" in w for w in d["warnings"])
    assert "Пифагор" in seen["prompt"] and "8.6г" in seen["prompt"]
    # 80 min-d ch ajillana
    r = client.post(f"/teacher/classes/{code}/lesson-plans/generate", json={"lesson_id": l["id"], "minutes": 80}, headers=h)
    assert sum(s["minutes"] for s in r.json()["plan"]["stages"]) == 80
    assert client.post(f"/teacher/classes/{code}/lesson-plans/generate", json={"lesson_id": l["id"], "minutes": 45}, headers=h).status_code == 422


def test_generate_llm_down(monkeypatch):
    code, h = setup_class()
    _, l = pyth_lesson()

    def down(*a, **k):
        raise llm.LLMUnavailable("test")

    monkeypatch.setattr(llm, "ask", down)
    r = client.post(f"/teacher/classes/{code}/lesson-plans/generate", json={"lesson_id": l["id"]}, headers=h)
    assert r.status_code == 503


def test_docx(monkeypatch):
    from docx import Document

    code, h = setup_class()
    _, l = pyth_lesson()
    monkeypatch.setattr(llm, "ask", lambda *a, **k: json.dumps(FAKE, ensure_ascii=False))
    plan = client.post(f"/teacher/classes/{code}/lesson-plans/generate", json={"lesson_id": l["id"]}, headers=h).json()["plan"]
    plan["topic"] = "Багш зассан сэдэв"
    r = client.post(f"/teacher/classes/{code}/lesson-plans/docx", json={"plan": plan, "approver": "Э.Батчимэг"}, headers=h)
    assert r.status_code == 200 and r.headers["content-type"].startswith("application/vnd.openxmlformats")
    doc = Document(io.BytesIO(r.content))
    text = "\n".join(p.text for p in doc.paragraphs)
    assert "БАТЛАВ" in text and "Багш зассан сэдэв" in text and "Э.Батчимэг" in text
    assert len(doc.tables) == 2 and "Төлөвлөлт" in doc.tables[0].rows[0].cells[0].text


def test_saved_plans_per_owner(monkeypatch):
    code, h = setup_class()
    code2, h2 = setup_class()
    _, l = pyth_lesson()
    monkeypatch.setattr(llm, "ask", lambda *a, **k: json.dumps(FAKE, ensure_ascii=False))
    plan = client.post(f"/teacher/classes/{code}/lesson-plans/generate", json={"lesson_id": l["id"]}, headers=h).json()["plan"]
    base = f"/teacher/classes/{code}/lesson-plans/saved"
    assert client.get(f"{base}/{l['id']}", headers=h).status_code == 404
    plan["topic"] = "Миний засвар"
    assert client.put(f"{base}/{l['id']}", json={"plan": plan}, headers=h).json()["ok"]
    assert client.get(f"{base}/{l['id']}", headers=h).json()["plan"]["topic"] == "Миний засвар"
    assert [x["lesson_id"] for x in client.get(base, headers=h).json()] == [l["id"]]
    # uur angiin tulhuur harahgvi
    assert client.get(f"/teacher/classes/{code2}/lesson-plans/saved/{l['id']}", headers=h2).status_code == 404
    assert client.put(f"{base}/xx-99", json={"plan": plan}, headers=h).status_code == 404
    client.delete(f"{base}/{l['id']}", headers=h)
    assert client.get(base, headers=h).json() == []


def test_template_without_ai(monkeypatch):
    # AI-gvi zagvar: Gemini duudagdah yostoi bish
    def boom(*a, **k):
        raise AssertionError("AI duudagdsan")
    monkeypatch.setattr(llm, "ask", boom)
    code, h = setup_class()
    u, l = pyth_lesson()
    r = client.post(f"/teacher/classes/{code}/lesson-plans/template",
                    json={"lesson_id": l["id"], "minutes": 80, "methods": ["Багаар ажиллах", "Миний арга"]}, headers=h)
    assert r.status_code == 200, r.text
    p = r.json()["plan"]
    assert sum(s["minutes"] for s in p["stages"]) == 80
    assert p["method"] == "Багаар ажиллах, Миний арга"
    assert p["code"] == "8.6г" and p["unit"] == u["name"]
    assert all(p["tasks"][k] for k in ("knowledge", "application", "thinking"))
    assert p["stages"][1]["teacher"].startswith("ҮА-")
    assert client.post(f"/teacher/classes/{code}/lesson-plans/template", json={"lesson_id": l["id"], "minutes": 45},
                       headers=h).status_code == 422


def test_methods_suggest():
    code, h = setup_class()
    _, l = pyth_lesson()
    r = client.get(f"/teacher/classes/{code}/lesson-plans/methods", params={"lesson_id": l["id"]}, headers=h).json()
    assert 3 <= len(r["suggested"]) <= 5 and set(r["suggested"]) <= set(r["all"])
    assert lp.suggest_methods("Рационал тоог тоон шулуун дээр тэмдэглэх, жиших")[0] in ("Хосоор ажиллах", "Самбарт бодуулах")


def test_objective_items():
    assert lp._objective_items("Рационал тоог тоон шулуун дээр тэмдэглэх, жиших (CБ 6 )") == [
        "Рационал тоог тоон шулуун дээр тэмдэглэх", "Рационал тоог тоон шулуун дээр жиших"]
    assert lp._objective_items("Төгсгөлгүй, үет аравтын бутархайг энгийн бутархайд шилжүүлэх") == [
        "Төгсгөлгүй, үет аравтын бутархайг энгийн бутархайд шилжүүлэх"]


def test_docx_batch():
    from docx import Document
    code, h = setup_class()
    cat = lp.public_catalog("math")
    ids = [l["id"] for l in cat["units"][1]["lessons"][:3]]
    base = f"/teacher/classes/{code}/lesson-plans"
    for lid in ids[:2]:
        p = client.post(f"{base}/template", json={"lesson_id": lid}, headers=h).json()["plan"]
        assert client.put(f"{base}/saved/{lid}", json={"plan": p}, headers=h).status_code == 200
    # 3 dahi hicheel hadgalagdaagvi -> algasna
    r = client.post(f"{base}/docx-batch", json={"lesson_ids": ids, "teacher": "Туяа"}, headers=h)
    assert r.status_code == 200, r.text
    assert r.headers["x-lesson-count"] == "2"
    doc = Document(io.BytesIO(r.content))
    heads = [p.text for p in doc.paragraphs if p.text.startswith("Ээлжит хичээлийн хөтөлбөр")]
    assert len(heads) == 2
    assert client.post(f"{base}/docx-batch", json={"lesson_ids": [ids[2]]}, headers=h).status_code == 404
