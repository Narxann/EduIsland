"""
EduIsland backend (FastAPI).
Ajilluulah: uvicorn app.main:app --reload   (backend/ hawtsaas)
Barimt bichig: http://127.0.0.1:8000/docs
"""
import hashlib
import json
import os
import secrets
import time
from collections import defaultdict

from dotenv import load_dotenv
from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import RedirectResponse
from pydantic import BaseModel, Field

from . import llm
from .accounts import Auth, resolve_student
from .accounts import make_router as accounts_router
from .assignments import board_assignment_stats, make_router
from .classroom import build_classroom, build_student_detail
from .features import FEATURES, label, make_features
from .model import StudentModel, TeacherCluster
from .store import make_store
from .student_clustering import ModelUnavailable, predict_cluster

load_dotenv()

app = FastAPI(title="EduIsland API", version="0.1.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=[o.strip() for o in os.getenv("CORS_ORIGINS", "*").split(",") if o.strip()],
    # Vercel deploy burd tusdaa hayag ogdog (eduisland-teacher-<hash>-<team>.vercel.app).
    # Zuvhun uuriin team-iin hayagiig zuvshuurnu: CORS_ORIGIN_REGEX env-ees
    allow_origin_regex=os.getenv("CORS_ORIGIN_REGEX") or None,
    allow_methods=["*"],
    allow_headers=["*"],
)

store = make_store()
auth = Auth(store)
student_model = StudentModel()
teacher_cluster = TeacherCluster()


# ---------- schema ----------

class Attempt(BaseModel):
    skill_id: str
    correct: bool = True
    attempts: int = 1
    hints_used: int = 0
    sec: float = 0
    ts: float


class PredictIn(BaseModel):
    history: list[Attempt] = Field(default_factory=list, description="umnuh oroldlogo, tsagaar eremblesen")
    skill_id: str
    difficulty: int = 1
    ts: float | None = None


class SyncIn(BaseModel):
    student_code: str
    class_code: str
    nickname: str = ""
    avatar: dict | None = None   # togloomiin dur (arsni ungu, us, huvtsas) - huviin medeelel bish
    events: list[dict]


class ClassIn(BaseModel):
    # CP1 shuumj: suragchiin surguuliig ilerhiileh medeelel (surguuliin ner) hadgalahgui
    grade: int = 8
    name: str = Field(description="ж: 8А")
    student_count: int = 30


class HeartbeatIn(BaseModel):
    student_code: str = Field(min_length=3, max_length=40)
    class_code: str = Field(min_length=3, max_length=20)
    session_id: str = Field(min_length=8, max_length=64, description="togloom neelt burt shine id")
    state: str = Field(default="active", pattern="^(active|ended)$")


class ExplainIn(BaseModel):
    subject: str
    question: str
    student_answer: str
    correct_answer: str


# ---------- tuslah ----------

def _hash(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def teacher_class(class_code: str, authorization: str = Header(default="")) -> dict:
    """Bagshiin erh shalgana: Authorization: Bearer <token>.
    Hoyr helber: (1) huuchin angiin tulhuur, (2) bagshiin burtgeliin session (zuvhun uuriin angi).
    Admin angiin hicheel, daalgavar, dund handahgui."""
    c = store.get_class(class_code.upper())
    token = authorization.removeprefix("Bearer ").strip()
    if c and token and secrets.compare_digest(c["token_hash"], _hash(token)):
        return c
    u = auth.user_from_token(token)
    if c and u and u["role"] == "teacher" and c["class_code"] in auth.classes_of(u["teacher_id"]):
        return c
    raise HTTPException(401, "Ангийн код эсвэл багшийн түлхүүр буруу")


def _load_avatar(v):
    if isinstance(v, str):
        try:
            return json.loads(v)
        except ValueError:
            return None
    return v


def _attempts_by_student(events: list[dict]) -> dict[str, list[dict]]:
    by = defaultdict(list)
    for e in events:
        if e["type"] == "attempt":
            by[e["student_code"]].append({**e["payload"], "ts": e["ts"]})
    for v in by.values():
        v.sort(key=lambda a: a["ts"])
    return by


AVATAR_KEYS = {"skin", "hair", "hair_col", "shirt", "wear"}


def _clean_avatar(av: dict | None) -> dict | None:
    """Zuvhun medegdsen talbaruudiig avna (ugugdliin sand yamar ch json hiilgehgui)."""
    if not isinstance(av, dict):
        return None
    out = {k: av[k] for k in AVATAR_KEYS if k in av}
    if not isinstance(out.get("wear", {}), dict):
        out["wear"] = {}
    return out


# ---------- endpoints ----------

@app.get("/", include_in_schema=False)
def root():
    # undsen hayag -> API-iin barimt bichig ruu
    return RedirectResponse("/docs")


@app.get("/health")
def health():
    return {"ok": True, "model": student_model.name, "features": FEATURES}


@app.get("/app/version")
def app_version():
    """Togloomyn hamgiin suuliin APK. Shine APK tavisny daraa Render-iin Environment-d
    APP_LATEST_CODE-g 1-eer nemne (export_presets.cfg-iin version/code-toi ijil)."""
    return {
        "version_code": int(os.getenv("APP_LATEST_CODE", "2")),
        "version_name": os.getenv("APP_LATEST_NAME", "1.0.0"),
        "url": os.getenv("APP_DOWNLOAD_URL", "https://eduisland-play.vercel.app/download.html"),
        "notes": os.getenv("APP_LATEST_NOTES", ""),
    }


@app.post("/predict")
def predict(body: PredictIn):
    """Suragch daraagiin asuultad (skill_id) anh udaa zuv hariulah magadlal."""
    hist = [a.model_dump() for a in body.history]
    ts = body.ts or (hist[-1]["ts"] + 60 if hist else time.time())
    row = make_features(hist, body.skill_id, body.difficulty, ts)
    p = student_model.predict([row])[0]
    return {
        "p_correct": round(p, 4),
        "model": student_model.name,
        "features": dict(zip(FEATURES, row))
    }


class StudentMLIn(BaseModel):
    # suragchiin ner, kod bish - zuvhun negtgesen too
    total_questions: float = Field(ge=0, le=100000)
    accuracy: float = Field(ge=0, le=1, description="0-1")
    avg_time: float = Field(ge=0, le=36000, description="sekund")
    avg_attempts: float = Field(ge=0, le=100)
    hint_rate: float = Field(ge=0, le=1)
    avg_hints: float = Field(ge=0, le=100)


@app.post("/student/ml")
def student_ml(body: StudentMLIn):
    """Suragchiin suraltsah tuvshnii buleg (KMeans, Bayarmaagiin zagvar)."""
    try:
        return predict_cluster(body.model_dump())
    except ModelUnavailable as e:
        raise HTTPException(503, str(e))


# ---------- demo API: presentation-only sample data ----------

DEMO_STUDENTS = {
    "1": {
        "student_id": "1", "name": "Сурагч 1", "topic": "Алгебр",
        "cluster": "Needs Support", "accuracy": 38, "total_questions": 16,
        "avg_time": 78,
        "advice": "Алгебрын суурь ойлголтоо бататгах хэрэгтэй. Эхлээд нэг хувьсагчтай тэгшитгэл бодож, дараа нь хаалт задлах дасгал руу шилжээрэй.",
        "plan": ["Энгийн тэгшитгэл бодох", "Хаалт задлах", "Алдаатай бодлогоо дахин ажиллах"],
    },
    "2": {
        "student_id": "2", "name": "Сурагч 2", "topic": "Геометр",
        "cluster": "Average", "accuracy": 72, "total_questions": 25,
        "avg_time": 46,
        "advice": "Геометрийн үндсэн ойлголтуудыг сайн эзэмшиж байна. Тойрог, шүргэгчийн бодлогоор мэдлэгээ ахиулаарай.",
        "plan": ["Тойргийн үндсэн шинж чанар", "Шүргэгчийн бодлого", "Холимог дасгал"],
    },
    "3": {
        "student_id": "3", "name": "Сурагч 3", "topic": "Харьцаа",
        "cluster": "Advanced", "accuracy": 94, "total_questions": 32,
        "avg_time": 29,
        "advice": "Мэдлэгийн түвшин өндөр байна. Илүү олон алхамтай, ахисан түвшний бодлого ажиллаж өөрийгөө сорих боломжтой.",
        "plan": ["Нарийн төвөгтэй харьцаа", "Олон алхамтай бодлого", "Ахисан түвшний сорил"],
    },
}


@app.get("/demo/students")
def demo_students():
    """Presentation demo only; returns fixed sample students, not live ML predictions."""
    return {
        "demo": True,
        "message": "Жишээ өгөгдөл — бодит сурагчийн мэдээлэл биш.",
        "students": list(DEMO_STUDENTS.values()),
    }


@app.get("/demo/students/{student_id}")
def demo_student(student_id: str):
    """Return one fixed sample student for the presentation demo."""
    student = DEMO_STUDENTS.get(student_id)
    if not student:
        raise HTTPException(404, "Demo сурагч олдсонгүй. 1, 2, 3 утгыг ашиглана уу.")
    return {
        "demo": True,
        "message": "Жишээ өгөгдөл — бодит ML inference биш.",
        "student": student,
    }


@app.post("/sync")
def sync(body: SyncIn):
    """App-aas offline queue irne. event_id davhardval toolohgui (dahin ilgeesen ch zugeer)."""
    cls = store.get_class(body.class_code.upper())
    if not cls:
        raise HTTPException(404, "Ангийн код олдсонгүй")
    # anh udaa irj bui suragch: jinhene kod ugnu, elseltiin tuluv (pending/active) togtoono.
    # Garaar nemsen ijil nertei suragch baival tuund holbono. Suragch neg angid: event tuunii angid hadgalagdana.
    code, enrollment = resolve_student(store, cls, body.student_code, body.nickname, _clean_avatar(body.avatar))
    home = (store.get_student(code) or {}).get("class_code") or cls["class_code"]
    rows, accepted = [], []
    for e in body.events:
        eid, typ = e.get("event_id"), e.get("type")
        if not eid or typ not in ("attempt", "help"):
            continue
        payload = {k: v for k, v in e.items() if k not in ("event_id", "type", "ts")}
        rows.append({"event_id": eid, "student_code": code, "class_code": home,
                     "type": typ, "ts": float(e.get("ts", time.time())), "payload": payload})
        accepted.append(eid)
    store.insert_events(rows)
    return {"accepted": accepted, "student_code": code, "enrollment": enrollment}


@app.post("/teacher/classes")
def create_class(body: ClassIn, authorization: str = Header(default="")):
    """Huuchin helberiin angi uusgeh (angiin token butsaana, NEG L UDAA haruulna).
    Umnu ni hen ch nevtrelgui duudaj boldog baisan. Odoo zuvhun admin session-oor,
    esvel local hugjuulelt/testd ALLOW_OPEN_CLASS_CREATE=1 uyed l ajillana.
    Jinhene angi uusgeh zam ni /admin/classes."""
    if os.getenv("ALLOW_OPEN_CLASS_CREATE") != "1":
        u = auth.user_from_token(authorization.removeprefix("Bearer ").strip())
        if not u:
            raise HTTPException(401, "Нэвтрэх шаардлагатай")
        if u["role"] != "admin":
            raise HTTPException(403, "Зөвхөн админ")
    code = f"{body.grade}{body.name[-1:].upper()}-{secrets.randbelow(9000) + 1000}"
    token = secrets.token_urlsafe(16)
    store.create_class({"class_code": code, "grade": body.grade, "name": body.name,
                        "student_count": body.student_count, "token_hash": _hash(token)})
    return {"class_code": code, "teacher_token": token}


@app.get("/teacher/classes/{class_code}/summary")
def class_summary(cls: dict = Depends(teacher_class)):
    """Bagshiin dashboard: suragch burийн tuluv, ML buleg, ersdel, angiin sul sedvuud."""
    students = store.class_students(cls["class_code"])
    events = store.class_events(cls["class_code"])
    by = _attempts_by_student(events)
    helps = defaultdict(list)
    for e in events:
        if e["type"] == "help":
            helps[e["student_code"]].append({**e["payload"], "ts": e["ts"]})

    out, skill_stats = [], defaultdict(lambda: [0, 0])
    for s in students:
        hist = by.get(s["student_code"], [])
        for a in hist:
            skill_stats[a.get("skill_id", "?")][0] += label(a)
            skill_stats[a.get("skill_id", "?")][1] += 1
        # suuliin 20 oroldlogo burt "tuhain uyed" zagvar yu gej taamaglaj baisan be
        last = hist[-20:]
        start = len(hist) - len(last)
        rows = [make_features(hist[:start + i], a.get("skill_id", ""), a.get("difficulty", 1), a["ts"])
                for i, a in enumerate(last)]
        probs = student_model.predict(rows)
        n = len(hist)
        acc = sum(label(a) for a in hist) / n if n else 0
        p20 = sum(probs) / len(probs) if probs else 0
        has_help = len(helps[s["student_code"]]) > 0
        if n == 0:
            activity = "red"           # ehleegui
        elif has_help:
            activity = "red"           # tuslamj hussen
        else:
            activity = "yellow" if time.time() - hist[-1]["ts"] < 3600 else "green"
        # hicheel hiisen hugatsaa: niit, unuudur (UB tsagaar), suuld haana baisan
        today0 = time.time() - (time.time() + 8 * 3600) % 86400
        last_a = hist[-1] if hist else {}
        out.append({
            "total_sec": round(sum(float(a.get("sec", 0)) for a in hist)),
            "today_sec": round(sum(float(a.get("sec", 0)) for a in hist if a["ts"] >= today0)),
            "last_active": last_a.get("ts"),
            "where": {k: last_a.get(k) for k in ("subject", "chapter", "room")} if hist else None,
            "rooms_played": len({(a.get("subject"), a.get("chapter"), a.get("room")) for a in hist if a.get("room")}),
            "student_code": s["student_code"],
            "nickname": s["nickname"],
            "avatar": _load_avatar(s.get("avatar")),
            "attempts": n,
            "first_try_acc": round(acc, 3),
            "p_last20": round(p20, 3),
            "at_risk": n >= 10 and p20 < 0.5,
            "ml_group": teacher_cluster.group(
                acc, sum(a.get("hints_used", 0) for a in hist) / max(n, 1),
                sum(a.get("attempts", 1) for a in hist) / max(n, 1), p20) if n >= 10 else "unknown",
            "activity": activity,
            "help_requests": helps[s["student_code"]][-5:],
        })

    topics = sorted(
        [{"skill_id": k, "first_try_acc": round(v[0] / v[1], 3), "attempts": v[1]}
         for k, v in skill_stats.items() if v[1] >= 5],
        key=lambda x: x["first_try_acc"])
    # sul = 60%-aas doosh, sain = 60%-aas deesh (neg sedev hoyuland ni orohgui)
    weak = [t for t in topics if t["first_try_acc"] < 0.6]
    strong = [t for t in topics if t["first_try_acc"] >= 0.6][::-1]
    return {
        "class": {k: cls[k] for k in ("class_code", "grade", "name", "student_count")},
        "students": out,
        "weak_topics": weak[:3],
        "strong_topics": strong[:3],
        "at_risk_count": sum(1 for s in out if s["at_risk"]),
        "model": student_model.name,
    }


@app.post("/teacher/classes/{class_code}/ai-report")
def ai_report(cls: dict = Depends(teacher_class)):
    """LLM-eer angiin tailan. Ner ilgeehgui, zuvhun too statistik."""
    s = class_summary(cls)
    stats = {
        "suragchiin_too": len(s["students"]),
        "ersdeltei": s["at_risk_count"],
        "sul_sedvuud": s["weak_topics"],
        "sain_sedvuud": s["strong_topics"],
        "dundaj_zuv_huvi": round(sum(x["first_try_acc"] for x in s["students"]) / max(len(s["students"]), 1), 3),
    }
    try:
        return {"report": llm.ask(llm.class_report_prompt(stats)), "stats": stats}
    except llm.LLMUnavailable as e:
        raise HTTPException(503, f"AI одоогоор ажиллахгүй байна: {e}")


@app.post("/ai/explain")
def ai_explain(body: ExplainIn):
    """Suragch gatsahad (online uyed) LLM tailbar. Hariultiig shuud helehgui."""
    try:
        return {"text": llm.ask(llm.explain_prompt(body.subject, body.question, body.student_answer, body.correct_answer))}
    except llm.LLMUnavailable as e:
        raise HTTPException(503, f"AI одоогоор ажиллахгүй байна: {e}")


# ---------- Teacher Web v2: virtual angi ----------

@app.post("/presence/heartbeat")
def presence_heartbeat(body: HeartbeatIn):
    """Togloom idevhtei baih uyed ~30 sek tutamd ilgeene. Haagdahad state=ended.
    Bagshiin angid online tuluv ZUVHUN uunees tootsoologdono (suuliin uildlees bish)."""
    cls = store.get_class(body.class_code.upper())
    if not cls:
        raise HTTPException(404, "Ангийн код олдсонгүй")
    if not any(s["student_code"] == body.student_code for s in store.class_students(cls["class_code"])):
        raise HTTPException(404, "Сурагч энэ ангид бүртгэлгүй")
    now = time.time()
    store.heartbeat({"session_id": body.session_id, "student_code": body.student_code,
                     "class_code": cls["class_code"], "ts": now,
                     "ended_at": now if body.state == "ended" else None})
    return {"ok": True, "server_time": now}


@app.get("/teacher/classes/{class_code}/classroom")
def classroom(cls: dict = Depends(teacher_class)):
    """Virtual angi: suragch bur (burtgeliin daraallaar), presence, unuudriin hugatsaa, medlegiin onoo, sambar."""
    c = store.class_students(cls["class_code"])
    ev = store.class_events(cls["class_code"])
    out = build_classroom(cls, c, ev, store.class_presence(cls["class_code"]))
    out["board"].update(board_assignment_stats(store, cls, c, ev, out["server_time"]))
    return out


@app.get("/teacher/classes/{class_code}/students/{student_code}")
def student_detail(student_code: str, period: str = "all", cls: dict = Depends(teacher_class)):
    """Neg suragchiin delgerengui. Zuvhun ene bagshiin angiin suragch."""
    st = next((s for s in store.class_students(cls["class_code"]) if s["student_code"] == student_code), None)
    if not st:
        raise HTTPException(404, "Сурагч олдсонгүй")
    if period not in ("day", "week", "month", "all"):
        raise HTTPException(422, "period: day | week | month | all")
    return build_student_detail(st, store.class_events(cls["class_code"]), store.class_presence(cls["class_code"]),
                                period=period)


# ---------- Teacher Web v2: daalgavar (Phase 3) ----------
app.include_router(make_router(store, teacher_class))

# ---------- Teacher Web v2: dashboard (Phase 4) ----------
from . import dashboard as _dashboard  # noqa: E402

app.include_router(_dashboard.make_router(store, teacher_class, student_model))

# ---------- Teacher Web v2: AI tuslah (Phase 5) ----------
from . import ai_assistant as _ai  # noqa: E402

app.include_router(_ai.make_router(store, teacher_class, student_model))

# ---------- Teacher Web v2: burtgel, admin, elselt (Phase 6) ----------
app.include_router(accounts_router(store, auth))

# ---------- Eeljit hicheeliin tuluvluguu uusgegch ----------
from . import lesson_plan as _lesson  # noqa: E402

app.include_router(_lesson.make_router(teacher_class, store, auth))
