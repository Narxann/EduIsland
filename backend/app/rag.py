"""
RAG: bagsh daalgavar uusgehed suragh bichgees hamaaraltai 3 huudsyg olood prompt-d hiine.
AI zohiohgvi, 8-r angiin suragh bichigt tulgurlana, eh surwalj (huudas)-iig bagshid haruulna.

Hailt: TF-IDF, vsgiin 3-5 n-gram (char_wb). Mongol helnii nuhtsul ("теорем", "теоремын",
"теоремоор") ijil n-gram-tai tul vgiin hailtaas sain olno. Neg udaa (server ehlehed) index
uusgene, API duudahgvi -> unegvi, hurdan, offline ch ajillana.
Medlegiin san: rag/chunks.jsonl (tools/rag_build.py)
"""
import json
from functools import lru_cache
from pathlib import Path

CHUNKS = Path(__file__).resolve().parent.parent / "rag" / "chunks.jsonl"
BOOK = {"math": "Математик VIII (2019)", "physics": "Физик VIII (2019)"}
MIN_SCORE = 0.1   # ene-ees baga bol hamaaralgvi gej uzne (sedev suragh bichigt baihgvi)


@lru_cache(maxsize=1)
def _index():
    from sklearn.feature_extraction.text import TfidfVectorizer

    if not CHUNKS.exists():
        return None
    rows = [json.loads(line) for line in CHUNKS.read_text(encoding="utf-8").splitlines() if line.strip()]
    by_subject = {}
    for s in ("math", "physics"):
        docs = [r for r in rows if r["subject"] == s]
        if not docs:
            continue
        vec = TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), sublinear_tf=True, lowercase=True)
        mat = vec.fit_transform([r["chapter"] + "\n" + r["text"] for r in docs])
        by_subject[s] = (vec, mat, docs)
    return by_subject


def search(subject: str, query: str, k: int = 3) -> list[dict]:
    """Sedevt hamgiin oir k heseg. Ijil huudasnaas neg l heseg avna."""
    idx = _index()
    if not idx or subject not in idx or not query.strip():
        return []
    vec, mat, docs = idx[subject]
    scores = (mat @ vec.transform([query]).T).toarray().ravel()
    out, pages = [], set()
    for i in scores.argsort()[::-1]:
        if scores[i] < MIN_SCORE or len(out) >= k:
            break
        d = docs[i]
        if d["page"] in pages:
            continue
        pages.add(d["page"])
        out.append({**d, "score": round(float(scores[i]), 3)})
    return out


def context_block(hits: list[dict], max_chars: int = 1200) -> str:
    """Prompt-d oruulah tekst: huudas bvriin ehnii max_chars temdegt."""
    return "\n\n".join(f"[х.{h['page']}] {h['text'][:max_chars]}" for h in hits)


def sources(subject: str, hits: list[dict]) -> list[dict]:
    """Bagshid haruulah eh surwalj (tekst bish, zuvhun nom + huudas)."""
    return [{"book": BOOK.get(subject, subject), "page": h["page"], "chapter": h["chapter"]}
            for h in sorted(hits, key=lambda x: x["page"])]
