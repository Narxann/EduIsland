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


PERIODS = ("day", "week", "month", "all")


def _day(ts: float) -> str:
    return time.strftime("%Y-%m-%d", time.gmtime(ts + UB_OFFSET))


def _first_try(a: dict) -> bool:
    return int(a.get("attempts", 1) or 1) == 1 and not a.get("hints_used")


def period_start(period: str, now: float, first_ts: float | None) -> float:
    t0 = today_start(now)
    if period == "day":
        return t0
    if period == "week":
        return t0 - 6 * 86400
    if period == "month":
        return t0 - 29 * 86400
    return today_start(first_ts) if first_ts else t0


def knowledge_buckets(hist: list[dict], period: str, now: float) -> list[dict]:
    """Medlegiin onoo: hugatsaanii bucket bureer olson onoo + niit (hurimtlagdsan, umnuh onootoi)."""
    first = hist[0]["ts"] if hist else None
    start = period_start(period, now, first)
    step = 3600 if period == "day" else 86400
    n = 24 if period == "day" else max(1, int((today_start(now) - start) // 86400) + 1)
    if n > 400:   # het urt bol 7 honogoor
        step, n = 7 * 86400, int((today_start(now) - start) // (7 * 86400)) + 1
    base = sum(knowledge_points(a) for a in hist if a["ts"] < start)
    out, total = [], base
    for i in range(n):
        b0, b1 = start + i * step, start + (i + 1) * step
        gained = sum(knowledge_points(a) for a in hist if b0 <= a["ts"] < b1)
        total += gained
        label = time.strftime("%H:00" if step == 3600 else "%m.%d", time.gmtime(b0 + UB_OFFSET))
        out.append({"label": label, "start_ts": b0, "gained": gained, "total": total})
    return out


def build_student_detail(student: dict, events: list[dict], presence_rows: list[dict],
                         now: float | None = None, period: str = "all") -> dict:
    from .content import FINAL_QID, ROOMS, question_info

    now = now or time.time()
    period = period if period in PERIODS else "all"
    t0 = today_start(now)
    code = student["student_code"]
    attempts, helps = split_events([e for e in events if e["student_code"] == code])
    hist = attempts.get(code, [])
    hl = helps.get(code, [])
    pres = presence_by_student([r for r in presence_rows if r["student_code"] == code], now).get(code)
    p0 = period_start(period, now, hist[0]["ts"] if hist else None)
    in_p = [a for a in hist if a["ts"] >= p0]

    # ---- hicheel / buleg / dasgal (uruu) ----
    stat: dict[tuple, dict] = {}
    for a in hist:
        k = room_key(a)
        if not k:
            continue
        d = stat.setdefault(k, {"attempts": 0, "first_try": 0, "hints": 0, "sec": 0.0, "last_ts": 0.0,
                                "knowledge": 0, "completed": False, "skills": set()})
        d["attempts"] += 1
        d["first_try"] += 1 if _first_try(a) else 0
        d["hints"] += int(a.get("hints_used", 0) or 0)
        d["sec"] += float(a.get("sec", 0) or 0)
        d["last_ts"] = max(d["last_ts"], a["ts"])
        d["knowledge"] += knowledge_points(a)
        d["completed"] = d["completed"] or (a.get("qid") is not None and FINAL_QID.get(k) == a.get("qid"))
    subjects: dict[str, dict] = {}
    for r in curriculum_rooms():
        key = (r["subject"], r["chapter"], r["room"])
        info = ROOMS.get(key, {})
        sub = subjects.setdefault(r["subject"], {"subject": r["subject"], "name": r["subject_name"], "chapters": {},
                                                 "rooms_total": 0, "rooms_practiced": 0, "rooms_completed": 0,
                                                 "knowledge": 0, "attempts": 0, "knowledge_in_period": 0,
                                                 "attempts_in_period": 0, "first_try_acc": None, "recent": []})
        ch = sub["chapters"].setdefault(r["chapter"], {"chapter": r["chapter"], "name": r["chapter_name"], "rooms": []})
        st = stat.get(key)
        ch["rooms"].append({
            "room": r["room"], "title": info.get("title") or None, "topic": info.get("topic") or None,
            "practiced": st is not None, "completed": bool(st and st["completed"]),
            "completion_known": key in FINAL_QID,
            **({"attempts": st["attempts"], "first_try_acc": round(st["first_try"] / st["attempts"], 3),
                "hints": st["hints"], "sec": round(st["sec"]), "last_ts": st["last_ts"],
                "knowledge": st["knowledge"]} if st else {}),
        })
        sub["rooms_total"] += 1
        if st:
            sub["rooms_practiced"] += 1
            sub["rooms_completed"] += 1 if st["completed"] else 0
            sub["knowledge"] += st["knowledge"]
            sub["attempts"] += st["attempts"]
    for sid, sub in subjects.items():
        sh = [a for a in hist if a.get("subject") == sid]
        sp = [a for a in in_p if a.get("subject") == sid]
        sub["knowledge_in_period"] = sum(knowledge_points(a) for a in sp)
        sub["attempts_in_period"] = len(sp)
        sub["first_try_acc"] = round(sum(1 for a in sh if _first_try(a)) / len(sh), 3) if sh else None
        sub["recent"] = [_attempt_view(a, question_info) for a in sh[-5:][::-1]]
        sub["chapters"] = list(sub["chapters"].values())

    # ---- sul tal: sedev (textbook_section) bureer ----
    skills: dict[str, dict] = {}
    for a in hist:
        sid = str(a.get("skill_id") or "?")
        d = skills.setdefault(sid, {"skill_id": sid, "subject": a.get("subject"), "n": 0, "first_try": 0,
                                    "hints": 0, "extra_attempts": 0, "items": []})
        d["n"] += 1
        d["first_try"] += 1 if _first_try(a) else 0
        d["hints"] += int(a.get("hints_used", 0) or 0)
        d["extra_attempts"] += max(int(a.get("attempts", 1) or 1) - 1, 0)
        d["items"].append(_attempt_view(a, question_info))
    weak, all_skills = [], []
    for d in skills.values():
        d["first_try_acc"] = round(d["first_try"] / d["n"], 3)
        d["items"] = d["items"][::-1][:40]
        all_skills.append({k: v for k, v in d.items() if k != "items"})
        if d["first_try_acc"] < 0.6 and d["n"] >= 2:
            weak.append(d)
    weak.sort(key=lambda d: d["first_try_acc"])
    all_skills.sort(key=lambda d: d["first_try_acc"])

    # ---- uil ajillagaa (suraltsahuin uildel l) ----
    activity, seen_rooms = [], set()
    for a in hist:
        k = room_key(a)
        base = {"ts": a["ts"], "subject": a.get("subject"), "chapter": a.get("chapter"), "room": a.get("room"),
                "room_title": ROOMS.get(k, {}).get("title") if k else None}
        if k and k not in seen_rooms:
            seen_rooms.add(k)
            activity.append({**base, "type": "room_started", "ts": a["ts"] - 0.001})
        q = question_info(a.get("qid"))
        activity.append({**base, "type": "exercise_completed", "attempts": a.get("attempts"),
                         "hints_used": a.get("hints_used"), "qid": a.get("qid"), "question": q["text"] if q else None})
        if k and a.get("qid") and FINAL_QID.get(k) == a.get("qid"):
            activity.append({**base, "type": "room_completed", "ts": a["ts"] + 0.001})
    for h in hl:
        k = room_key(h)
        q = question_info(h.get("qid"))
        activity.append({"type": "teacher_help_requested", "ts": h["ts"], "subject": h.get("subject"),
                         "chapter": h.get("chapter"), "room": h.get("room"),
                         "room_title": ROOMS.get(k, {}).get("title") if k else None,
                         "qid": h.get("qid"), "question": q["text"] if q else None})
    activity.sort(key=lambda x: x["ts"], reverse=True)

    n = len(hist)
    av = student.get("avatar")
    if isinstance(av, str):
        try:
            av = json.loads(av)
        except ValueError:
            av = None
    last = hist[-1] if hist else None
    lk = room_key(last) if last else None
    return {
        "student_code": code,
        "nickname": student.get("nickname") or "",
        "avatar": av,
        "joined_at": to_ts(student.get("created_at")),
        "presence": pres or {"status": "unknown", "last_heartbeat": None, "session_started_at": None},
        "overview": {
            "knowledge_score": sum(knowledge_points(a) for a in hist),
            "attempts": n,
            "first_try_acc": round(sum(1 for a in hist if _first_try(a)) / n, 3) if n else None,
            "today_active_sec": round(sum(float(a.get("sec", 0) or 0) for a in hist if a["ts"] >= t0)),
            "today_attempts": sum(1 for a in hist if a["ts"] >= t0),
            "today_knowledge": sum(knowledge_points(a) for a in hist if a["ts"] >= t0),
            "total_active_sec": round(sum(float(a.get("sec", 0) or 0) for a in hist)),
            "active_days": len({_day(a["ts"]) for a in hist}),
            "first_activity_ts": hist[0]["ts"] if hist else None,
            "last_activity_ts": max([a["ts"] for a in hist] + [h["ts"] for h in hl], default=None),
            "help_requests_today": len([h for h in hl if h["ts"] >= t0]),
            "help_requests_total": len(hl),
            "rooms_completed": sum(1 for v in stat.values() if v["completed"]),
            "last_location": ({k: last.get(k) for k in ("subject", "chapter", "room")}
                              | {"room_title": ROOMS.get(lk, {}).get("title") if lk else None}) if last else None,
        },
        "period": {"name": period, "start_ts": p0},
        "period_summary": {
            "knowledge_gained": sum(knowledge_points(a) for a in in_p),
            "attempts": len(in_p),
            "first_try_acc": round(sum(1 for a in in_p if _first_try(a)) / len(in_p), 3) if in_p else None,
            "active_sec": round(sum(float(a.get("sec", 0) or 0) for a in in_p)),
            "help_requests": len([h for h in hl if h["ts"] >= p0]),
        },
        "knowledge_series": knowledge_buckets(hist, period, now),
        "subjects": list(subjects.values()),
        "skills": all_skills,
        "weak_skills": weak,
        # Togloom zuvhun zuv hariulsan uyed event ilgeedeg: suragchiin buruu hariultyn tekst serverd irdeggui
        "wrong_answer_detail_available": False,
        "activity": activity[:300],
    }


def _attempt_view(a: dict, question_info) -> dict:
    q = question_info(a.get("qid"))
    return {"qid": a.get("qid"), "ts": a["ts"], "attempts": int(a.get("attempts", 1) or 1),
            "hints_used": int(a.get("hints_used", 0) or 0), "sec": a.get("sec"), "subject": a.get("subject"),
            "chapter": a.get("chapter"), "room": a.get("room"), "first_try": _first_try(a), "question": q}
