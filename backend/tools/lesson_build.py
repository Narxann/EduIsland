"""
Eeljit hicheeliin tuluvluguund heregtei medlegiin san beltgeh (neg udaa ajilluulna).

Oroltyn 2 file (backend/lesson/src/):
  - jil_math8.xlsx       : surguuliin 8-r angiin matematikiin jiliin tuluvlult (bagshaas)
  - udirdamj_math8.pdf   : "Suraltsahuin udirdamj, VIII angi" (Bolovsroliin hureelen, 2019)
Garalt: backend/lesson/math8.json
  - units   : negj -> eeljit hicheel bvr (1 tsag = 1 eeljit), zoriltyn kod, SB huudas
  - guide   : udirdamjiin zorilt bvriin vil ajillagaa, bagshiin anhaarah zvil, huudas

Ajilluulah (backend/ hawtsaas):  python tools/lesson_build.py
Heregtei: openpyxl, pypdf, scikit-learn
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "lesson" / "src"
OUT = ROOT / "lesson" / "math8.json"

CODE_RE = re.compile(r"^\s*(8\.\d{1,2}[а-яё])\.?\s*$|^\s*(8\.\d{1,2}[а-яё])\.?\s+\S", re.M)
PAGES_RE = re.compile(r"\d{1,3}(?:\s*[-–]\s*\d{1,3})?")


def pages_from(s: str) -> list[int]:
    """ "6 - 7, 25" -> [6, 7, 25] """
    out = []
    for m in PAGES_RE.finditer(s):
        a = m.group().replace("–", "-").replace(" ", "")
        if "-" in a:
            x, y = a.split("-")
            x, y = int(x), int(y)
            if len(str(y)) < len(str(x)):      # "137-39" -> 137-139
                y = int(str(x)[: len(str(x)) - len(str(y))] + str(y))
            if 0 < x <= y <= x + 15:
                out += list(range(x, y + 1))
        else:
            out.append(int(a))
    return sorted({p for p in out if 1 <= p <= 260})


# ---------- 1. jiliin tuluvlult (Excel) ----------

def read_year_plan(path: Path) -> dict:
    import openpyxl

    wb = openpyxl.load_workbook(path)
    ws = wb.active
    # merged nvdiig doosh ni buglunu (ulirall, 7 honog, negj, ...)
    for rng in list(ws.merged_cells.ranges):
        v = ws.cell(rng.min_row, rng.min_col).value
        ws.unmerge_cells(str(rng))
        for row in ws.iter_rows(min_row=rng.min_row, max_row=rng.max_row, min_col=rng.min_col, max_col=rng.max_col):
            for c in row:
                c.value = v
    title = str(ws.cell(1, 1).value or "").strip()
    units: list[dict] = []
    last = {"term": None, "week": None, "area": None, "unit": None, "code": None}
    for r in range(3, ws.max_row + 1):
        vals = [ws.cell(r, c).value for c in range(1, 9)]
        term, week, area, unit, unit_hours, code, text, hours = vals
        if text is None and code is None:
            continue
        if not isinstance(hours, (int, float)):
            continue
        term = term or last["term"]
        week = week if isinstance(week, (int, float)) else last["week"]
        area = (area or last["area"] or "").strip()
        unit = re.sub(r"\s+", " ", str(unit or last["unit"] or "")).strip()
        code = str(code).strip() if code else None
        if code and not re.match(r"^8\.\d{1,2}[а-яё]$", code):
            code = None
        text = re.sub(r"\s+", " ", str(text or "")).strip()
        if not code and re.match(r"^(Бататгал|Шалгалт|Давтлага)", text):
            unit = "Давтлага, бататгал"
        last.update(term=term, week=week, area=area, unit=unit, code=code)
        sb = re.search(r"\(\s*СБ\s*([^)]*)\)(.*)$", text)
        pages = pages_from(sb.group(1) + " " + sb.group(2)) if sb else []
        clean = re.sub(r"\(\s*СБ[^)]*\).*$", "", text).strip(" ,")
        if not units or units[-1]["name"] != unit:
            units.append({"id": f"u{len(units) + 1}", "name": unit,
                          "area": area, "term": str(term).strip(), "hours": 0, "lessons": []})
        u = units[-1]
        for _ in range(int(hours)):
            u["lessons"].append({"id": f'{u["id"]}-{len(u["lessons"]) + 1}', "no": len(u["lessons"]) + 1, "code": code, "objective": clean,
                                 "textbook_pages": pages, "week": int(week) if week else None})
        u["hours"] += int(hours)
    return {"title": title, "units": units}


# ---------- 2. suraltsahuin udirdamj (PDF) ----------

def clean_text(s: str) -> str:
    s = re.sub(r"[\uf000-\uf8ff]", " ", s)          # tomiyoonii unshigdahgvi temdegt
    s = re.sub(r"[ \t]+", " ", s)
    s = re.sub(r"\n\s*\n+", "\n", s)
    return s.strip()


def read_guide(path: Path) -> list[dict]:
    from pypdf import PdfReader

    full = "\n".join((p.extract_text() or "") for p in PdfReader(str(path)).pages)
    # biyiin heseg "I БҮЛЭГ"-ees ehelne (umnuh ni hураангуй hvsnegt)
    start = full.find("I БҮЛЭГ")
    body = full[start:]
    heads = [(m.start(), m.group(1) or m.group(2)) for m in CODE_RE.finditer(body)]
    chunks = []
    for i, (pos, code) in enumerate(heads):
        end = heads[i + 1][0] if i + 1 < len(heads) else len(body)
        chunks.append({"codes": [code], "text": body[pos:end]})
    # "Үйл ажиллагаа"-gvi jijig heseg = kodiin baganiin tasархай -> daraagiinhtai negtgene
    merged = []
    carry = []
    for c in chunks:
        if "Үйл ажиллагаа" not in c["text"] and len(c["text"]) < 400:
            carry.append(c)
            continue
        merged.append({"codes": [x["codes"][0] for x in carry] + c["codes"],
                       "text": "".join(x["text"] for x in carry) + c["text"]})
        carry = []
    out = []
    for c in merged:
        # bvlgiin garchig, "Хүрэх үр дүн" ni daraagiin bvlgiin ehend baidag tul taslana
        t = re.split(r"\n[IVX]+ БҮЛЭГ\.", c["text"])[0]
        t = re.split(r"\n(?:АЛГЕБР|ГЕОМЕТР|МАГАДЛАЛ, СТАТИСТИК|ТОО ТООЛОЛ)\s*\n", t)[0]
        pages = []
        for m in re.finditer(r"Хуудас", t):
            # "Хуудас 103 –\n105, 112" : zuraasny daraah mur shiljiltiig negtgene
            tail = re.sub(r"([-–])[ \t]*\r?\n[ \t]*", r"\1", t[m.end():m.end() + 40]).lstrip()
            tail = re.match(r"[\d \t\-–,]*", tail.split("\n")[0]).group()
            pages += pages_from(tail)
        book = "VIII"
        out.append({"codes": c["codes"], "text": clean_text(t)[:6000], "pages": sorted(set(pages)), "book": book})
    # bvleg bvriin "Хүрэх үр дүн"
    outcomes = []
    for m in re.finditer(r"([IVX]+) БҮЛЭГ\.\s*([^\n]+)\n(?:[\d.]+\s*[^\n]*\n)?Хүрэх үр дүн[.:]?\s*(.+?)(?=\nСуралцахуйн)", body, re.S):
        outcomes.append({"chapter": m.group(1), "name": m.group(2).strip(), "outcome": re.sub(r"\s+", " ", m.group(3)).strip()})
    return out, outcomes


def match_guide(year: dict, guide: list[dict]) -> dict[str, int]:
    """Excel-iin zorilt bvrt udirdamjiin hesgiig olno.
    Udirdamjiin kod zarimdaa buruu (8.6б <-> 8.5б) tul tekstiin tuslamjtai tulgana."""
    from sklearn.feature_extraction.text import TfidfVectorizer

    heads = [g["text"][:700] for g in guide]
    vec = TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), sublinear_tf=True)
    mat = vec.fit_transform(heads)
    res = {}
    for u in year["units"]:
        for l in u["lessons"]:
            if not l["code"] or l["code"] in res:
                continue
            sc = (mat @ vec.transform([l["objective"]]).T).toarray().ravel()
            # ijil kodtoi heseg baival bonus
            for i, g in enumerate(guide):
                if l["code"] in g["codes"]:
                    sc[i] += 0.08
            best = int(sc.argmax())
            res[l["code"]] = best if sc[best] > 0.12 else -1
    return res


def main() -> None:
    xlsx, pdf = SRC / "jil_math8.xlsx", SRC / "udirdamj_math8.pdf"
    if not xlsx.exists() or not pdf.exists():
        sys.exit(f"Oroltyn file alga: {SRC}")
    year = read_year_plan(xlsx)
    guide, outcomes = read_guide(pdf)
    m = match_guide(year, guide)
    for u in year["units"]:
        for l in u["lessons"]:
            gi = m.get(l["code"], -1) if l["code"] else -1
            l["guide"] = gi
            # Excel-d SB huudas baihgvi bol udirdamjiinhaas avna
            if not l["textbook_pages"] and gi >= 0:
                l["textbook_pages"] = guide[gi]["pages"]
    # ijil kodtoi busad eeljitees huudas avna (Excel-d neg l mort SB bichsen baij bolno)
    by_code: dict[str, list[int]] = {}
    for u in year["units"]:
        for l in u["lessons"]:
            if l["code"] and l["textbook_pages"]:
                by_code.setdefault(l["code"], l["textbook_pages"])
    for u in year["units"]:
        for l in u["lessons"]:
            if l["code"] and not l["textbook_pages"]:
                l["textbook_pages"] = by_code.get(l["code"], [])
    data = {"subject": "math", "grade": 8, "source": {
                "year_plan": year["title"] or "Сургуулийн жилийн төлөвлөлт",
                "guide": "Математикийн суралцахуйн удирдамж, VIII анги (Боловсролын хүрээлэн, 2019)",
                "textbook": "Математик VIII (2019)"},
            "units": year["units"], "guide": guide, "outcomes": outcomes}
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
    n = sum(len(u["lessons"]) for u in year["units"])
    miss = sorted({l["code"] for u in year["units"] for l in u["lessons"] if l["code"] and l["guide"] < 0})
    print(f"negj {len(year['units'])}, eeljit {n}, udirdamj hesge {len(guide)}, bvleg {len(outcomes)}, tulgaagvi kod: {miss}")


if __name__ == "__main__":
    main()
