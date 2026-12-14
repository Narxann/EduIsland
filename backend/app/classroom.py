"""
Bagshiin virtual angi (Teacher Web v2)-d zoriulsan tootsoolol.
Ene heseg zuvhun synced event, presence (heartbeat)-ees tootsoolno. Taamag too gargahgui:
ugugdul baihgui bol None butsaana, UI "medeelel alga" gej haruulna.

Tusdaa oilgoltuud (holihgui):
  - knowledge_score: togloomiin duremeer (10 / 5 / 3) attempt event-ees tootsoolno
  - today_active_sec: unuudur dasgal deer zartsuulsan hugatsaa (attempt.sec)
  - presence: heartbeat-ees (online / offline / unknown)
  - Game Points (coin) ene API-d ogt orohgui
"""
import json
import os
import time
from datetime import datetime
from pathlib import Path

ONLINE_WINDOW_SEC = 90          # suuliin heartbeat-ees hoish ene hugatsaand online
UB_OFFSET = 8 * 3600            # Ulaanbaatar UTC+8

_CONTENT_DIR = Path(os.getenv("CONTENT_DIR", Path(__file__).resolve().parents[2] / "game" / "content"))


def _load_curriculum() -> dict | None:
    """game/content/islands.json-iig unshina (zuvhun unshina, togloomiig uurchlohgui)."""
    try:
        return json.loads((_CONTENT_DIR / "islands.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None


CURRICULUM = _load_curriculum()


def curriculum_rooms() -> list[dict]:
    """[{subject, subject_name, chapter, chapter_name, room}] - hicheeliin buh dasgal (uruu)."""
    if not CURRICULUM:
        return []
    out = []
    for isl in CURRICULUM.get("islands", []):
        for ch in isl.get("chapters", []):
            for i, _ in enumerate(ch.get("rooms", []), start=1):
                out.append({"subject": isl["id"], "subject_name": isl.get("name", isl["id"]),
                            "chapter": ch["id"], "chapter_name": ch.get("name", ""), "room": i})
    return out


def to_ts(v) -> float | None:
    """SQLite (unix sekund) ba Supabase (ISO timestamptz) hoyuuland ajillana."""
    if v is None:
        return None
    if isinstance(v, (int, float)):
        return float(v)
    try:
        return datetime.fromisoformat(str(v).replace("Z", "+00:00")).timestamp()
    except ValueError:
        return None


def today_start(now: float) -> float:
    return now - (now + UB_OFFSET) % 86400


def knowledge_points(a: dict) -> int:
    """GameState.add_question_result-tai ijil: anh udaa zuv 10, daraa ni 5, zuvluguu avsan bol 3."""
    if int(a.get("hints_used", 0) or 0) > 0:
        return 3
    return 10 if int(a.get("attempts", 1) or 1) == 1 else 5


def room_key(a: dict):
    if a.get("subject") is None or a.get("chapter") is None or a.get("room") is None:
        return None
    try:
        return (str(a["subject"]), int(a["chapter"]), int(a["room"]))
    except (TypeError, ValueError):
        return None


def presence_by_student(rows: list[dict], now: float) -> dict[str, dict]:
    """Suragch burin suuliin session. online = heartbeat shine + session duusaagui."""
    out: dict[str, dict] = {}
    for r in rows:
        code = r["student_code"]
        hb = float(r["last_heartbeat"])
        if code not in out or hb > out[code]["last_heartbeat"]:
            ended = r.get("ended_at")
            out[code] = {
                "status": "online" if ended is None and now - hb <= ONLINE_WINDOW_SEC else "offline",
                "last_heartbeat": hb,
                "session_started_at": float(r["started_at"]),
            }
    return out


def split_events(events: list[dict]):
    attempts: dict[str, list[dict]] = {}
    helps: dict[str, list[dict]] = {}
    for e in events:
        item = {**e["payload"], "ts": float(e["ts"]), "event_id": e["event_id"]}
        (attempts if e["type"] == "attempt" else helps).setdefault(e["student_code"], []).append(item)
    for d in (attempts, helps):
        for v in d.values():
            v.sort(key=lambda a: a["ts"])
    return attempts, helps


def build_classroom(cls: dict, students: list[dict], events: list[dict],
                    presence_rows: list[dict], now: float | None = None) -> dict:
    now = now or time.time()
    t0 = today_start(now)
    rooms_total = len(curriculum_rooms()) or None
    attempts, helps = split_events(events)
    pres = presence_by_student(presence_rows, now)
    presence_supported = len(presence_rows) > 0

    # burtgeliin daraalal: created_at-aar, tegsh bol kodoor (togtvortoi)
    ordered = sorted(students, key=lambda s: (to_ts(s.get("created_at")) or 0, s["student_code"]))
    out = []
    for i, s in enumerate(ordered):
        code = s["student_code"]
        hist = attempts.get(code, [])
        rooms = {k for k in (room_key(a) for a in hist) if k}
        p = pres.get(code)
        av = s.get("avatar")
        if isinstance(av, str):
            try:
                av = json.loads(av)
            except ValueError:
                av = None
        out.append({
            "student_code": code,
            "nickname": s.get("nickname") or "",
            "avatar": av,
            "order": i + 1,
            "joined_at": to_ts(s.get("created_at")),
            "presence": p or {"status": "unknown", "last_heartbeat": None, "session_started_at": None},
            "today_active_sec": round(sum(float(a.get("sec", 0) or 0) for a in hist if a["ts"] >= t0)),
            "knowledge_score": sum(knowledge_points(a) for a in hist),
            "attempts": len(hist),
            "progress": {"rooms_practiced": len(rooms), "rooms_total": rooms_total},
            "open_help_requests": len([h for h in helps.get(code, []) if h["ts"] >= t0]),
            "last_event_ts": max([a["ts"] for a in hist] + [h["ts"] for h in helps.get(code, [])], default=None),
        })

    n = len(out)
    online = sum(1 for s in out if s["presence"]["status"] == "online")
    return {
        "class": {k: cls[k] for k in ("class_code", "grade", "name")},
        "server_time": now,
        "presence_supported": presence_supported,
        "online_window_sec": ONLINE_WINDOW_SEC,
        "students": out,
        "board": {
            # Daalgavriin sistem (Phase 3) hiigdeegui: backend-d husnegt baihgui
            "today_assignment": {"available": False, "reason": "assignments_not_implemented"},
            "assignment_completion": {"available": False, "reason": "assignments_not_implemented"},
            "class_avg_knowledge": round(sum(s["knowledge_score"] for s in out) / n, 1) if n else None,
            "active_students": online if presence_supported else None,
            "student_count": n,
        },
        "last_event_ts": max((float(e["ts"]) for e in events), default=None),
    }


ACTIVITY_LABEL = {"attempt": "exercise_completed", "help": "teacher_help_requested"}


def build_student_detail(student: dict, events: list[dict], presence_rows: list[dict],
                         now: float | None = None) -> dict:
    now = now or time.time()
    t0 = today_start(now)
    code = student["student_code"]
    attempts, helps = split_events([e for e in events if e["student_code"] == code])
    hist = attempts.get(code, [])
    hl = helps.get(code, [])
    pres = presence_by_student([r for r in presence_rows if r["student_code"] == code], now).get(code)

    # medlegiin onoo udur bureer (UB tsagaar), hurimtlagdsan
    daily: dict[str, int] = {}
    for a in hist:
        day = time.strftime("%Y-%m-%d", time.gmtime(a["ts"] + UB_OFFSET))
        daily[day] = daily.get(day, 0) + knowledge_points(a)
    series, acc = [], 0
    for day in sorted(daily):
        acc += daily[day]
        series.append({"date": day, "gained": daily[day], "total": acc})

    # hicheel / buleg / dasgal
    rooms = curriculum_rooms()
    stat: dict[tuple, dict] = {}
    for a in hist:
        k = room_key(a)
        if not k:
            continue
        d = stat.setdefault(k, {"attempts": 0, "first_try": 0, "hints": 0, "sec": 0.0, "last_ts": 0.0, "knowledge": 0})
        d["attempts"] += 1
        d["first_try"] += 1 if int(a.get("attempts", 1) or 1) == 1 and not a.get("hints_used") else 0
        d["hints"] += int(a.get("hints_used", 0) or 0)
        d["sec"] += float(a.get("sec", 0) or 0)
        d["last_ts"] = max(d["last_ts"], a["ts"])
        d["knowledge"] += knowledge_points(a)
    subjects: dict[str, dict] = {}
    for r in rooms:
        sub = subjects.setdefault(r["subject"], {"subject": r["subject"], "name": r["subject_name"],
                                                 "chapters": {}, "rooms_total": 0, "rooms_practiced": 0,
                                                 "knowledge": 0, "attempts": 0})
        ch = sub["chapters"].setdefault(r["chapter"], {"chapter": r["chapter"], "name": r["chapter_name"], "rooms": []})
        st = stat.get((r["subject"], r["chapter"], r["room"]))
        ch["rooms"].append({"room": r["room"], "practiced": st is not None,
                            **({"attempts": st["attempts"], "first_try_acc": round(st["first_try"] / st["attempts"], 3),
                                "hints": st["hints"], "sec": round(st["sec"]), "last_ts": st["last_ts"],
                                "knowledge": st["knowledge"]} if st else {})})
        sub["rooms_total"] += 1
        if st:
            sub["rooms_practiced"] += 1
            sub["knowledge"] += st["knowledge"]
            sub["attempts"] += st["attempts"]
    subj_list = []
    for sub in subjects.values():
        sub["chapters"] = list(sub["chapters"].values())
        subj_list.append(sub)

    # sul tal: skill_id bureer, anh udaa zuv hariultyn huv
    skills: dict[str, dict] = {}
    for a in hist:
        sid = str(a.get("skill_id", "?"))
        d = skills.setdefault(sid, {"skill_id": sid, "subject": a.get("subject"), "n": 0, "first_try": 0,
                                    "hints": 0, "extra_attempts": 0, "items": []})
        d["n"] += 1
        ft = int(a.get("attempts", 1) or 1) == 1 and not a.get("hints_used")
        d["first_try"] += 1 if ft else 0
        d["hints"] += int(a.get("hints_used", 0) or 0)
        d["extra_attempts"] += max(int(a.get("attempts", 1) or 1) - 1, 0)
        d["items"].append({"qid": a.get("qid"), "ts": a["ts"], "attempts": int(a.get("attempts", 1) or 1),
                           "hints_used": int(a.get("hints_used", 0) or 0), "sec": a.get("sec"),
                           "chapter": a.get("chapter"), "room": a.get("room")})
    weak = []
    for d in skills.values():
        d["first_try_acc"] = round(d["first_try"] / d["n"], 3)
        d["items"] = [i for i in d["items"] if i["attempts"] > 1 or i["hints_used"] > 0][-20:]
        if d["first_try_acc"] < 0.6 and d["n"] >= 2:
            weak.append(d)
    weak.sort(key=lambda d: d["first_try_acc"])

    activity = [{"type": ACTIVITY_LABEL["attempt"], "ts": a["ts"], "subject": a.get("subject"),
                 "chapter": a.get("chapter"), "room": a.get("room"), "attempts": a.get("attempts"),
                 "hints_used": a.get("hints_used"), "qid": a.get("qid")} for a in hist]
    activity += [{"type": ACTIVITY_LABEL["help"], "ts": h["ts"], "subject": h.get("subject"),
                  "chapter": h.get("chapter"), "room": h.get("room"), "qid": h.get("qid")} for h in hl]
    activity.sort(key=lambda x: x["ts"], reverse=True)

    n = len(hist)
    av = student.get("avatar")
    if isinstance(av, str):
        try:
            av = json.loads(av)
        except ValueError:
            av = None
    return {
        "student_code": code,
        "nickname": student.get("nickname") or "",
        "avatar": av,
        "joined_at": to_ts(student.get("created_at")),
        "presence": pres or {"status": "unknown", "last_heartbeat": None, "session_started_at": None},
        "overview": {
            "knowledge_score": sum(knowledge_points(a) for a in hist),
            "attempts": n,
            "first_try_acc": round(sum(1 for a in hist if int(a.get("attempts", 1) or 1) == 1
                                       and not a.get("hints_used")) / n, 3) if n else None,
            "today_active_sec": round(sum(float(a.get("sec", 0) or 0) for a in hist if a["ts"] >= t0)),
            "total_active_sec": round(sum(float(a.get("sec", 0) or 0) for a in hist)),
            "first_activity_ts": hist[0]["ts"] if hist else None,
            "last_activity_ts": max([a["ts"] for a in hist] + [h["ts"] for h in hl], default=None),
            "help_requests_today": len([h for h in hl if h["ts"] >= t0]),
            "help_requests_total": len(hl),
            "last_location": {k: hist[-1].get(k) for k in ("subject", "chapter", "room")} if hist else None,
        },
        "knowledge_series": series,
        "subjects": subj_list,
        "weak_skills": weak,
        # Togloom zuvhun zuv hariulsan uyed event ilgeedeg: buruu hariultyn tekst serverd irdeggui
        "wrong_answer_detail_available": False,
        "activity": activity[:200],
    }
