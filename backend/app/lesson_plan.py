"""
Eeljit hicheeliin tuluvluguu (lesson plan) uusgegch.

Urgal:
  1. Bagsh jiliin tuluvlultuus (surguuliin Excel) negj -> eeljit hicheel songono.
  2. Server: zoriltyn kod, tekst, SB huudsyg katalogoos avna (lesson/math8.json,
     tools/lesson_build.py uusgene) + suraltsahuin udirdamjiin tuhain zoriltyn hesgiig avna
     + suragh bichgiin tuhain huudsuudyg (rag/chunks.jsonl) avna.
  3. Gemini BATLAV-8 hev maygiin JSON-iig buglunu (3 vye shat + 3 tuvshnii daalgavar).
  4. Kod shalgana: minutyn niilber = 40/80, daalgavar bvr eh surwaljtai.
  5. Bagsh webed zasna -> /docx-eer Word file tatna.

AI zuvhun noorog gargana. Noorgiig bagshiin burtgeltei holboj serverd hadgalna (lesson_plans):
negen bagsh ijil hicheeliig olon angid zaadag tul angi bish BAGSHAAR hadgalna, huvaaltsdag
kompyuter deer browser-t uldehgvi.
Suragchiin ner, medeelel LLM ruu ogt ochihgvi: zuvhun hutulburiin tekst.
"""
import io
import json
import re
import time
from functools import lru_cache
from pathlib import Path

from fastapi import APIRouter, Depends, Header, HTTPException
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field

from . import llm, rag

LESSON_DIR = Path(__file__).resolve().parent.parent / "lesson"
CATALOGS = {"math": LESSON_DIR / "math8.json"}

LEVELS = [("knowledge", "Мэдлэг ойлголт"), ("application", "Хэрэглээ, асуудал шийдвэрлэх"), ("thinking", "Сэтгэн бодох")]
# BATLAV-8-iin 3 vye shat. 80 min bol undsen heseg urt
STAGES = {
    40: [("Эхлэл хэсэг /сэдэлжүүлэх/", 10), ("Үндсэн хэсэг /шинэ мэдлэг бүтээх/", 20), ("Төгсгөл хэсэг /дүгнэлт/", 10)],
    80: [("Эхлэл хэсэг /сэдэлжүүлэх/", 15), ("Үндсэн хэсэг /шинэ мэдлэг бүтээх/", 50), ("Төгсгөл хэсэг /дүгнэлт/", 15)],
}


# ---------- schema ----------

class GenerateIn(BaseModel):
    subject: str = Field(default="math", pattern="^(math)$")
    lesson_id: str = Field(min_length=3, max_length=20)
    minutes: int = Field(default=40)
    method: str = Field(default="", max_length=300)       # ж: "5-6 баг, хосоор"
    methods: list[str] = Field(default_factory=list, max_length=8)   # songoson arga zvi (chip)
    note: str = Field(default="", max_length=500)         # bagshiin nemelt hvselt
    use_rag: bool = True

    def method_text(self) -> str:
        ms = [m.strip()[:60] for m in self.methods if m.strip()]
        return (", ".join(ms) or self.method)[:500]


class Task(BaseModel):
    text: str = Field(default="", max_length=1500)
    answer: str = Field(default="", max_length=500)
    source: str = Field(default="", max_length=120)


class Stage(BaseModel):
    name: str = Field(default="", max_length=120)
    minutes: int = Field(default=0, ge=0, le=80)
    teacher: str = Field(default="", max_length=4000)
    student: str = Field(default="", max_length=4000)
    notes: str = Field(default="", max_length=1500)


class Plan(BaseModel):
    subject: str = "math"
    grade: int = 8
    unit: str = Field(default="", max_length=200)
    lesson_no: int = 1
    code: str = Field(default="", max_length=20)
    objective: str = Field(default="", max_length=600)
    topic: str = Field(default="", max_length=200)
    minutes: int = 40
    goal: str = Field(default="", max_length=1000)
    method: str = Field(default="", max_length=500)
    materials: str = Field(default="", max_length=800)
    stages: list[Stage] = Field(default_factory=list, max_length=8)
    tasks: dict[str, list[Task]] = Field(default_factory=dict)
    independent: str = Field(default="", max_length=800)
    homework: str = Field(default="", max_length=800)
    criteria: list[str] = Field(default_factory=list, max_length=8)
    sources: list[dict] = Field(default_factory=list, max_length=10)


class SaveIn(BaseModel):
    plan: Plan


class DocxIn(BaseModel):
    plan: Plan
    approver: str = Field(default="", max_length=80)    # surgaltyn menejeriin ner
    teacher: str = Field(default="", max_length=80)
    class_name: str = Field(default="", max_length=40)


class BatchDocxIn(BaseModel):
    """Hadgalsan olon hicheeliig neg Word file bolgono (hicheel bvr shine huudsand)."""
    lesson_ids: list[str] = Field(min_length=1, max_length=20)
    approver: str = Field(default="", max_length=80)
    teacher: str = Field(default="", max_length=80)
    class_name: str = Field(default="", max_length=40)


# ---------- katalog ----------

@lru_cache(maxsize=4)
def catalog(subject: str) -> dict:
    p = CATALOGS.get(subject)
    if not p or not p.exists():
        raise HTTPException(503, "Жилийн төлөвлөлт ачаалагдаагүй (backend/lesson/math8.json)")
    return json.loads(p.read_text(encoding="utf-8"))


def find_lesson(subject: str, lesson_id: str) -> tuple[dict, dict]:
    for u in catalog(subject)["units"]:
        for l in u["lessons"]:
            if l["id"] == lesson_id:
                return u, l
    raise HTTPException(404, "Ээлжит хичээл олдсонгүй")


def public_catalog(subject: str) -> dict:
    c = catalog(subject)
    units = [{"id": u["id"], "name": u["name"], "area": u["area"], "term": u["term"], "hours": u["hours"],
              "lessons": [{k: l[k] for k in ("id", "no", "code", "objective", "textbook_pages", "week")} for l in u["lessons"]]}
             for u in c["units"]]
    return {"subject": subject, "grade": c["grade"], "source": c["source"], "units": units}


# ---------- RAG ----------

def textbook_pages(subject: str, pages: list[int], query: str, k: int = 3) -> list[dict]:
    """Suragh bichgees zorilttoi hamgiin oir k huudas.
    ANHAAR: surguuliin Excel/udirdamjiin "СБ" huudas ni 2016 onii hevleliinh, manai RAG-iin nom
    (08_matematic.pdf) uur hevlel tul huudas zurj bolno (Пифагор: СБ 77-80 <-> manaid х.101).
    Tiimees tekstiin hailtaar olood, Excel-d zaasan huudas taarval bag zereg davuu erh ugnu."""
    want = set(pages)
    hits = rag.search(subject, query, k * 3)
    for h in hits:
        h["score"] = round(h["score"] + (0.05 if h["page"] in want else 0), 3)
    hits.sort(key=lambda h: -h["score"])
    return sorted(hits[:k], key=lambda h: h["page"])


def guide_text(subject: str, lesson: dict, max_chars: int = 2500) -> str:
    gi = lesson.get("guide", -1)
    if gi is None or gi < 0:
        return ""
    g = catalog(subject)["guide"][gi]
    # kodiin baganiin neg vgiin murnuudiig negtgene
    t = re.sub(r"\n(?=\S{1,14}\s*\n)", " ", g["text"])
    return t[:max_chars]


# ---------- prompt ----------

def build_prompt(b: GenerateIn, unit: dict, lesson: dict, guide: str, pages: list[dict]) -> str:
    stages = STAGES[b.minutes]
    same = [l for l in unit["lessons"] if l["code"] == lesson["code"]] if lesson["code"] else [lesson]
    part = f"{same.index(lesson) + 1}/{len(same)}" if lesson in same else "1/1"
    book = rag.context_block(pages, max_chars=1400) if pages else ""
    stage_txt = "; ".join(f"{n} — {m} минут" for n, m in stages)
    fmt = {
        "topic": "хичээлийн сэдэв (богино)",
        "goal": "Сурах үйл ажиллагааны зорилго (1-2 өгүүлбэр, суралцахуйн зорилтоос)",
        "method": "сургалт явуулах хэлбэр, арга зүй",
        "materials": "хэрэглэгдэхүүн, сурах бичгийн хуудас",
        "stages": [{"name": stages[0][0], "minutes": stages[0][1], "teacher": "Багшийн дэмжлэг: ҮА-1: ...",
                    "student": "Сурагчийн үйл ажиллагаа", "notes": "Ашиглах материал, анхаарах зүйл"}],
        "tasks": {k: [{"text": "бодлого", "answer": "хариу", "source": "СБ х.78 №3 эсвэл AI"}] for k, _ in LEVELS},
        "independent": "Сурагчдын бие даан гүйцэтгэх даалгавар (сурах бичгийн хуудас, дасгалын дугаар)",
        "homework": "Гэрийн даалгавар (сурах бичгийн хуудас, дасгалын дугаар)",
        "criteria": ["Үнэлгээний шалгуур: ... чаддаг эсэх"],
    }
    return (
        "Чи Монгол улсын ерөнхий боловсролын сургуулийн 8-р ангийн математикийн туршлагатай багш. "
        "Доорх мэдээлэлд тулгуурлан ЭЭЛЖИТ ХИЧЭЭЛИЙН ХӨТӨЛБӨР бэлтгэ. Зөвхөн JSON объект буцаа.\n\n"
        f"Нэгж хичээл: {unit['name']}\n"
        f"Суралцахуйн зорилт ({lesson['code'] or 'кодгүй'}): {lesson['objective']}\n"
        f"Энэ зорилтын {part} дэх цаг. Хугацаа: {b.minutes} минут.\n"
        + (f"Сургуулийн жилийн төлөвлөлтөд заасан сурах бичгийн хуудас (өөр хэвлэл байж болно): "
           f"{', '.join(map(str, lesson['textbook_pages']))}\n" if lesson.get("textbook_pages") else "")
        + f"Хичээлийн явц яг {len(stages)} үе шаттай: {stage_txt}. Минутын нийлбэр {b.minutes} байх ёстой.\n"
        + (f"Сургалтын хэлбэр, арга зүй (багш сонгосон, заавал ашигла): {b.method_text()}\n" if b.method_text() else "")
        + (f"Багшийн нэмэлт хүсэлт: {b.note}\n" if b.note else "")
        + "\nШаардлага:\n"
        "- Монгол хэлээр, багшид шууд ашиглахуйц тодорхой бич. Үйл ажиллагааг ҮА-1, ҮА-2 гэж дугаарла.\n"
        "- Багшийн дэмжлэг ба сурагчийн үйл ажиллагаа нь бие биетэйгээ харгалзана (багш асуухад сурагч юу хийх).\n"
        "- Сурах бичгийн жишээ, бодлогыг хуудас, дугаартай нь нэрлэ. Сурах бичигт байхгүй зүйлийг сурах бичигт байна гэж бүү бич.\n"
        "- tasks: knowledge (мэдлэг ойлголт), application (хэрэглээ, асуудал шийдвэрлэх), thinking (сэтгэн бодох) "
        "тус бүр 2-3 бодлого, хариутай. Аль болох доорх сурах бичгийн хуудаснаас сонго (source: \"СБ х.N\"), "
        "өөрөө зохиовол source: \"AI\". Хариу нь баталгаатай зөв байх ёстой.\n"
        "- Сурагчийн нэр, хувийн мэдээлэл бүү оруул. Хөдөөгийн сургуульд ч хийж болох энгийн хэрэглэгдэхүүн санал болго.\n\n"
        f"JSON формат: {json.dumps(fmt, ensure_ascii=False)}\n"
        + (f"\n--- Суралцахуйн удирдамж (Боловсролын хүрээлэн, 2019) ---\n{guide}\n" if guide else "")
        + (f"\n--- Сурах бичиг «Математик VIII» ---\n{book}\n" if book else "")
    )


# ---------- garalt shalgah ----------

def _s(v, n: int) -> str:
    if isinstance(v, list):
        v = "\n".join(str(x) for x in v)
    return str(v or "").strip()[:n]


def parse_plan(text: str, b: GenerateIn, unit: dict, lesson: dict, pages: list[dict]) -> tuple[dict, list[str]]:
    i, j = text.find("{"), text.rfind("}")
    if i < 0 or j <= i:
        raise llm.LLMUnavailable("AI хариулт JSON биш байна, дахин оролдоно уу")
    try:
        raw = json.loads(text[i:j + 1])
    except ValueError:
        raise llm.LLMUnavailable("AI хариултыг уншиж чадсангүй, дахин оролдоно уу")
    warn: list[str] = []
    want = STAGES[b.minutes]
    got = raw.get("stages") if isinstance(raw.get("stages"), list) else []
    stages = []
    for k, (name, mins) in enumerate(want):
        s = got[k] if k < len(got) and isinstance(got[k], dict) else {}
        try:
            m = int(s.get("minutes", mins))
        except (TypeError, ValueError):
            m = mins
        stages.append({"name": _s(s.get("name"), 120) or name, "minutes": max(0, min(m, b.minutes)),
                       "teacher": _s(s.get("teacher"), 4000), "student": _s(s.get("student"), 4000),
                       "notes": _s(s.get("notes"), 1500)})
    # minutyn niilber taarahgvi bol undsen hesgeer tegshilne
    diff = b.minutes - sum(s["minutes"] for s in stages)
    if diff:
        stages[1]["minutes"] = max(0, stages[1]["minutes"] + diff)
        warn.append(f"Үе шатын минутыг {b.minutes} минутад тааруулж засав")
    if any(not s["teacher"] or not s["student"] for s in stages):
        warn.append("Зарим үе шатын багш/сурагчийн үйл ажиллагаа хоосон байна")
    allowed = {p["page"] for p in pages}
    tasks: dict[str, list[dict]] = {}
    for key, _ in LEVELS:
        arr = (raw.get("tasks") or {}).get(key) or []
        out = []
        for t in arr if isinstance(arr, list) else []:
            if isinstance(t, str):
                t = {"text": t}
            if not isinstance(t, dict) or not _s(t.get("text"), 1500):
                continue
            src = _s(t.get("source"), 120)
            m = re.search(r"х\.?\s*(\d{1,3})", src)
            # LLM-d ugugdugui huudas zaasan bol itgehgvi
            if m and int(m.group(1)) not in allowed:
                src = "AI (хуудсыг шалгана уу)"
            elif not m:
                src = "AI"
            out.append({"text": _s(t.get("text"), 1500), "answer": _s(t.get("answer"), 500), "source": src})
        tasks[key] = out[:4]
        if not out:
            warn.append(f"«{dict(LEVELS)[key]}» түвшний даалгавар гарсангүй")
    crit = raw.get("criteria") if isinstance(raw.get("criteria"), list) else [raw.get("criteria")] if raw.get("criteria") else []
    plan = {
        "subject": b.subject, "grade": 8, "unit": unit["name"], "lesson_no": lesson["no"],
        "code": lesson["code"] or "", "objective": lesson["objective"], "minutes": b.minutes,
        "topic": _s(raw.get("topic"), 200) or lesson["objective"][:200],
        "goal": _s(raw.get("goal"), 1000), "method": b.method_text() or _s(raw.get("method"), 500),
        "materials": _s(raw.get("materials"), 800), "stages": stages, "tasks": tasks,
        "independent": _s(raw.get("independent"), 800), "homework": _s(raw.get("homework"), 800),
        "criteria": [_s(c, 300) for c in crit if _s(c, 300)][:8],
        "sources": [{"book": "Математик VIII (2019)", "page": p["page"]} for p in pages],
    }
    return plan, warn


# ---------- AI-gvi zagvar (template) ----------
# Internet, Gemini key baihgvi ved ch ajillana. Zorilt, udirdamjiin "Үйл ажиллагаа", "Жишээ",
# "Багшийн анхаарах зүйл", "Явцын үнэлгээ"-g zadlaad BATLAV hevend tavina. Bagsh daraa ni zasna.

class TemplateIn(BaseModel):
    subject: str = Field(default="math", pattern="^(math)$")
    lesson_id: str = Field(min_length=3, max_length=20)
    minutes: int = Field(default=40)
    methods: list[str] = Field(default_factory=list, max_length=8)
    note: str = Field(default="", max_length=500)


# arga zvi: ner, suragchiin vildel, hereglegdehvvn, ali vil vgend tohiroh
METHODS = [
    {"name": "Хосоор ажиллах", "student": "Хосоороо ярилцаж, бие биенийхээ бодолтыг шалгана", "mat": "", "kw": ["жиш", "харьцуул", "ангил", "шалга"]},
    {"name": "Багаар ажиллах", "student": "4-5 хүний багаар ажиллаж, үр дүнгээ танилцуулна", "mat": "А3 цаас, маркер", "kw": ["тайлбарла", "судал", "загвар", "асуудал"]},
    {"name": "Асуулт хариулт", "student": "Багшийн асуултад хариулж, өөрийн санааг тайлбарлана", "mat": "", "kw": ["тайлбарла", "ойлго", "тодорхойл", "батал"]},
    {"name": "Тархины шуурга", "student": "Санаагаа чөлөөтэй дэвшүүлж, самбарт бичнэ", "mat": "Самбар", "kw": ["асуудал", "арга", "шийд"]},
    {"name": "Бодлого бодох дасгал", "student": "Сурах бичгийн бодлогыг бие даан бодож, хариугаа шалгана", "mat": "", "kw": ["бод", "ол", "тооцоол", "хялбарчил", "шийд", "хувирга"]},
    {"name": "Самбарт бодуулах", "student": "Самбарт гарч бодож, бусад нь алдааг олж засна", "mat": "Самбар", "kw": ["тэмдэглэ", "дүрсэл", "байгуул", "зур", "бич"]},
    {"name": "Жишээгээр тайлбарлах", "student": "Жишээг ажиглаж, дүрмийг өөрсдөө гаргана", "mat": "", "kw": ["дүрэм", "чанар", "томьёо", "теорем"]},
    {"name": "Практик ажил", "student": "Хэмжилт, загвар хийж үр дүнгээ тэмдэглэнэ", "mat": "Шугам, хэмжүүр, загвар", "kw": ["хэмж", "график", "диаграм", "талбай", "эзэлхүүн", "загвар"]},
    {"name": "Харилцан шалгах", "student": "Бие биенийхээ ажлыг шалгуураар үнэлж, санал өгнө", "mat": "Шалгуурын хуудас", "kw": ["жиш", "шалга", "үнэл"]},
    {"name": "Дидактик тоглоом", "student": "Тоглоомын хэлбэрээр даалгавар гүйцэтгэнэ", "mat": "Карт", "kw": ["тоо", "үйлдэл"]},
    {"name": "EduIsland тоглоомын түвшин", "student": "EduIsland апп дээр тухайн сэдвийн түвшинг тоглож дасгална", "mat": "Утас эсвэл таблет (офлайн)", "kw": []},
]
_METHOD = {m["name"]: m for m in METHODS}


def suggest_methods(objective: str, k: int = 5) -> list[str]:
    o = objective.lower()
    scored = []
    for n, m in enumerate(METHODS):
        sc = sum(1 for w in m["kw"] if w in o)
        scored.append((-sc, n, m["name"]))
    scored.sort()
    out = [name for sc, _, name in scored if sc < 0][:k]
    for name in ("Хосоор ажиллах", "Бодлого бодох дасгал", "Асуулт хариулт"):   # angiin vndsen arga
        if len(out) < k and name not in out:
            out.append(name)
    return out[:k]


def _flat(t: str) -> str:
    return re.sub(r"\s+", " ", t or "").strip()


def _cut(t: str, n: int) -> str:
    t = _flat(t)
    if len(t) <= n:
        return t
    c = t[:n].rsplit(" ", 1)[0]
    return c.rstrip(" ,.;:") + "…"


def _readable(t: str) -> bool:
    """PDF-ees garsan tomiyo evdersen murniig ylgana: kirill vseg bagahan bol hayana."""
    t = t.replace(" ", "")
    if len(t) < 12:
        return False
    return sum(ch.isalpha() and "а" <= ch.lower() <= "ө" or ch.lower() in "үөё" for ch in t) / len(t) > 0.55


_STOP = r"(?=Үйл\s*ажиллагаа\s*\d|Жишээ\s*\d|Багшийн\s+анхаарах|Явцын\s+үнэлгээ|Нэмэлт\s+даалгавар|Сурах\s+бичиг\s*:|Асуулт\s*:|$)"


def guide_parts(subject: str, lesson: dict) -> dict:
    gi = lesson.get("guide", -1)
    if gi is None or gi < 0:
        return {"acts": [], "examples": [], "attention": "", "assess": []}
    t = catalog(subject)["guide"][gi]["text"]
    acts = []
    for m in re.finditer(r"Үйл\s*ажиллагаа\s*(\d+)\s*[.:]\s*(.+?)" + _STOP, t, re.S):
        a = _flat(m.group(2))
        # PDF-iin 2 bagana niilj daraagiin garchig (tom vseg) orj irvel tasalna
        c = re.search(r"(?<=[а-яөүё,]) (?=[А-ЯӨҮЁ][а-яөүё])", a[10:])
        if c:
            a = a[:10 + c.start()]
        a = _cut(a, 90)
        # tomiyogoor ehelsen (evdersen) garchgiig hayana
        if len(a) > 3 and re.match(r"[А-ЯӨҮЁа-яөүё]", a) and _readable(a[:60] + " " * 0):
            acts.append(a)
    examples = []
    for m in re.finditer(r"Жишээ\s*(\d+)\s*[.:]\s*(.+?)" + _STOP, t, re.S):
        txt = _flat(m.group(2))
        if _readable(txt[:160]):
            examples.append({"no": int(m.group(1)), "text": _cut(txt, 220)})
    m = re.search(r"Багшийн\s+анхаарах\s+зүйл\s*[.:]?\s*(.+?)" + _STOP, t, re.S)
    attention = _cut(m.group(1), 220) if m and _readable(m.group(1)[:200]) else ""
    assess = []
    m = re.search(r"Явцын\s+үнэлгээ\s*:?(.+?)(?=Нэмэлт|Сурах\s+бичиг|Үйл\s*ажиллагаа|$)", t, re.S)
    if m:
        for part in re.split(r"[–•-]\s+|\s\d{1,2}\.\s", " " + m.group(1)):
            part = re.sub(r"\s+\d{1,3}\s*$", "", _flat(part)).strip(" .,;")
            if 3 <= len(part.split()) and len(part) <= 160 and _readable(part):
                assess.append(part)
    return {"acts": acts, "examples": examples, "attention": attention, "assess": assess[:4]}


def _objective_items(obj: str) -> list[str]:
    """Zoriltyg vil vg (-х)-eer zadlana: "A-g tэмдэглэх, жиших" -> ["A-g тэмдэглэх", "A-g жиших"].
    Taslal ni zaaval vil vgiin tusgaarlagch bish ("төгсгөлгүй, үет бутархай") tul -х-eer duussan hesgeer l taslana."""
    obj = re.sub(r"\(\s*[CС]Б[^)]*\)", "", obj).strip(" .")
    raw = [p.strip() for p in re.split(r",| ба ", obj) if p.strip()]
    parts, buf = [], ""
    for p in raw:
        buf = f"{buf}, {p}" if buf else p
        if buf.endswith("х"):
            parts.append(buf)
            buf = ""
    if buf:
        parts = parts[:-1] + [f"{parts[-1]}, {buf}"] if parts else [buf]
    out = []
    head = parts[0].rsplit(" ", 1)[0] if parts and " " in parts[0] else ""
    for k, p in enumerate(parts):
        out.append(p if k == 0 or " " in p else f"{head} {p}".strip())
    return out[:4] or [obj]


def template_plan(b: TemplateIn) -> tuple[dict, list[str], list[dict]]:
    if b.minutes not in STAGES:
        raise HTTPException(422, "Хугацаа 40 эсвэл 80 минут")
    unit, lesson = find_lesson(b.subject, b.lesson_id)
    gp = guide_parts(b.subject, lesson)
    warn: list[str] = []
    obj = re.sub(r"\(\s*[CС]Б[^)]*\)", "", lesson["objective"]).strip(" .")
    items = _objective_items(lesson["objective"])
    pages = lesson.get("textbook_pages") or []
    pg = f"х.{pages[0]}" + (f"–{pages[-1]}" if len(pages) > 1 else "") if pages else ""
    methods = [m for m in b.methods if m.strip()][:8] or suggest_methods(lesson["objective"], 3)

    # neg kodtoi olon tsag bol udirdamjiin vil ajillagaag tsagaar huvaana
    same = [l for l in unit["lessons"] if lesson["code"] and l["code"] == lesson["code"]] or [lesson]
    part, nparts = same.index(lesson) if lesson in same else 0, len(same)
    acts, exs = gp["acts"], gp["examples"]
    if nparts > 1 and len(acts) >= nparts:
        per = -(-len(acts) // nparts)
        acts = acts[part * per:(part + 1) * per]
    if nparts > 1 and len(exs) >= nparts:
        per = -(-len(exs) // nparts)
        exs = exs[part * per:(part + 1) * per]
    if not acts:
        acts = [f"{it[0].upper()}{it[1:]}" for it in items]
        warn.append("Удирдамжаас үйл ажиллагаа олдсонгүй, зорилтоос гаргав")

    st_names = STAGES[b.minutes]
    student_of = [(_METHOD.get(m) or {"student": f"{m} аргаар ажиллана"})["student"] for m in methods]
    n = 1
    t1 = [f"ҮА-{n}: Өмнөх хичээлээр үзсэн ойлголтыг асуултаар сэргээнэ."]
    s1 = ["Өмнөх мэдлэгээ санаж, асуултад хариулна."]
    n += 1
    t1.append(f"ҮА-{n}: Хичээлийн зорилгыг танилцуулна: «{obj}».")
    s1.append("Хичээлийн зорилгыг сонсож, юу сурахаа тодорхойлно.")
    t2, s2 = [], []
    for k, a in enumerate(acts):
        n += 1
        ex = exs[k] if k < len(exs) else None
        t2.append(f"ҮА-{n}: {a}" + (f" (Удирдамжийн жишээ {ex['no']})" if ex else "") + ".")
        s2.append(f"ҮА-{n}: {student_of[k % len(student_of)]}.")
    n += 1
    t3 = [f"ҮА-{n}: Бие даан гүйцэтгэх даалгавар өгч, явцыг ажиглана.",
          f"ҮА-{n + 1}: Хичээлийг дүгнэж, гэрийн даалгавар өгнө."]
    s3 = ["Бие даан даалгавар гүйцэтгэж, хариугаа шалгана.", "Өнөөдөр юу сурснаа нэг өгүүлбэрээр хэлнэ."]
    mats = [f"«Математик VIII» сурах бичиг {pg}".strip(), "самбар"]
    mats += [(_METHOD.get(m) or {}).get("mat", "") for m in methods]
    stages = [
        {"name": st_names[0][0], "minutes": st_names[0][1], "teacher": "\n".join(t1), "student": "\n".join(s1), "notes": ""},
        {"name": st_names[1][0], "minutes": st_names[1][1], "teacher": "\n".join(t2), "student": "\n".join(s2),
         "notes": gp["attention"] or ", ".join(methods)},
        {"name": st_names[2][0], "minutes": st_names[2][1], "teacher": "\n".join(t3), "student": "\n".join(s3), "notes": ""},
    ]
    # daalgavar: udirdamjiin jishee -> medleg/hereglee, SB huudas -> setgen bodoh. Hariug bagsh buglunu
    book = f"СБ {pg}" if pg else "Сурах бичиг"
    tasks = {
        "knowledge": [{"text": e["text"], "answer": "", "source": f"Удирдамж, жишээ {e['no']}"} for e in exs[:2]]
        or [{"text": f"{items[0][0].upper()}{items[0][1:]} энгийн жишээ (сурах бичгээс)", "answer": "", "source": book}],
        "application": [{"text": e["text"], "answer": "", "source": f"Удирдамж, жишээ {e['no']}"} for e in exs[2:4]]
        or [{"text": f"{book}-ийн дасгалаас амьдралд холбогдох бодлого сонгоно", "answer": "", "source": book}],
        "thinking": [{"text": f"«{items[-1]}» аргаа тайлбарлаж, өөр аргаар шалгах даалгавар", "answer": "", "source": "Багш"}],
    }
    if not exs:
        warn.append("Удирдамжийн жишээ уншигдахгүй байна. Даалгаврыг сурах бичгээс нөхөж бичнэ үү")
    warn.append("Загвараар гаргасан ноорог: даалгаврын хариу болон дэлгэрэнгүйг багш бөглөнө")
    goal = f"Сурагчид {obj[0].lower()}{obj[1:]} чадвартай болно."
    plan = {
        "subject": b.subject, "grade": 8, "unit": unit["name"], "lesson_no": lesson["no"], "code": lesson["code"] or "",
        "objective": lesson["objective"], "minutes": b.minutes, "topic": _cut(obj, 200), "goal": goal[:1000],
        "method": ", ".join(methods)[:500], "materials": ", ".join(x for x in mats if x)[:800],
        "stages": stages, "tasks": tasks,
        "independent": f"{book}-ийн дасгалуудаас сонгож бие даан гүйцэтгэнэ." if pages else "",
        "homework": f"{book}-ийн үлдсэн дасгалууд." if pages else "",
        "criteria": (gp["assess"] or [f"{i[0].upper()}{i[1:]} чадвартай болсон эсэх" for i in items])[:8],
        "sources": [{"book": "Математик VIII (2019)", "page": p} for p in pages[:10]],
    }
    if b.note:
        plan["stages"][1]["notes"] = _cut((plan["stages"][1]["notes"] + " · " if plan["stages"][1]["notes"] else "") + "Багшийн тэмдэглэл: " + b.note, 1500)
    srcs = ([{"book": "Суралцахуйн удирдамж VIII (2019)", "page": None, "chapter": lesson["code"]}] if lesson.get("guide", -1) not in (None, -1) else [])
    srcs += [{"book": "Математик VIII (2019)", "page": p, "chapter": unit["name"]} for p in pages[:5]]
    return plan, warn, srcs


# ---------- Word (.docx) ----------

def build_docx(d: DocxIn) -> bytes:
    return build_docx_many([d.plan], d.approver, d.teacher, d.class_name)


def build_docx_many(plans: list[Plan], approver: str = "", teacher: str = "", class_name: str = "") -> bytes:
    """Neg buyu olon tuluvluguug neg Word file-d. Hicheel bvr shine huudasnaas ehelne."""
    from docx import Document
    from docx.enum.table import WD_TABLE_ALIGNMENT
    from docx.enum.text import WD_ALIGN_PARAGRAPH
    from docx.oxml import OxmlElement
    from docx.oxml.ns import qn
    from docx.shared import Cm, Pt

    doc = Document()
    sec = doc.sections[0]
    sec.page_width, sec.page_height = Cm(21), Cm(29.7)
    for side in ("left_margin", "right_margin"):
        setattr(sec, side, Cm(2))
    sec.top_margin = sec.bottom_margin = Cm(1.5)
    st = doc.styles["Normal"]
    st.font.name = "Times New Roman"
    st.font.size = Pt(11)
    st.element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")

    def para(text="", bold=False, size=None, align=None, after=2):
        par = doc.add_paragraph()
        par.paragraph_format.space_after = Pt(after)
        if align:
            par.alignment = align
        if text:
            r = par.add_run(text)
            r.bold = bold
            if size:
                r.font.size = Pt(size)
        return par

    def label(lbl, value):
        par = para()
        par.add_run(lbl + ": ").bold = True
        par.add_run(value or "")

    def shade(cell, color="DCE6F5"):
        tcpr = cell._tc.get_or_add_tcPr()
        sh = OxmlElement("w:shd")
        sh.set(qn("w:val"), "clear")
        sh.set(qn("w:color"), "auto")
        sh.set(qn("w:fill"), color)
        tcpr.append(sh)

    def cell_text(cell, text, bold=False):
        cell.text = ""
        lines = (text or "").split("\n")
        par = cell.paragraphs[0]
        for k, line in enumerate(lines):
            if k:
                par = cell.add_paragraph()
            par.paragraph_format.space_after = Pt(1)
            # "ҮА-1:" gesen ehlel-iig tod bolgono
            m = re.match(r"^(ҮА-\d+\s*:?)(.*)$", line)
            if m:
                par.add_run(m.group(1)).bold = True
                par.add_run(m.group(2)).bold = bold
            else:
                par.add_run(line).bold = bold

    def set_widths(table, ws):
        # Word, LibreOffice hoyuland ajillahyn tuld grid bolon nvd bvrt urgun ugnu
        table.autofit = False
        for col, w in zip(table.columns, ws):
            col.width = w
        for row in table.rows:
            for c, w in zip(row.cells, ws):
                c.width = w

    def write_plan(p: Plan):
        # BATLAV toloi
        para("БАТЛАВ:", bold=True, align=WD_ALIGN_PARAGRAPH.RIGHT, after=0)
        para(f"СУРГАЛТЫН МЕНЕЖЕР {'.' * 10} {approver or '.' * 14}", bold=True, align=WD_ALIGN_PARAGRAPH.RIGHT, after=8)
        para(f"Ээлжит хичээлийн хөтөлбөр-{p.lesson_no}", bold=True, size=13, align=WD_ALIGN_PARAGRAPH.CENTER, after=6)
        if teacher or class_name:
            label("Багш, анги", " · ".join(x for x in (teacher, class_name) if x))
        label("Нэгж хичээл", p.unit)
        label("Суралцахуйн зорилт", f"{p.code} {p.objective}".strip())
        par = para()
        par.add_run("Хичээлийн сэдэв: ").bold = True
        par.add_run(p.topic + "\t\t")
        par.add_run("Судлах хугацаа: ").bold = True
        par.add_run(f"{p.minutes} минут")
        label("Сурах үйл ажиллагааны зорилго", p.goal)
        label("Сургалт явуулах хэлбэр, арга зүй", p.method)
        if p.materials:
            label("Хэрэглэгдэхүүн", p.materials)

        # Tuluvlult hvsnegt
        t = doc.add_table(rows=2, cols=4)
        t.style = "Table Grid"
        t.alignment = WD_TABLE_ALIGNMENT.CENTER
        widths = [Cm(3.2), Cm(6.4), Cm(5.0), Cm(2.4)]
        top = t.rows[0].cells[0].merge(t.rows[0].cells[3])
        cell_text(top, "Төлөвлөлт", bold=True)
        top.paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
        shade(top)
        for c, h in zip(t.rows[1].cells, ["Үйлийн алхам, цаг төлөвлөлт", "Багшийн дэмжлэг", "Сурагчийн үйл ажиллагаа",
                                          "Ашиглах материал, анхаарах зүйл"]):
            cell_text(c, h, bold=True)
            shade(c, "EEF3FB")
        for s in p.stages:
            row = t.add_row().cells
            cell_text(row[0], f"{s.name}\n{s.minutes} минут", bold=True)
            cell_text(row[1], s.teacher)
            cell_text(row[2], s.student)
            cell_text(row[3], s.notes)
        set_widths(t, widths)

        # Jishig daalgavar
        para()
        para("Жишиг даалгавар", bold=True, size=12, after=4)
        t2 = doc.add_table(rows=1, cols=3)
        t2.style = "Table Grid"
        for c, h in zip(t2.rows[0].cells, ["Түвшин", "Даалгавар", "Хариу / эх сурвалж"]):
            cell_text(c, h, bold=True)
            shade(c, "EEF3FB")
        for key, name in LEVELS:
            items = p.tasks.get(key, [])
            row = t2.add_row().cells
            cell_text(row[0], name, bold=True)
            cell_text(row[1], "\n".join(f"{k + 1}. {x.text}" for k, x in enumerate(items)))
            cell_text(row[2], "\n".join(f"{k + 1}. {x.answer} ({x.source})" for k, x in enumerate(items)))
        set_widths(t2, [Cm(3.2), Cm(9.6), Cm(4.2)])
        para()
        if p.independent:
            label("Сурагчдын бие даан гүйцэтгэх даалгавар", p.independent)
        label("Гэрийн даалгавар", p.homework)
        if p.criteria:
            para("Үнэлгээний шалгуур:", bold=True)
            for c in p.criteria:
                para("• " + c)
        if p.sources:
            label("Эх сурвалж", "«Математик VIII» сурах бичиг, х." + ", ".join(str(s.get("page")) for s in p.sources)
                  + "; Суралцахуйн удирдамж, VIII анги (2019)")
        para()
        para("Засах, сайжруулах: " + "." * 110)
        para("." * 140)

    for k, p in enumerate(plans):
        if k:
            doc.add_page_break()
        write_plan(p)
    buf = io.BytesIO()
    doc.save(buf)
    return buf.getvalue()


_LAT = dict(zip("абвгдеёжзийклмноөпрстуүфхцчшщъыьэюя",
                ["a", "b", "v", "g", "d", "e", "yo", "j", "z", "i", "i", "k", "l", "m", "n", "o", "u", "p", "r", "s", "t",
                 "u", "v", "f", "h", "ts", "ch", "sh", "sh", "", "y", "", "e", "yu", "ya"]))


def docx_name(p: Plan) -> str:
    """HTTP header-t zuvhun latin vseg orno: 8.6г -> Eeljit_8_6g_1.docx"""
    code = "".join(_LAT.get(ch, ch) for ch in (p.code or "hicheel").lower())
    base = f"Eeljit_{code}_{p.lesson_no}".replace(".", "_")
    return re.sub(r"[^A-Za-z0-9_\-]", "_", base) + ".docx"


# ---------- router ----------

def make_router(teacher_class, store=None, auth=None) -> APIRouter:
    r = APIRouter()

    def owner_of(cls: dict, authorization: str) -> str:
        """Noorog ezemshigch: bagshiin burtgel bol teacher_id, huuchin angiin tulhuur bol angi."""
        u = auth.user_from_token(authorization.removeprefix("Bearer ").strip()) if auth else None
        return f"t:{u['teacher_id']}" if u else f"c:{cls['class_code']}"

    def need_store():
        if store is None:
            raise HTTPException(503, "Хадгалах сан тохируулаагүй")
        return store

    @r.get("/teacher/classes/{class_code}/lesson-plans/saved")
    def list_saved(cls: dict = Depends(teacher_class), authorization: str = Header(default="")):
        rows = need_store().select("lesson_plans", {"owner": owner_of(cls, authorization)}, "updated_at", desc=True)
        return [{k: x.get(k) for k in ("lesson_id", "code", "topic", "updated_at")} for x in rows]

    @r.get("/teacher/classes/{class_code}/lesson-plans/saved/{lesson_id}")
    def get_saved(lesson_id: str, cls: dict = Depends(teacher_class), authorization: str = Header(default="")):
        rows = need_store().select("lesson_plans", {"plan_id": f"{owner_of(cls, authorization)}|{lesson_id}"})
        if not rows:
            raise HTTPException(404, "Хадгалсан ноорог алга")
        return {"plan": rows[0]["plan"], "updated_at": rows[0]["updated_at"]}

    @r.put("/teacher/classes/{class_code}/lesson-plans/saved/{lesson_id}")
    def save(lesson_id: str, body: SaveIn, cls: dict = Depends(teacher_class), authorization: str = Header(default="")):
        find_lesson(body.plan.subject, lesson_id)     # baihgvi hicheel bol 404
        owner = owner_of(cls, authorization)
        now = time.time()
        need_store().upsert("lesson_plans", {
            "plan_id": f"{owner}|{lesson_id}", "owner": owner, "lesson_id": lesson_id, "subject": body.plan.subject,
            "code": body.plan.code, "topic": body.plan.topic[:200], "plan": body.plan.model_dump(), "updated_at": now,
        }, "plan_id")
        return {"ok": True, "updated_at": now}

    @r.delete("/teacher/classes/{class_code}/lesson-plans/saved/{lesson_id}")
    def delete_saved(lesson_id: str, cls: dict = Depends(teacher_class), authorization: str = Header(default="")):
        need_store().delete("lesson_plans", "plan_id", f"{owner_of(cls, authorization)}|{lesson_id}")
        return {"ok": True}

    @r.get("/teacher/classes/{class_code}/lesson-plans/catalog")
    def get_catalog(subject: str = "math", cls: dict = Depends(teacher_class)):
        if subject not in CATALOGS:
            raise HTTPException(422, "Одоогоор зөвхөн математик")
        return public_catalog(subject)

    @r.post("/teacher/classes/{class_code}/lesson-plans/generate")
    def generate(b: GenerateIn, cls: dict = Depends(teacher_class)):
        if b.minutes not in STAGES:
            raise HTTPException(422, "Хугацаа 40 эсвэл 80 минут")
        unit, lesson = find_lesson(b.subject, b.lesson_id)
        query = f"{lesson['objective']} {unit['name']}"
        pages = textbook_pages(b.subject, lesson.get("textbook_pages", []), query) if b.use_rag else []
        guide = guide_text(b.subject, lesson) if b.use_rag else ""
        prompt = build_prompt(b, unit, lesson, guide, pages)
        try:
            text = llm.ask(prompt, max_tokens=6000, json_mode=True)
            plan, warn = parse_plan(text, b, unit, lesson, pages)
        except llm.LLMUnavailable as e:
            raise HTTPException(503, f"AI одоогоор ажиллахгүй байна: {e}")
        return {"plan": plan, "warnings": warn,
                "sources": rag.sources(b.subject, pages) + ([{"book": "Суралцахуйн удирдамж VIII (2019)", "page": None,
                                                               "chapter": lesson["code"]}] if guide else [])}

    @r.get("/teacher/classes/{class_code}/lesson-plans/methods")
    def methods(lesson_id: str = "", subject: str = "math", cls: dict = Depends(teacher_class)):
        sug = suggest_methods(find_lesson(subject, lesson_id)[1]["objective"]) if lesson_id else []
        return {"suggested": sug, "all": [m["name"] for m in METHODS]}

    @r.post("/teacher/classes/{class_code}/lesson-plans/template")
    def from_template(b: TemplateIn, cls: dict = Depends(teacher_class)):
        plan, warn, srcs = template_plan(b)
        return {"plan": Plan(**plan).model_dump(), "warnings": warn, "sources": srcs}

    @r.post("/teacher/classes/{class_code}/lesson-plans/docx-batch")
    def to_docx_batch(d: BatchDocxIn, cls: dict = Depends(teacher_class), authorization: str = Header(default="")):
        owner = owner_of(cls, authorization)
        plans = []
        for lid in dict.fromkeys(d.lesson_ids):     # davhardlgvi, daraallaa hadgalna
            rows = need_store().select("lesson_plans", {"plan_id": f"{owner}|{lid}"})
            if rows:
                plans.append(Plan(**rows[0]["plan"]))
        if not plans:
            raise HTTPException(404, "Сонгосон хичээлүүдэд хадгалсан төлөвлөгөө алга")
        data = build_docx_many(plans, d.approver, d.teacher, d.class_name)
        codes = sorted({p.code for p in plans if p.code})
        name = docx_name(plans[0]).replace(".docx", "") + (f"_{len(plans)}hicheel" if len(plans) > 1 else "") + ".docx"
        return StreamingResponse(io.BytesIO(data),
                                 media_type="application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                                 headers={"Content-Disposition": f'attachment; filename="{name}"', "X-Lesson-Count": str(len(plans)),
                                          "X-Lesson-Codes": ",".join(docx_name(Plan(code=c)).split("_")[1] for c in codes)[:200]})

    @r.post("/teacher/classes/{class_code}/lesson-plans/docx")
    def to_docx(d: DocxIn, cls: dict = Depends(teacher_class)):
        data = build_docx(d)
        return StreamingResponse(io.BytesIO(data),
                                 media_type="application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                                 headers={"Content-Disposition": f'attachment; filename="{docx_name(d.plan)}"'})

    return r
