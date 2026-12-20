"""
Daalgavriin sistem (Phase 3).
  - Bagsh: togloomiin tuvshin (uruu) onooh, uuriin daalgavar (asuult + zuv hariult + onoo) uusgeh,
    buh angi / songoson suragch / bulegt ugnu, deadline songoltoor.
  - AI-aar uusgesen asuult bagsh batlahaas umnu tarhgui (publish deer approved=true shaardlagatai).
  - Togloom: /student/assignments-aar tatna, /submit-eer hariult ilgeene. Zuv hariultyg suragchid ilgeehgui.
  - Avtomat dun: hariult taarval buten onoo. Taarahgui bol 0 + "bagsh shalgana" (needs_review).
  - Game Points ene sistemd ogt oroltsohgui.
"""
import json
import re
import secrets
import time

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field, field_validator

from . import llm, rag
from .classroom import split_events, room_key, today_start, curriculum_rooms

# ---------- schema ----------


class QuestionIn(BaseModel):
    text: str = Field(min_length=1, max_length=1000)
    answer: str = Field(default="", max_length=300)
    score: float = Field(default=1, ge=0, le=100)
    options: list[str] = Field(default_factory=list, max_length=8)


class AssignmentIn(BaseModel):
    kind: str = Field(pattern="^(game_level|custom)$")
    title: str = Field(min_length=1, max_length=120)
    instructions: str = Field(default="", max_length=2000)
    subject: str | None = None
    chapter: int | None = None
    room: int | None = None
    questions: list[QuestionIn] = Field(default_factory=list, max_length=30)
    deadline: float | None = None
    target_kind: str = Field(pattern="^(class|students|group)$")
    target_ids: list[str] = Field(default_factory=list, max_length=200)
    source: str = Field(default="teacher", pattern="^(teacher|ai)$")


class PublishIn(BaseModel):
    approved: bool = False


class GroupIn(BaseModel):
    name: str = Field(min_length=1, max_length=60)
    members: list[str] = Field(default_factory=list, max_length=200)


class ReviewIn(BaseModel):
    scores: list[float | None]


class GenerateIn(BaseModel):
    subject: str = Field(pattern="^(physics|math)$")
    topic: str = Field(min_length=2, max_length=200)
    difficulty: str = Field(pattern="^(easy|medium|hard)$")
    count: int = Field(ge=1, le=10)
    question_type: str = Field(pattern="^(short_answer|multiple_choice)$")
    use_rag: bool = True   # suragh bichgees hamaaraltai huudsyg prompt-d oruulah (eval-d False-toi haritsuulna)


class SubmitIn(BaseModel):
    class_code: str
    student_code: str
    answers: list[str] = Field(max_length=30)

    @field_validator("answers")
    @classmethod
    def _short(cls, v: list[str]) -> list[str]:
        return [a[:300] for a in v]


# ---------- avtomat dun ----------

_NUM = re.compile(r"^[-+]?\d+(?:\.\d+)?")


def normalize(s: str) -> str:
    s = (s or "").strip().lower().replace(",", ".")
    s = re.sub(r"\s+", " ", s)
    return s.rstrip(".! ")


def answers_match(given: str, correct: str) -> bool:
    g, c = normalize(given), normalize(correct)
    if not g or not c:
        return False
    if g == c:
        return True
    # too: "1.5", "1.50", "1.5 м/с" -> too ijil, negj (baival) ijil
    mg, mc = _NUM.match(g), _NUM.match(c)
    if mg and mc:
        ug, uc = g[mg.end():].strip(), c[mc.end():].strip()
        same_unit = ug == uc or not ug
        return same_unit and abs(float(mg.group()) - float(mc.group())) <= 1e-9 + 1e-6 * abs(float(mc.group()))
    return False


def grade(questions: list[dict], answers: list[str]) -> tuple[list[dict], float, str]:
    out, total, review = [], 0.0, False
    for i, q in enumerate(questions):
        given = answers[i] if i < len(answers) else ""
        score = float(q.get("score", 1))
        if not normalize(given):
            item = {"answer": given, "auto_correct": False, "score": 0.0, "needs_review": False}
        elif q.get("answer") and answers_match(given, q["answer"]):
            item = {"answer": given, "auto_correct": True, "score": score, "needs_review": False}
        else:
            # taarsangui esvel zuv hariult ugugduugui: bagsh shalgana
            item = {"answer": given, "auto_correct": False, "score": 0.0, "needs_review": True}
            review = True
        item["teacher_score"] = None
        out.append(item)
        total += item["score"]
    return out, total, "submitted" if review else "graded"


# ---------- tuslah ----------

def _targets(a: dict, students: list[dict], groups: dict[str, dict]) -> list[str]:
    codes = [s["student_code"] for s in students]
    if a["target_kind"] == "class":
        return codes
    if a["target_kind"] == "students":
        return [c for c in a["target_ids"] if c in codes]
    members: set[str] = set()
    for gid in a["target_ids"]:
        members |= set(groups.get(gid, {}).get("members", []))
    return [c for c in codes if c in members]


def _game_level_status(a: dict, hist: list[dict]) -> dict:
    """Togloomiin tuvshin: publish hiisnees hoish uruund hiisen dasgalaas tootsoolno."""
    from .content import FINAL_QID

    key = (a.get("subject"), a.get("chapter"), a.get("room"))
    since = a.get("published_at") or a["created_at"]
    rel = [x for x in hist if room_key(x) == key and x["ts"] >= since]
    if not rel:
        return {"status": "not_started", "completed_at": None, "attempts": 0}
    final = FINAL_QID.get(key)
    done = next((x for x in rel if final and x.get("qid") == final), None)
    if done:
        return {"status": "completed", "completed_at": done["ts"], "attempts": len(rel)}
    # duussanyg ilruulj chadahgui uruu (ramp, circuit): dasgal hiisen = hiisen
    return {"status": "practiced" if not final else "in_progress", "completed_at": None, "attempts": len(rel)}


def _public_questions(a: dict) -> list[dict]:
    """Suragchid ilgeeh asuult: ZUV HARIULTGUI."""
    return [{"text": q["text"], "score": q.get("score", 1), "options": q.get("options", [])} for q in a.get("questions", [])]


def _clean_questions(qs: list[QuestionIn]) -> list[dict]:
    out = []
    for q in qs:
        opts = [o.strip() for o in q.options if o.strip()]
        out.append({"text": q.text.strip(), "answer": q.answer.strip(), "score": q.score, "options": opts})
    return out


def _validate(body: AssignmentIn, students: list[dict], groups: dict) -> None:
    if body.kind == "game_level":
        rooms = {(r["subject"], r["chapter"], r["room"]) for r in curriculum_rooms()}
        if (body.subject, body.chapter, body.room) not in rooms:
            raise HTTPException(422, "Тоглоомын түвшин (хичээл, бүлэг, өрөө) олдсонгүй")
    else:
        if not body.questions:
            raise HTTPException(422, "Дор хаяж нэг асуулт оруулна уу")
        for q in body.questions:
            if q.options and q.answer.strip() and q.answer.strip() not in [o.strip() for o in q.options]:
                raise HTTPException(422, f"Зөв хариулт сонголтуудын дотор байх ёстой: {q.text[:40]}")
    codes = {s["student_code"] for s in students}
    if body.target_kind == "students" and (not body.target_ids or any(t not in codes for t in body.target_ids)):
        raise HTTPException(422, "Сонгосон сурагч энэ ангид байхгүй")
    if body.target_kind == "group" and (not body.target_ids or any(t not in groups for t in body.target_ids)):
        raise HTTPException(422, "Бүлэг олдсонгүй")


def generate_prompt(b: GenerateIn, context: str = "") -> str:
    sub = {"physics": "Физик", "math": "Математик"}[b.subject]
    diff = {"easy": "хөнгөн", "medium": "дунд", "hard": "хүнд"}[b.difficulty]
    kind = ("4 сонголттой тест (options 4 ширхэг, answer нь options-ын аль нэгтэй яг адил)"
            if b.question_type == "multiple_choice" else "богино хариулттай (тоо эсвэл 1-3 үг, нэгжтэй бол нэгжийг бич)")
    return (
        "Чи Монгол улсын 8-р ангийн багшид даалгавар бэлдэж буй туслах. Зөвхөн JSON массив буцаа, өөр текст бүү бич.\n"
        f"Хичээл: {sub}. Сэдэв: {b.topic}. Түвшин: {diff}. Асуултын тоо: {b.count}. Төрөл: {kind}.\n"
        'Формат: [{"text": "...", "answer": "...", "options": [...], "score": 1}]. '
        "Монголоор бич. Зөв хариулт нь баталгаатай зөв байх ёстой. Сурагчийн нэр, хувийн мэдээлэл огт бүү оруул."
        + (
            "\n\nДоорх нь 8-р ангийн сурах бичгийн холбогдох хуудсууд. Асуултаа эдгээрт байгаа ойлголт, "
            "томьёо, нэр томьёо, нэгжид тулгуурла (сурах бичгээс илүү түвшний зүйл бүү оруул). "
            "Сурах бичгийн бодлогыг шууд хуулахгүй, тоог нь өөрчилж шинэ бодлого зохио. "
            "Хэрэв хуудсууд сэдэвтэй хамааралгүй бол тэдгээрийг үл тооно уу.\n\n" + context
            if context else ""
        )
    )


def parse_generated(text: str, b: GenerateIn) -> list[dict]:
    i, j = text.find("["), text.rfind("]")
    if i < 0 or j <= i:
        raise llm.LLMUnavailable("AI хариулт JSON биш байна")
    try:
        raw = json.loads(text[i:j + 1])
    except ValueError:
        raise llm.LLMUnavailable("AI хариултыг уншиж чадсангүй")
    out = []
    for q in raw if isinstance(raw, list) else []:
        if not isinstance(q, dict):
            continue
        t, a = str(q.get("text", "")).strip(), str(q.get("answer", "")).strip()
        opts = [str(o).strip() for o in q.get("options", []) if str(o).strip()] if b.question_type == "multiple_choice" else []
        if not t or not a or (opts and a not in opts) or (b.question_type == "multiple_choice" and len(opts) < 2):
            continue
        out.append({"text": t[:1000], "answer": a[:300], "options": opts[:8], "score": 1})
    if not out:
        raise llm.LLMUnavailable("AI зөв бүтэцтэй асуулт үүсгэсэнгүй, дахин оролдоно уу")
    return out[: b.count]


# ---------- router ----------

def make_router(store, teacher_class) -> APIRouter:
    r = APIRouter()

    def groups_of(code: str) -> dict[str, dict]:
        return {g["group_id"]: g for g in store.select("class_groups", {"class_code": code}, "created_at")}

    def get_a(code: str, aid: str) -> dict:
        rows = store.select("assignments", {"assignment_id": aid})
        if not rows or rows[0]["class_code"] != code:
            raise HTTPException(404, "Даалгавар олдсонгүй")
        return rows[0]

    def summarize(a: dict, students: list[dict], groups: dict, attempts: dict, subs: dict, now: float) -> dict:
        targets = _targets(a, students, groups)
        per = []
        for code in targets:
            if a["kind"] == "game_level":
                st = _game_level_status(a, attempts.get(code, []))
            else:
                sub = subs.get((a["assignment_id"], code))
                st = {"status": "not_submitted" if not sub else ("graded" if sub["status"] == "graded" else "needs_review"),
                      "completed_at": sub["submitted_at"] if sub else None,
                      "score": sub["total_score"] if sub else None}
            per.append({"student_code": code, **st})
        done_states = {"completed", "graded", "needs_review", "practiced"}
        done = sum(1 for p in per if p["status"] in done_states)
        return {**a, "target_count": len(per), "done_count": done,
                "completion": round(done / len(per), 3) if per else None,
                "overdue": bool(a.get("deadline") and now > a["deadline"]), "per_student": per}

    def load_all(code: str):
        students = store.class_students(code)
        attempts, _ = split_events(store.class_events(code))
        subs = {(s["assignment_id"], s["student_code"]): s for s in store.select("assignment_submissions", {"class_code": code})}
        return students, groups_of(code), attempts, subs

    @r.get("/teacher/classes/{class_code}/curriculum")
    def curriculum(cls: dict = Depends(teacher_class)):
        """Togloomiin tuvshin onooh songolt: hicheel > buleg > uruu (ner, sedev)."""
        from .content import FINAL_QID, ROOMS

        out: dict[str, dict] = {}
        for x in curriculum_rooms():
            key = (x["subject"], x["chapter"], x["room"])
            sub = out.setdefault(x["subject"], {"subject": x["subject"], "name": x["subject_name"], "chapters": {}})
            ch = sub["chapters"].setdefault(x["chapter"], {"chapter": x["chapter"], "name": x["chapter_name"], "rooms": []})
            info = ROOMS.get(key, {})
            ch["rooms"].append({"room": x["room"], "title": info.get("title") or f"{x['chapter']}.{x['room']}",
                                "topic": info.get("topic"), "completion_detectable": key in FINAL_QID})
        return [{**v, "chapters": list(v["chapters"].values())} for v in out.values()]

    # ---- buleg ----
    @r.get("/teacher/classes/{class_code}/groups")
    def list_groups(cls: dict = Depends(teacher_class)):
        return list(groups_of(cls["class_code"]).values())

    @r.post("/teacher/classes/{class_code}/groups")
    def create_group(body: GroupIn, cls: dict = Depends(teacher_class)):
        codes = {s["student_code"] for s in store.class_students(cls["class_code"])}
        if any(m not in codes for m in body.members):
            raise HTTPException(422, "Сонгосон сурагч энэ ангид байхгүй")
        row = {"group_id": "G-" + secrets.token_hex(4), "class_code": cls["class_code"], "name": body.name.strip(),
               "members": sorted(set(body.members)), "created_at": time.time()}
        store.insert("class_groups", row)
        return row

    @r.delete("/teacher/classes/{class_code}/groups/{group_id}")
    def delete_group(group_id: str, cls: dict = Depends(teacher_class)):
        if group_id not in groups_of(cls["class_code"]):
            raise HTTPException(404, "Бүлэг олдсонгүй")
        store.delete("class_groups", "group_id", group_id)
        return {"ok": True}

    # ---- daalgavar ----
    @r.get("/teacher/classes/{class_code}/assignments")
    def list_assignments(cls: dict = Depends(teacher_class)):
        code = cls["class_code"]
        students, groups, attempts, subs = load_all(code)
        now = time.time()
        rows = store.select("assignments", {"class_code": code}, "created_at", desc=True)
        out = []
        for a in rows:
            s = summarize(a, students, groups, attempts, subs, now)
            s.pop("per_student")
            out.append(s)
        return out

    @r.post("/teacher/classes/{class_code}/assignments")
    def create_assignment(body: AssignmentIn, cls: dict = Depends(teacher_class)):
        code = cls["class_code"]
        _validate(body, store.class_students(code), groups_of(code))
        qs = _clean_questions(body.questions) if body.kind == "custom" else []
        row = {"assignment_id": "A-" + secrets.token_hex(5), "class_code": code, "kind": body.kind,
               "title": body.title.strip(), "instructions": body.instructions.strip(),
               "subject": body.subject if body.kind == "game_level" else None,
               "chapter": body.chapter if body.kind == "game_level" else None,
               "room": body.room if body.kind == "game_level" else None,
               "questions": qs, "total_score": sum(q["score"] for q in qs), "deadline": body.deadline,
               "target_kind": body.target_kind, "target_ids": body.target_ids if body.target_kind != "class" else [],
               "source": body.source, "status": "draft", "created_at": time.time(), "published_at": None}
        store.insert("assignments", row)
        return row

    @r.put("/teacher/classes/{class_code}/assignments/{assignment_id}")
    def edit_assignment(assignment_id: str, body: AssignmentIn, cls: dict = Depends(teacher_class)):
        code = cls["class_code"]
        a = get_a(code, assignment_id)
        if a["status"] != "draft":
            raise HTTPException(409, "Зөвхөн ноорог даалгаврыг засна")
        _validate(body, store.class_students(code), groups_of(code))
        qs = _clean_questions(body.questions) if body.kind == "custom" else []
        fields = {"kind": body.kind, "title": body.title.strip(), "instructions": body.instructions.strip(),
                  "subject": body.subject if body.kind == "game_level" else None,
                  "chapter": body.chapter if body.kind == "game_level" else None,
                  "room": body.room if body.kind == "game_level" else None, "questions": qs,
                  "total_score": sum(q["score"] for q in qs), "deadline": body.deadline,
                  "target_kind": body.target_kind, "target_ids": body.target_ids if body.target_kind != "class" else []}
        store.update("assignments", "assignment_id", assignment_id, fields)
        return {**a, **fields}

    @r.post("/teacher/classes/{class_code}/assignments/{assignment_id}/publish")
    def publish(assignment_id: str, body: PublishIn, cls: dict = Depends(teacher_class)):
        a = get_a(cls["class_code"], assignment_id)
        if a["status"] != "draft":
            raise HTTPException(409, "Даалгавар аль хэдийн илгээгдсэн")
        if not body.approved:
            # bagsh shalgaj batalsny daraa l tarna (AI uusgesen bol zaaval)
            raise HTTPException(422, "Даалгаврыг шалгаж батлах шаардлагатай (approved=true)")
        now = time.time()
        store.update("assignments", "assignment_id", assignment_id, {"status": "published", "published_at": now})
        return {**a, "status": "published", "published_at": now}

    @r.post("/teacher/classes/{class_code}/assignments/{assignment_id}/archive")
    def archive(assignment_id: str, cls: dict = Depends(teacher_class)):
        a = get_a(cls["class_code"], assignment_id)
        store.update("assignments", "assignment_id", assignment_id, {"status": "archived"})
        return {**a, "status": "archived"}

    @r.delete("/teacher/classes/{class_code}/assignments/{assignment_id}")
    def delete_draft(assignment_id: str, cls: dict = Depends(teacher_class)):
        a = get_a(cls["class_code"], assignment_id)
        if a["status"] != "draft":
            raise HTTPException(409, "Илгээсэн даалгаврыг устгахгүй, архивлана")
        store.delete("assignments", "assignment_id", assignment_id)
        return {"ok": True}

    @r.get("/teacher/classes/{class_code}/assignments/{assignment_id}")
    def assignment_detail(assignment_id: str, cls: dict = Depends(teacher_class)):
        code = cls["class_code"]
        a = get_a(code, assignment_id)
        students, groups, attempts, subs = load_all(code)
        s = summarize(a, students, groups, attempts, subs, time.time())
        names = {x["student_code"]: x.get("nickname") or "" for x in students}
        for p in s["per_student"]:
            p["nickname"] = names.get(p["student_code"], "")
            sub = subs.get((assignment_id, p["student_code"]))
            p["submission"] = sub
        return s

    @r.post("/teacher/classes/{class_code}/assignments/{assignment_id}/submissions/{student_code}/review")
    def review(assignment_id: str, student_code: str, body: ReviewIn, cls: dict = Depends(teacher_class)):
        a = get_a(cls["class_code"], assignment_id)
        rows = [x for x in store.select("assignment_submissions", {"assignment_id": assignment_id}) if x["student_code"] == student_code]
        if not rows:
            raise HTTPException(404, "Илгээсэн хариулт олдсонгүй")
        sub = rows[0]
        qs = a.get("questions", [])
        if len(body.scores) != len(sub["answers"]):
            raise HTTPException(422, "Оноо асуултын тоотой таарахгүй байна")
        answers, total = [], 0.0
        for i, (ans, sc) in enumerate(zip(sub["answers"], body.scores)):
            mx = float(qs[i].get("score", 1)) if i < len(qs) else 0
            if sc is not None and not 0 <= sc <= mx:
                raise HTTPException(422, f"{i + 1}-р асуултын оноо 0–{mx:g} хооронд байна")
            item = {**ans, "teacher_score": sc, "needs_review": False}
            total += sc if sc is not None else ans["score"]
            answers.append(item)
        now = time.time()
        store.update("assignment_submissions", "submission_id", sub["submission_id"],
                     {"answers": answers, "total_score": total, "status": "graded", "reviewed_at": now})
        return {**sub, "answers": answers, "total_score": total, "status": "graded", "reviewed_at": now}

    @r.post("/teacher/classes/{class_code}/assignments/generate")
    def generate(body: GenerateIn, cls: dict = Depends(teacher_class)):
        """AI-aar asuultyn NOOROG. Hadgalahgui, tarahgui: bagsh zasaj, batalsny daraa l uusgene.
        Suragchiin ugugdul LLM ruu ilgeehgui (zuvhun hicheel, sedev, tuvshin)."""
        hits = rag.search(body.subject, body.topic) if body.use_rag else []
        try:
            qs = parse_generated(llm.ask(generate_prompt(body, rag.context_block(hits)), max_tokens=1600), body)
            return {"questions": qs, "source": "ai", "sources": rag.sources(body.subject, hits)}
        except llm.LLMUnavailable as e:
            raise HTTPException(503, f"AI одоогоор ажиллахгүй байна: {e}")

    # ---- togloom (suragch) ----
    def student_ctx(class_code: str, student_code: str):
        cls = store.get_class(class_code.upper())
        if not cls:
            raise HTTPException(404, "Ангийн код олдсонгүй")
        students = store.class_students(cls["class_code"])
        if not any(s["student_code"] == student_code for s in students):
            raise HTTPException(404, "Сурагч энэ ангид бүртгэлгүй")
        return cls, students

    @r.get("/student/assignments")
    def student_assignments(class_code: str, student_code: str):
        cls, students = student_ctx(class_code, student_code)
        code = cls["class_code"]
        groups = groups_of(code)
        attempts, _ = split_events([e for e in store.class_events(code) if e["student_code"] == student_code])
        subs = {x["assignment_id"]: x for x in store.select("assignment_submissions", {"class_code": code}) if x["student_code"] == student_code}
        out = []
        for a in store.select("assignments", {"class_code": code, "status": "published"}):
            if student_code not in _targets(a, students, groups):
                continue
            if a["kind"] == "game_level":
                st = _game_level_status(a, attempts.get(student_code, []))["status"]
                score = None
            else:
                sub = subs.get(a["assignment_id"])
                st = "not_submitted" if not sub else ("graded" if sub["status"] == "graded" else "needs_review")
                score = sub["total_score"] if sub and sub["status"] == "graded" else None
            out.append({"assignment_id": a["assignment_id"], "kind": a["kind"], "title": a["title"],
                        "instructions": a["instructions"], "subject": a["subject"], "chapter": a["chapter"],
                        "room": a["room"], "deadline": a["deadline"], "published_at": a["published_at"],
                        "questions": _public_questions(a), "total_score": a["total_score"],
                        "status": st, "score": score})
        out.sort(key=lambda x: (x["deadline"] is None, x["deadline"] or 0, -(x["published_at"] or 0)))
        return {"assignments": out, "server_time": time.time()}

    @r.post("/student/assignments/{assignment_id}/submit")
    def submit(assignment_id: str, body: SubmitIn):
        cls, students = student_ctx(body.class_code, body.student_code)
        a = get_a(cls["class_code"], assignment_id)
        if a["status"] != "published" or body.student_code not in _targets(a, students, groups_of(cls["class_code"])):
            raise HTTPException(404, "Даалгавар олдсонгүй")
        if a["kind"] != "custom":
            raise HTTPException(422, "Тоглоомын түвшний даалгаврыг тоглож гүйцэтгэнэ")
        old = [x for x in store.select("assignment_submissions", {"assignment_id": assignment_id}) if x["student_code"] == body.student_code]
        if old and old[0]["status"] == "graded" and old[0].get("reviewed_at"):
            raise HTTPException(409, "Багш аль хэдийн дүгнэсэн")
        answers, total, status = grade(a.get("questions", []), body.answers)
        row = {"submission_id": old[0]["submission_id"] if old else "SB-" + secrets.token_hex(5),
               "assignment_id": assignment_id, "student_code": body.student_code, "class_code": cls["class_code"],
               "answers": answers, "total_score": total, "status": status, "submitted_at": time.time(), "reviewed_at": None}
        store.upsert("assignment_submissions", row, "assignment_id,student_code")
        # suragchid zuv hariult ilgeehgui: zuvhun tuluv, (avtomat dungeer) onoo
        return {"status": "graded" if status == "graded" else "needs_review",
                "score": total if status == "graded" else None, "total_score": a["total_score"]}

    return r


def board_assignment_stats(store, cls: dict, students: list[dict], events: list[dict], now: float) -> dict:
    """Angiin sambar: unuudriin (idevhtei) daalgavar ba guitsetgesen huv."""
    code = cls["class_code"]
    groups = {g["group_id"]: g for g in store.select("class_groups", {"class_code": code})}
    attempts, _ = split_events(events)
    subs = {(s["assignment_id"], s["student_code"]): s for s in store.select("assignment_submissions", {"class_code": code})}
    t0 = today_start(now)
    active = [a for a in store.select("assignments", {"class_code": code, "status": "published"})
              if not a.get("deadline") or a["deadline"] >= t0]
    if not active:
        return {"today_assignment": {"available": True, "count": 0, "title": None, "deadline": None},
                "assignment_completion": {"available": True, "value": None, "done": 0, "total": 0}}
    done = total = 0
    for a in active:
        for c in _targets(a, students, groups):
            total += 1
            if a["kind"] == "game_level":
                done += _game_level_status(a, attempts.get(c, []))["status"] in ("completed", "practiced")
            else:
                done += (a["assignment_id"], c) in subs
    nxt = sorted(active, key=lambda a: (a["deadline"] is None, a["deadline"] or 0, -(a["published_at"] or 0)))[0]
    return {"today_assignment": {"available": True, "count": len(active), "title": nxt["title"], "deadline": nxt.get("deadline")},
            "assignment_completion": {"available": True, "value": round(done / total, 3) if total else None,
                                      "done": done, "total": total}}
