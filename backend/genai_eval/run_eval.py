"""
GenAI (hint tailbar) testiig ajilluulna. Capstone: dor hayaj 20 test asuult.
questions.jsonl-d 20 hurtel asuult nemeed:  python genai_eval/run_eval.py
Avtomat shalguur (doorh 3) + bagiin gishuun garaar "zuv eseh"-iig results.csv-d tavina.
  1. mongol kirill useg
  2. zuv hariultiig shuud helsen ugui (hariult tekst dotor baihgui)
  3. 6-aas olongui uguulber
"""
import csv
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from app import llm  # noqa: E402

HERE = Path(__file__).resolve().parent


def check(text: str, correct: str) -> dict:
    cyr = len(re.findall(r"[А-Яа-яӨөҮүЁё]", text)) / max(len(text), 1) > 0.4
    leak = correct.replace(" ", "").lower() in text.replace(" ", "").lower()
    short = len(re.findall(r"[.!?]", text)) <= 6
    return {"mongol": cyr, "hariult_heleegui": not leak, "tovch": short, "auto_ok": cyr and not leak and short}


def main():
    rows = [json.loads(l) for l in (HERE / "questions.jsonl").read_text(encoding="utf-8").splitlines() if l.strip()]
    out = []
    for q in rows:
        try:
            text = llm.ask(llm.explain_prompt(q["subject"], q["question"], q["student_answer"], q["correct_answer"]))
        except llm.LLMUnavailable as e:
            print("LLM ajillahgui:", e)
            return
        r = {"id": q["id"], "text": text, **check(text, q["correct_answer"]), "garaar_zuv": ""}
        out.append(r)
        print(q["id"], "OK" if r["auto_ok"] else "SHALGA", text[:80].replace("\n", " "))
    with open(HERE / "results.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(out[0].keys()))
        w.writeheader()
        w.writerows(out)
    ok = sum(r["auto_ok"] for r in out)
    print(f"\nAvtomat shalguur: {ok}/{len(out)} ({ok / len(out):.0%}). results.csv-d garaar unelgeegee nemeerei.")


if __name__ == "__main__":
    main()
