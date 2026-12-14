"""
Bagshiin AI tuslah (Phase 5).
  - Angiin guitsetgeliig tailbarlah, sul taliig ilruuleh, zaah strategi sanal bolgoh, chig handlagyg dugneh,
    7 honogiin / garaar gargah tailan, asuult hariult.
  - Nuutslal: LLM ruu ZUVHUN negtgesen too (angiin dundaj, sedev, hicheel) ochno. Suragchiin ner, kod,
    neg suragchiin muriig ilgeehgui. Buh prompt-iig _assert_no_pii shalgana.
  - AI dun uurchlohgui, daalgavar tarahgui: zuvhun tekst butsaana. Daalgavriin noorog /assignments/generate-eer
    (bagsh batalsny daraa l tarna).
"""
import json
import secrets
import time

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from . import llm
from .dashboard import build_dashboard

PERIOD_MN = {"day": "өнөөдөр", "week": "сүүлийн 7 хоног", "month": "сүүлийн 30 хоног", "all": "бүх хугацаа"}


class ReportIn(BaseModel):
    period: str = Field(default="week", pattern="^(day|week|month|all)$")
    kind: str = Field(default="manual", pattern="^(weekly|manual)$")


class Turn(BaseModel):
    role: str = Field(pattern="^(teacher|assistant)$")
    text: str = Field(max_length=2000)


class AskIn(BaseModel):
    question: str = Field(min_length=2, max_length=1000)
    period: str = Field(default="week", pattern="^(day|week|month|all)$")
    history: list[Turn] = Field(default_factory=list, max_length=6)


def anonymized_stats(d: dict) -> dict:
    """Dashboard-aas LLM ruu ilgeeh NEGTGESEN too. Ner, kod, neg suragchiin mur baihgui."""
    o, p = d["overview"], d["previous"]
    return {
        "hugatsaa": PERIOD_MN[d["period"]["name"]],
        "suragchiin_too": d["student_count"],
        "idevhtei_suragch": o["active_students"],
        "ogt_ehleegui_suragch": o["students_never_active"],
        "dasgal": o["attempts"],
        "ehnii_oroldlogoor_zuv": o["first_try_acc"],
        "nemsen_medlegiin_onoo": o["knowledge"],
        "suraltsah_hugatsaa_min": round(o["active_sec"] / 60),
        "tuslamj_hussen": o["help_requests"],
        "umnuh_ue": None if d["period"]["name"] == "all" else
        {"dasgal": p["attempts"], "ehnii_oroldlogoor_zuv": p["first_try_acc"], "idevhtei_suragch": p["active_students"]},
        "hicheeleer": [{"hicheel": s["name"], "dasgal": s["attempts"], "ehnii_oroldlogoor_zuv": s["first_try_acc"],
                        "uruunii_hamralt": s["avg_room_coverage"]} for s in d["subjects"]],
        "sul_sedvuud": [{"sedev": t["skill_id"], "ehnii_oroldlogoor_zuv": t["first_try_acc"], "dasgal": t["attempts"],
                         "hundreltei_suragchiin_too": t["struggling_students"]} for t in d["weak_topics"]],
        "anhaarah_suragchiin_too": {
            "amjilt_taamaglal_baga": sum(1 for r in d["at_risk"] if any(x["code"] == "low_predicted_success" for x in r["reasons"])),
            "7_honog_idevhgui": sum(1 for r in d["at_risk"] if any(x["code"] == "inactive" for x in r["reasons"])),
            "unuudur_tuslamj_hussen": sum(1 for r in d["at_risk"] if any(x["code"] == "help_requested_today" for x in r["reasons"])),
        },
        "daalgavar": {"idevhtei": d["assignments"]["today_assignment"]["count"],
                      "guitsetgel": d["assignments"]["assignment_completion"]["value"]},
    }


def _assert_no_pii(prompt: str, students: list[dict]) -> None:
    for s in students:
        for v in (s.get("nickname") or "", s["student_code"]):
            if len(v) >= 2 and v in prompt:
                raise RuntimeError("PII prompt-d orson")   # kod aldaa: hezee ch LLM ruu ilgeehgui


def redact(text: str, students: list[dict]) -> str:
    # urt neriig ehleed solino (Тэмүүлэн 2 -> Тэмүүлэн-ees umnu)
    for v in sorted({x for s in students for x in (s.get("nickname") or "", s["student_code"]) if len(x) >= 2}, key=len, reverse=True):
        text = text.replace(v, "[сурагч]")
    return text


def report_prompt(stats: dict) -> str:
    return (
        "Чи Монгол улсын 8-р ангийн багшид туслах сургалтын шинжээч. Доорх ангийн НЭГТГЭСЭН статистикаас "
        "монголоор тайлан бич. Тоог өөрчилж, байхгүй мэдээлэл зохиож болохгүй. Мэдээлэл хангалтгүй бол тэгж хэл. "
        "Сурагчийг нэрлэхгүй (нэр өгөгдөөгүй). Зөвхөн JSON буцаа:\n"
        '{"summary": "2-3 өгүүлбэр ерөнхий дүгнэлт", "strengths": ["..."], "weaknesses": ["..."], '
        '"trends": "өмнөх үетэй харьцуулсан чиг хандлага (өмнөх үе байхгүй бол хоосон)", '
        '"strategies": ["багш энэ долоо хоногт хийж болох тодорхой 2-4 алхам"]}\n\n'
        f"Статистик: {json.dumps(stats, ensure_ascii=False)}\n"
    )


def ask_prompt(stats: dict, question: str, history: list[Turn]) -> str:
    h = "\n".join(f"{'Багш' if t.role == 'teacher' else 'Туслах'}: {t.text}" for t in history)
    return (
        "Чи 8-р ангийн багшид туслах AI. Монголоор, товч (5-8 өгүүлбэр), практик хариул. "
        "Зөвхөн доорх ангийн нэгтгэсэн статистикт тулгуурла. Тоо зохиохгүй. Сурагчийн дүн өөрчлөх, даалгавар "
        "тараах эрх чамд байхгүй: ийм хүсэлт ирвэл багш өөрөө 'Даалгавар' эсвэл 'Хянах самбар' хэсэгт хийхийг зөвлө.\n\n"
        f"Статистик: {json.dumps(stats, ensure_ascii=False)}\n"
        + (f"\nӨмнөх яриа:\n{h}\n" if h else "")
        + f"\nБагшийн асуулт: {question}\n"
    )


def parse_report(text: str) -> dict:
    i, j = text.find("{"), text.rfind("}")
    if i >= 0 and j > i:
        try:
            d = json.loads(text[i:j + 1])
            if isinstance(d, dict):
                lst = lambda k: [str(x) for x in d.get(k, []) if str(x).strip()][:6] if isinstance(d.get(k), list) else []
                return {"summary": str(d.get("summary", "")).strip(), "strengths": lst("strengths"),
                        "weaknesses": lst("weaknesses"), "trends": str(d.get("trends", "") or "").strip(),
                        "strategies": lst("strategies")}
        except ValueError:
            pass
    # JSON bish bol buten tekstiig dugnelt bolgono
    return {"summary": text.strip()[:3000], "strengths": [], "weaknesses": [], "trends": "", "strategies": []}


def make_router(store, teacher_class, model) -> APIRouter:
    r = APIRouter()

    def stats_for(cls: dict, period: str):
        from .assignments import board_assignment_stats
        code = cls["class_code"]
        students = store.class_students(code)
        events = store.class_events(code)
        now = time.time()
        rows = store.select("class_settings", {"class_code": code})
        g = rows[0] if rows else {}
        grading = {"enabled": bool(g.get("grading_enabled", False)), "weight": float(g.get("knowledge_weight") or 0),
                   "target": float(g.get("knowledge_target") or 300), "approved_at": g.get("approved_at"), "max_weight": 20.0}
        d = build_dashboard(cls, students, events, period, now, model, grading,
                            board_assignment_stats(store, cls, students, events, now))
        return d, anonymized_stats(d), students

    @r.post("/teacher/classes/{class_code}/ai/report")
    def make_report(body: ReportIn, cls: dict = Depends(teacher_class)):
        d, stats, students = stats_for(cls, body.period)
        prompt = report_prompt(stats)
        _assert_no_pii(prompt, students)
        try:
            content = parse_report(llm.ask(prompt, max_tokens=1400))
        except llm.LLMUnavailable as e:
            raise HTTPException(503, f"AI одоогоор ажиллахгүй байна: {e}")
        # graf-d heregtei too (bagshid haragdana, LLM ruu ochson stats-aas ilgui)
        charts = {"overview": d["overview"], "previous": d["previous"], "activity_series": d["activity_series"],
                  "subjects": d["subjects"], "weak_topics": d["weak_topics"], "student_count": d["student_count"]}
        row = {"report_id": "R-" + secrets.token_hex(5), "class_code": cls["class_code"], "kind": body.kind,
               "period": body.period, "created_at": time.time(), "stats": charts, "content": content}
        store.insert("ai_reports", row)
        return row

    @r.get("/teacher/classes/{class_code}/ai/reports")
    def list_reports(cls: dict = Depends(teacher_class)):
        rows = store.select("ai_reports", {"class_code": cls["class_code"]}, "created_at", desc=True)
        return [{k: v for k, v in x.items() if k != "stats"} for x in rows[:50]]

    @r.get("/teacher/classes/{class_code}/ai/reports/{report_id}")
    def get_report(report_id: str, cls: dict = Depends(teacher_class)):
        rows = store.select("ai_reports", {"report_id": report_id})
        if not rows or rows[0]["class_code"] != cls["class_code"]:
            raise HTTPException(404, "Тайлан олдсонгүй")
        return rows[0]

    @r.post("/teacher/classes/{class_code}/ai/ask")
    def ask(body: AskIn, cls: dict = Depends(teacher_class)):
        _, stats, students = stats_for(cls, body.period)
        # bagsh asuultdaa suragchiin ner bichsen bol LLM ruu ilgeehees umnu nuuna
        question = redact(body.question, students)
        history = [Turn(role=t.role, text=redact(t.text, students)) for t in body.history]
        prompt = ask_prompt(stats, question, history)
        _assert_no_pii(prompt, students)
        try:
            return {"answer": llm.ask(prompt, max_tokens=700), "period": body.period,
                    "redacted": question != body.question}
        except llm.LLMUnavailable as e:
            raise HTTPException(503, f"AI одоогоор ажиллахгүй байна: {e}")

    return r
