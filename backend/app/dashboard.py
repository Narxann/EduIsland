"""
Bagshiin dashboard (Phase 4) ba uliraliin dungiin tohirgoo.
  - Buh too synced event-ees: taamag too gargahgui, ugugdul baihgui bol None.
  - Suraltsah hugatsaa = zuvhun tailan (dund oroltsohgui).
  - Medlegiin onoo uliraliin dungiin HAMGIIN IHDEE 20% bolj bolno. Anhnaasaa UNTRAALTTAI,
    bagsh tod batalsny daraa l asna (approved=true).
  - Game Points (coin) dund, dashboard-d ogt oroltsohgui.
  - Ersdeltei suragch: ML zagvar (suuliin 20 oroldlogo, p < 0.5, >= 10 dasgal) + 7 honog idevhgui (umnu ni dasgal hiisen).
"""
import time

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from .classroom import UB_OFFSET, knowledge_points, period_start, split_events, today_start
from .features import make_features

MAX_WEIGHT = 20.0
INACTIVE_DAYS = 7


class GradingIn(BaseModel):
    enabled: bool
    weight: float = Field(ge=0, le=MAX_WEIGHT, description="uliraliin dungiin hed %")
    target: float = Field(gt=0, le=100000, description="buten huvi avahad heregtei medlegiin onoo")
    approved: bool = False


def _ft(a: dict) -> bool:
    return int(a.get("attempts", 1) or 1) == 1 and not a.get("hints_used")


def _bucket_spec(period: str, now: float, first_ts: float | None):
    start = period_start(period, now, first_ts)
    if period == "day":
        return start, 3600, 24
    n = int((today_start(now) - start) // 86400) + 1
    if n > 120:
        return start, 7 * 86400, int((today_start(now) - start) // (7 * 86400)) + 1
    return start, 86400, max(n, 1)


def build_dashboard(cls: dict, students: list[dict], events: list[dict], period: str, now: float,
                    model, grading: dict, assignment_stats: dict) -> dict:
    attempts, helps = split_events(events)
    codes = [s["student_code"] for s in students]
    allh = sorted((a for c in codes for a in attempts.get(c, [])), key=lambda a: a["ts"])
    first = allh[0]["ts"] if allh else None
    p0 = period_start(period, now, first)
    span = now - p0
    prev0 = p0 - max(span, 3600)
    inp = [a for a in allh if a["ts"] >= p0]
    prev = [a for a in allh if prev0 <= a["ts"] < p0]

    def agg(rows):
        n = len(rows)
        return {"attempts": n, "knowledge": sum(knowledge_points(a) for a in rows),
                "first_try_acc": round(sum(1 for a in rows if _ft(a)) / n, 3) if n else None,
                "active_sec": round(sum(float(a.get("sec", 0) or 0) for a in rows)),
                "active_students": len({a["student_code_"] for a in rows})}

    # student_code-iig attempt dotor tavina (split_events hasdag)
    for c in codes:
        for a in attempts.get(c, []):
            a["student_code_"] = c
    cur, before = agg(inp), agg(prev)

    # ---- idevhiin graf ----
    start, step, nb = _bucket_spec(period, now, first)
    series = []
    for i in range(nb):
        b0, b1 = start + i * step, start + (i + 1) * step
        rows = [a for a in inp if b0 <= a["ts"] < b1]
        fmt = "%H:00" if step == 3600 else "%m.%d"
        series.append({"label": time.strftime(fmt, time.gmtime(b0 + UB_OFFSET)), "start_ts": b0, "attempts": len(rows),
                       "active_students": len({a["student_code_"] for a in rows}),
                       "knowledge": sum(knowledge_points(a) for a in rows)})

    # ---- hicheeleer ----
    from .classroom import curriculum_rooms, room_key
    rooms = curriculum_rooms()
    subjects = []
    for sid in sorted({r["subject"] for r in rooms}):
        name = next(r["subject_name"] for r in rooms if r["subject"] == sid)
        total = sum(1 for r in rooms if r["subject"] == sid)
        rows = [a for a in inp if a.get("subject") == sid]
        cov = []
        for c in codes:
            done = {room_key(a) for a in attempts.get(c, []) if a.get("subject") == sid and room_key(a)}
            cov.append(len(done) / total if total else 0)
        subjects.append({"subject": sid, "name": name, "attempts": len(rows),
                         "first_try_acc": round(sum(1 for a in rows if _ft(a)) / len(rows), 3) if rows else None,
                         "knowledge": sum(knowledge_points(a) for a in rows),
                         "avg_room_coverage": round(sum(cov) / len(cov), 3) if cov else None, "rooms_total": total})

    # ---- sul sedev (period dotor, >= 5 oroldlogo) ----
    sk: dict[str, dict] = {}
    for a in inp:
        k = str(a.get("skill_id") or "?")
        d = sk.setdefault(k, {"skill_id": k, "subject": a.get("subject"), "n": 0, "ft": 0, "hints": 0, "students": {}})
        d["n"] += 1
        d["ft"] += 1 if _ft(a) else 0
        d["hints"] += int(a.get("hints_used", 0) or 0)
        st = d["students"].setdefault(a["student_code_"], [0, 0])
        st[0] += 1 if _ft(a) else 0
        st[1] += 1
    topics = []
    for d in sk.values():
        if d["n"] < 5:
            continue
        acc = d["ft"] / d["n"]
        struggling = sum(1 for ft, n in d["students"].values() if n >= 2 and ft / n < 0.6)
        topics.append({"skill_id": d["skill_id"], "subject": d["subject"], "attempts": d["n"],
                       "first_try_acc": round(acc, 3), "hints": d["hints"], "students": len(d["students"]),
                       "struggling_students": struggling})
    topics.sort(key=lambda t: t["first_try_acc"])

    # ---- ersdel (bodit ugugdloos) ----
    names = {s["student_code"]: s.get("nickname") or "" for s in students}
    risk = []
    for c in codes:
        hist = attempts.get(c, [])
        reasons = []
        if len(hist) >= 10:
            last = hist[-20:]
            st0 = len(hist) - len(last)
            rows = [make_features(hist[:st0 + i], a.get("skill_id", ""), a.get("difficulty", 1), a["ts"]) for i, a in enumerate(last)]
            probs = model.predict(rows)
            p20 = sum(probs) / len(probs)
            if p20 < 0.5:
                reasons.append({"code": "low_predicted_success", "value": round(p20, 3)})
        if hist and now - hist[-1]["ts"] > INACTIVE_DAYS * 86400:
            reasons.append({"code": "inactive", "value": round((now - hist[-1]["ts"]) / 86400, 1)})
        open_help = [h for h in helps.get(c, []) if h["ts"] >= today_start(now)]
        if open_help:
            reasons.append({"code": "help_requested_today", "value": len(open_help)})
        if reasons:
            risk.append({"student_code": c, "nickname": names[c], "reasons": reasons, "attempts": len(hist)})

    # ---- dungiin huv ----
    grade_rows = None
    if grading.get("enabled"):
        grade_rows = []
        for c in codes:
            k = sum(knowledge_points(a) for a in attempts.get(c, []))
            ratio = min(1.0, k / grading["target"]) if grading["target"] else 0.0
            grade_rows.append({"student_code": c, "nickname": names[c], "knowledge": k,
                               "points": round(ratio * grading["weight"], 2)})

    for c in codes:
        for a in attempts.get(c, []):
            a.pop("student_code_", None)

    return {
        "class": {k: cls[k] for k in ("class_code", "grade", "name")},
        "period": {"name": period, "start_ts": p0},
        "student_count": len(students),
        "overview": {**cur, "help_requests": sum(1 for c in codes for h in helps.get(c, []) if h["ts"] >= p0),
                     "students_never_active": sum(1 for c in codes if not attempts.get(c))},
        "previous": before,
        "activity_series": series,
        "subjects": subjects,
        "weak_topics": topics[:6],
        "at_risk": risk,
        "at_risk_model": model.name,
        "assignments": assignment_stats,
        "grading": {**grading, "rows": grade_rows},
    }


def make_router(store, teacher_class, model) -> APIRouter:
    r = APIRouter()

    def get_grading(code: str) -> dict:
        rows = store.select("class_settings", {"class_code": code})
        g = rows[0] if rows else {}
        return {"enabled": bool(g.get("grading_enabled", False)), "weight": float(g.get("knowledge_weight") or 0),
                "target": float(g.get("knowledge_target") or 300), "approved_at": g.get("approved_at"),
                "max_weight": MAX_WEIGHT}

    @r.get("/teacher/classes/{class_code}/grading")
    def grading(cls: dict = Depends(teacher_class)):
        return get_grading(cls["class_code"])

    @r.put("/teacher/classes/{class_code}/grading")
    def set_grading(body: GradingIn, cls: dict = Depends(teacher_class)):
        if body.enabled and not body.approved:
            raise HTTPException(422, "Мэдлэгийн оноог дүнд оруулахыг багш тодорхой батлах шаардлагатай (approved=true)")
        if body.enabled and body.weight <= 0:
            raise HTTPException(422, "Жин 0-ээс их, 20%-иас бага байна")
        now = time.time()
        store.upsert("class_settings", {"class_code": cls["class_code"], "grading_enabled": body.enabled,
                                        "knowledge_weight": body.weight, "knowledge_target": body.target,
                                        "approved_at": now if body.enabled else None, "updated_at": now}, "class_code")
        return get_grading(cls["class_code"])

    @r.get("/teacher/classes/{class_code}/dashboard")
    def dashboard(period: str = "week", cls: dict = Depends(teacher_class)):
        if period not in ("day", "week", "month", "all"):
            raise HTTPException(422, "period: day | week | month | all")
        from .assignments import board_assignment_stats
        code = cls["class_code"]
        students = store.class_students(code)
        events = store.class_events(code)
        now = time.time()
        return build_dashboard(cls, students, events, period, now, model, get_grading(code),
                               board_assignment_stats(store, cls, students, events, now))

    return r

