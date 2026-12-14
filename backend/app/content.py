"""
Togloomiin agulga (game/content/*.json)-aas asuultyn tekst, zuv hariult, tailbariig qid-aar olno.
Zuvhun unshina (togloomiig uurchlohgui). Fail oldohgui bol hooson butsaana, API unahgui.

qid-iin helber (game/minigames):
  - quiz:  asuult bureer "phy-1-001" (content-d bichigdsen)
  - lab3d: "{subject}-{ch}.{room}-s{n}" - s1..sN = steps[].goal, s(N+1) = tugsgoliin question
  - physics_ramp, physics_circuit: alham toolj qid uusgedeg tul alham bureer taarahgui.
    Ted uruunii tuvshind (task + asuultuud) haruulna.
"""
import json

from .classroom import CURRICULUM, _CONTENT_DIR


def _read(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None


def _q_from(q: dict, kind: str) -> dict:
    opts = q.get("options") or q.get("choices") or []
    ans = q.get("answer")
    correct = None
    if isinstance(ans, int) and 0 <= ans < len(opts):
        correct = str(opts[ans])
    elif ans is not None and not isinstance(ans, int):
        correct = str(ans)
    return {"kind": kind, "text": str(q.get("text", "")), "options": [str(o) for o in opts],
            "correct_answer": correct, "explanation": q.get("explanation") or None}


def build_index():
    rooms: dict[tuple, dict] = {}
    questions: dict[str, dict] = {}
    final_qid: dict[tuple, str] = {}     # uruu duussaniig ilerhiileh suuliin alhamiin qid
    if not CURRICULUM:
        return rooms, questions, final_qid
    for isl in CURRICULUM.get("islands", []):
        sub = isl["id"]
        for ch in isl.get("chapters", []):
            for i, fname in enumerate(ch.get("rooms", []), start=1):
                d = _read(_CONTENT_DIR / sub / fname)
                if not d:
                    continue
                key = (sub, int(ch["id"]), i)
                game = d.get("game") or "quiz"
                gd = d.get("game_data", {}) or {}
                room_qs = []
                if game == "quiz":
                    qs = d.get("questions", [])
                    for q in qs:
                        if q.get("qid"):
                            questions[q["qid"]] = {**_q_from(q, "question"), "room": key}
                            room_qs.append(q["qid"])
                    if qs and qs[-1].get("qid"):
                        final_qid[key] = qs[-1]["qid"]
                elif game == "lab3d":
                    steps = gd.get("steps", [])
                    base = f"{sub}-{ch['id']}.{i}-s"
                    for n, st in enumerate(steps, start=1):
                        questions[base + str(n)] = {"kind": "lab_step", "text": str(st.get("goal", "")), "options": [],
                                                    "correct_answer": None, "explanation": st.get("say"), "room": key}
                    if isinstance(gd.get("question"), dict):
                        qid = base + str(len(steps) + 1)
                        questions[qid] = {**_q_from(gd["question"], "question"), "room": key}
                        final_qid[key] = qid
                rooms[key] = {
                    "title": d.get("title") or "",
                    "topic": d.get("textbook_section") or "",
                    "game": game,
                    "task": gd.get("task") or None,
                    # alham bureer taarahgui togloomuudad uruunii asuultuudyg jagsaana
                    "room_questions": [_q_from(q, "question") for q in
                                       [gd.get("question"), gd.get("question2")] if isinstance(q, dict)]
                                      + ([_q_from({"text": gd["question"], "options": gd.get("options", []),
                                                   "answer": gd.get("answer"), "explanation": gd.get("explanation")},
                                                  "question")] if isinstance(gd.get("question"), str) else []),
                }
    return rooms, questions, final_qid


ROOMS, QUESTIONS, FINAL_QID = build_index()


def question_info(qid: str | None) -> dict | None:
    if not qid:
        return None
    q = QUESTIONS.get(qid)
    return {k: v for k, v in q.items() if k != "room"} if q else None
