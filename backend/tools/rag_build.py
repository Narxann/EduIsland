"""
RAG-iin medlegiin san: 8-r angiin Matematik, Fizik suragh bichgiig HUUDSAAR hesegleed
backend/rag/chunks.jsonl bolgono. Heseg bvr: {"id", "subject", "page", "chapter", "text"}.

Eh: econtent.edu.mn/book/8rangi (Matematik VIII 2019, Fizik VIII 2019) - PDF-ees gargasan tekst.
Ajilluulah (backend/ hawtsaas):
    python tools/rag_build.py math.txt physics.txt
Suragh bichig zohiogchiin erhtei: chunks.jsonl zuvhun HAALTTAI (private) repo-d, eh surwalj (huudas)-tai ashiglana.
"""
import json
import re
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "rag" / "chunks.jsonl"
MAX_CHARS = 1400   # neg hesgiin hemjee (prompt-d 3 heseg orno)
OVERLAP = 200

# PDF-ees zarim heseg cp1251 kirill-iig latin-1 gej unshsan ("ÔÈÇÈÊ" = "ФИЗИК") -> zasna
_SINGLE = re.compile(r"[\u00AA\u00AF\u00BA\u00BF\u00C0-\u00FF](?=[А-Яа-яӨөҮүЁё])|(?<=[А-Яа-яӨөҮүЁё])[\u00AA\u00AF\u00BA\u00BF\u00C0-\u00FF]")
_MOJI = re.compile(r"[\u00A8-\u00FF]{2,}[\u00A8-\u00FF \.,\-:;0-9]*")


# Mongol hel: hutsiin font cp1251-iin Ukrain vsgiin bairand Ө, Ү-g tavidag
_MN = str.maketrans({"Є": "Ө", "є": "ө", "Ї": "Ү", "ї": "ү"})


def fix_mojibake(s: str) -> str:
    def rep(m: re.Match) -> str:
        t = m.group(0)
        if not re.search(r"[\u00C0-\u00FF]", t):
            return t
        try:
            return t.encode("latin-1").decode("cp1251")
        except (UnicodeEncodeError, UnicodeDecodeError):
            return t
    s = _MOJI.sub(rep, s)
    # kirill vgiin dund gants ug ("ªнгөрсөн" = "Өнгөрсөн") -> tus bvriig ni zasna
    s = _SINGLE.sub(lambda m: m.group(0).encode("latin-1").decode("cp1251"), s)
    return s.translate(_MN)


def split_pages(text: str, subject: str) -> list[tuple[int, str, str]]:
    """Huudasny dugaar + garchgiin mor-oor (running header) huudsaar huvaana.
    Matematik: "101" daraa ni "VI БҮЛЭГ". Fizik: "30" daraa ni "ФИЗИК-VIII ..."."""
    lines = fix_mojibake(text).split("\n")
    pages: list[tuple[int, str, list[str]]] = []
    cur_page, cur_ch, buf = 0, "", []
    for i, ln in enumerate(lines):
        nxt = lines[i + 1].strip() if i + 1 < len(lines) else ""
        num = ln.strip()
        is_head = num.isdigit() and len(num) <= 3 and (
            re.match(r"[IVX]+\s*БҮЛЭГ", nxt) if subject == "math" else nxt.startswith("ФИЗИК-VIII"))
        if is_head:
            if buf:
                pages.append((cur_page, cur_ch, buf))
            cur_page, buf = int(num), []
            m = re.search(r"([IVX]+\s*БҮЛЭГ.*)", nxt)
            if m:
                cur_ch = m.group(1).strip()
            continue
        if subject == "physics" and ln.strip().startswith("ФИЗИК-VIII"):
            continue   # davtagddag garchig mor
        buf.append(ln)
    if buf:
        pages.append((cur_page, cur_ch, buf))
    out = []
    for p, ch, b in pages:
        body = re.sub(r"[ \t]+", " ", "\n".join(b))
        body = re.sub(r"\n{2,}", "\n", body).strip()
        out.append((p, ch, body))
    return out


def usable(body: str) -> bool:
    # garchgiin huudas (tseg olon), hooson, zuvhun too/vseg bvhii (zurgiin shoshgo) huudsyg algasna
    if len(body) < 250 or body.count("....") > 5:
        return False
    letters = len(re.findall(r"[А-Яа-яӨөҮүЁё]", body))
    return letters / max(len(body), 1) > 0.45


def chunk(body: str) -> list[str]:
    if len(body) <= MAX_CHARS:
        return [body]
    parts, i = [], 0
    while i < len(body):
        parts.append(body[i:i + MAX_CHARS])
        i += MAX_CHARS - OVERLAP
    return parts


def build(math_txt: str, phys_txt: str) -> list[dict]:
    rows = []
    for subject, path in (("math", math_txt), ("physics", phys_txt)):
        text = Path(path).read_text(encoding="utf-8")
        for page, ch, body in split_pages(text, subject):
            if page <= 5 or not usable(body):   # 1-5: garchig, omnoh vg
                continue
            for k, part in enumerate(chunk(body)):
                rows.append({"id": f"{subject}-{page}-{k}", "subject": subject, "page": page,
                             "chapter": ch, "text": part})
    return rows


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("python tools/rag_build.py <matematik.txt> <fizik.txt>")
    rows = build(sys.argv[1], sys.argv[2])
    OUT.parent.mkdir(exist_ok=True)
    with OUT.open("w", encoding="utf-8") as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
    for s in ("math", "physics"):
        pg = {r["page"] for r in rows if r["subject"] == s}
        print(f"{s}: {sum(r['subject'] == s for r in rows)} heseg, {len(pg)} huudas")
    print("->", OUT)
