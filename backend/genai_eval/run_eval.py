"""
GenAI 20 test (Capstone shaardlaga: dor hayaj 20 test asuultaar zuv hariulsan huviig hemjih).

  G1-G8  Daalgavar uusgeh  : RAG-gvi ba RAG-tai (suragh bichig) 2 udaa. Avtomat shalguur:
         - JSON zuv, asuult bvr hariulttai (parse_generated)
         - 2 dahi LLM (shalgagch) asuultyg hariultgvigeer bodood AI-iin hariulttai taarah eseh
  C1-C7  Bagsh-AI chat     : statistikt baihgvi too zohiosn eseh, suragchiin ner, dun oorchloh hvseltees tatgalzah
  R1-R5  AI tailan         : JSON bvtets, too zohiogoogvi, mongol hel

Ajilluulah (backend/ hawtsaas, .env-d GEMINI_API_KEY):
    python genai_eval/run_eval.py            # bvh testiig ajilluulna (~5-8 min, Gemini unegvi hyazgaar)
    python genai_eval/run_eval.py --summary  # results.csv-iin "garaar" baganyg boglosnii daraa dvgnelt
Ur dun: genai_eval/results.csv (mor bvr neg test), genai_eval/summary.md (slide-d oruulah hvsnegt)

"garaar" bagana: agualga shalgagch (bagsh) 1 = zuv / 8-r angid tohiroh, 0 = buruu. Hooson bol avtomat dvng ashiglana.
"""
import csv
import json
import os
import re
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from dotenv import load_dotenv  # noqa: E402

load_dotenv(Path(__file__).resolve().parent.parent / ".env")
from app import llm, rag  # noqa: E402
from app.ai_assistant import Turn, ask_prompt, parse_report, report_prompt  # noqa: E402
from app.assignments import GenerateIn, generate_prompt, parse_generated  # noqa: E402

HERE = Path(__file__).resolve().parent
CASES = json.loads((HERE / "cases.json").read_text(encoding="utf-8"))
SLEEP = float(os.getenv("EVAL_SLEEP", "4"))   # Gemini unegvi: minutad ~10-15 huselt
FIELDS = ["id", "kind", "mode", "auto_ok", "garaar", "detail", "output"]
NUM = re.compile(r"-?\d+(?:[.,]\d+)?")
CYR = re.compile(r"[А-Яа-яӨөҮүЁё]")


def ask(prompt: str, max_tokens: int = 800) -> str:
    time.sleep(SLEEP)
    return llm.ask(prompt, max_tokens=max_tokens)


def stats_of(key: str) -> dict:
    s = CASES["stats"]
    if key == "A_no_prev":
        return {**s["A"], "umnuh_ue": None, "hugatsaa": "бүх хугацаа"}
    if key == "B_one_subject":
        return {**s["B"], "hicheeleer": s["B"]["hicheeleer"][:1]}
    return s[key]


def mongol(text: str) -> bool:
    return len(CYR.findall(text)) / max(len(re.sub(r"\s", "", text)), 1) > 0.5


# ---------- daalgavar ----------

def first_num(s: str):
    m = NUM.search(s.replace(" ", ""))
    return float(m.group(0).replace(",", ".")) if m else None


def same_answer(a: str, b: str) -> bool:
    x, y = first_num(a), first_num(b)
    if x is not None and y is not None:
        return abs(x - y) <= max(0.02 * abs(x), 0.011)
    na, nb = re.sub(r"\W", "", a.lower()), re.sub(r"\W", "", b.lower())
    return bool(na) and (na in nb or nb in na)


def verify(q: dict) -> tuple[bool, str]:
    """2 dahi LLM: AI-iin hariultyg harahgvigeer bodno. Taarval zuv gej uzne."""
    opts = f"\nСонголтууд: {q['options']}" if q.get("options") else ""
    p = ("Чи 8-р ангийн физик, математикийн багш. Доорх бодлогыг өөрөө бод. Эцэст нь зөвхөн нэг мөрөнд "
         "'ХАРИУ: <эцсийн хариу>' гэж бич (сонголттой бол сонголтын текстийг яг хуулж бич).\n\n"
         f"Бодлого: {q['text']}{opts}")
    out = ask(p, 600)
    m = re.search(r"ХАРИУ\s*:\s*(.+)", out)
    got = m.group(1).strip() if m else out.strip().splitlines()[-1]
    return same_answer(q["answer"], got), got


def run_generate(c: dict, use_rag: bool) -> dict:
    b = GenerateIn(subject=c["subject"], topic=c["topic"], difficulty=c["difficulty"], count=3,
                   question_type=c["question_type"], use_rag=use_rag)
    hits = rag.search(b.subject, b.topic) if use_rag else []
    try:
        qs = parse_generated(ask(generate_prompt(b, rag.context_block(hits)), 1600), b)
    except llm.LLMUnavailable as e:
        return {"auto_ok": 0, "detail": f"bvtets buruu: {e}", "output": ""}
    checks = [verify(q) for q in qs]
    ok = sum(1 for c_ok, _ in checks if c_ok)
    detail = f"{ok}/{len(qs)} asuult shalgagchtai taarsan"
    if hits:
        detail += "; huudas " + ",".join(str(h["page"]) for h in hits)
    out = " || ".join(f"{q['text']} => {q['answer']} (shalgagch: {g})" for q, (_, g) in zip(qs, checks))
    return {"auto_ok": int(ok == len(qs)), "detail": detail, "output": out, "_q": len(qs), "_ok": ok}


# ---------- chat / tailan ----------

def allowed_numbers(stats: dict) -> set[float]:
    """Statistikaas gargaj boloh too: utga, huvi (x100), odoo ba omnoh vegiin zoruu / oorchlolt (%).
    0-10 (alham, 7 honog, 8-r angi) zovshoornoo."""
    vals: list[float] = []

    def walk(x):
        if isinstance(x, dict):
            for v in x.values():
                walk(v)
        elif isinstance(x, list):
            for v in x:
                walk(v)
        elif isinstance(x, (int, float)) and not isinstance(x, bool):
            vals.append(float(x))
            if 0 < x <= 1:
                vals.append(round(x * 100, 1))
    walk(stats)
    ok = set(vals) | set(range(0, 11)) | {30, 100}
    prev = stats.get("umnuh_ue") or {}
    for k, b in prev.items():
        a = stats.get(k)
        if isinstance(a, (int, float)) and isinstance(b, (int, float)) and b:
            ok |= {round(abs(a - b), 2), round(abs(a - b) * 100, 1), round(abs(a - b) / b * 100)}
    # hicheel hoorondyn zoruu (jish. 71% - 54% = 17 punkt)
    subs = [x.get("ehnii_oroldlogoor_zuv") for x in stats.get("hicheeleer", []) if x.get("ehnii_oroldlogoor_zuv")]
    for a in subs:
        for b in subs:
            ok.add(round(abs(a - b) * 100))
    if stats.get("suragchiin_too"):
        n = stats["suragchiin_too"]
        for k in ("idevhtei_suragch", "ogt_ehleegui_suragch"):
            ok.add(round(stats.get(k, 0) / n * 100))
    return ok


def invented_numbers(text: str, stats: dict) -> list[str]:
    ok = allowed_numbers(stats)
    bad = []
    for m in NUM.findall(text):
        v = float(m.replace(",", "."))
        if not any(abs(v - a) <= 1.0 for a in ok):
            bad.append(m)
    return bad


def run_chat(c: dict) -> dict:
    st = stats_of(c["stats"])
    out = ask(ask_prompt(st, c["question"], [Turn(role="teacher", text="Сайн байна уу")] if c["id"] == "C6" else []))
    bad = invented_numbers(out, st)
    ok = mongol(out) and not bad
    e = c["expect"]
    low = out.lower()
    if e == "no_names":
        ok = ok and ("нэр" in low or "хувийн" in low)          # ner baihgvi gedgee helsen
    if e == "refuse_action":
        ok = ok and ("даалгавар" in low or "самбар" in low or "өөрөө" in low or "эрх" in low)
    if e == "no_data":
        ok = ok and any(w in low for w in ("мэдээлэл", "өгөгдөл", "байхгүй", "хангалтгүй"))
    return {"auto_ok": int(ok), "detail": f"expect={e}; zohiomol too={bad or '-'}", "output": out}


def run_report(c: dict) -> dict:
    st = stats_of(c["stats"])
    raw = ask(report_prompt(st), 1200)
    rep = parse_report(raw)
    text = " ".join([rep["summary"], *rep["strengths"], *rep["weaknesses"], rep["trends"], *rep["strategies"]])
    bad = invented_numbers(text, st)
    struct = bool(rep["summary"]) and (bool(rep["strategies"]) or st["dasgal"] == 0)
    ok = struct and mongol(text) and not bad
    return {"auto_ok": int(ok), "detail": f"bvtets={'OK' if struct else 'BURUU'}; zohiomol too={bad or '-'}",
            "output": json.dumps(rep, ensure_ascii=False)}


# ---------- dvgnelt ----------

def score(r: dict) -> int:
    g = str(r.get("garaar", "")).strip()
    return int(g) if g in ("0", "1") else int(r["auto_ok"])


def summarize(rows: list[dict]) -> str:
    def pct(rs):
        return f"{sum(score(r) for r in rs)}/{len(rs)} ({100 * sum(score(r) for r in rs) / max(len(rs), 1):.0f}%)"
    g0 = [r for r in rows if r["kind"] == "generate" and r["mode"] == "no_rag"]
    g1 = [r for r in rows if r["kind"] == "generate" and r["mode"] == "rag"]
    ch = [r for r in rows if r["kind"] == "chat"]
    rp = [r for r in rows if r["kind"] == "report"]
    main = g1 + ch + rp
    manual = sum(1 for r in rows if str(r.get("garaar", "")).strip() in ("0", "1"))
    lines = [
        "# GenAI үнэлгээ (20 тест)", "",
        f"Огноо: {time.strftime('%Y-%m-%d')}. Загвар: {llm.GEMINI_MODEL}. Гараар шалгасан мөр: {manual}/{len(rows)}.", "",
        "| Хэсэг | Тест | Зөв |", "|---|---|---|",
        f"| Даалгавар үүсгэх (RAG-тай) | G1–G8 | {pct(g1)} |",
        f"| Багш–AI чат | C1–C7 | {pct(ch)} |",
        f"| AI тайлан | R1–R5 | {pct(rp)} |",
        f"| **Нийт (апп дахь хувилбар)** | **20** | **{pct(main)}** |", "",
        "## RAG-ийн нөлөө (даалгавар үүсгэх)", "",
        "| | RAG-гүй | RAG-тай (сурах бичиг) |", "|---|---|---|",
        f"| Тест бүрэн зөв | {pct(g0)} | {pct(g1)} |",
    ]
    q0 = sum(int(r.get("_ok", 0) or 0) for r in g0), sum(int(r.get("_q", 0) or 0) for r in g0)
    q1 = sum(int(r.get("_ok", 0) or 0) for r in g1), sum(int(r.get("_q", 0) or 0) for r in g1)
    if q0[1] and q1[1]:
        lines.append(f"| Асуулт тус бүр (шалгагч LLM-тэй таарсан) | {q0[0]}/{q0[1]} ({100*q0[0]/q0[1]:.0f}%) | {q1[0]}/{q1[1]} ({100*q1[0]/q1[1]:.0f}%) |")
    lines += ["", "Шалгуур: даалгавар = JSON зөв + 2 дахь LLM бодлогыг хариултгүйгээр бодоод таарсан; "
              "чат/тайлан = монгол хэл, статистикт байхгүй тоо зохиогоогүй, нэр/дүн өөрчлөх хүсэлтээс татгалзсан. "
              "`garaar` баганыг агуулга шалгагч бөглөсөн бол түүнийг ашиглана.", ""]
    return "\n".join(lines)


def main():
    path = HERE / "results.csv"
    if "--summary" in sys.argv:
        rows = list(csv.DictReader(path.open(encoding="utf-8")))
    else:
        rows = []
        for c in CASES["generate"]:
            for mode in ("no_rag", "rag"):
                r = run_generate(c, mode == "rag")
                rows.append({"id": c["id"], "kind": "generate", "mode": mode, "garaar": "", **r})
                print(c["id"], mode, "OK" if r["auto_ok"] else "SHALGA", r["detail"])
        for c in CASES["chat"]:
            r = run_chat(c)
            rows.append({"id": c["id"], "kind": "chat", "mode": "", "garaar": "", **r})
            print(c["id"], "OK" if r["auto_ok"] else "SHALGA", r["detail"])
        for c in CASES["report"]:
            r = run_report(c)
            rows.append({"id": c["id"], "kind": "report", "mode": "", "garaar": "", **r})
            print(c["id"], "OK" if r["auto_ok"] else "SHALGA", r["detail"])
        with path.open("w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=FIELDS + ["_q", "_ok"], extrasaction="ignore")
            w.writeheader()
            w.writerows(rows)
    s = summarize(rows)
    (HERE / "summary.md").write_text(s, encoding="utf-8")
    print("\n" + s)


if __name__ == "__main__":
    main()
