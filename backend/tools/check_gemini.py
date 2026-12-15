"""
Gemini API key ajillaj baigaa esehiig shalgana (key-g hezee ch hevlehgui).
Ajilluulah (backend/ hawtsaas):  python tools/check_gemini.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from dotenv import load_dotenv  # noqa: E402

load_dotenv()
from app import llm  # noqa: E402

if not os.getenv("GEMINI_API_KEY"):
    print("ALDAA: backend/.env dotor GEMINI_API_KEY=... alga")
    sys.exit(1)
try:
    out = llm.ask("Монголоор ганц үгээр хариул: 2 + 2 хэд вэ?", max_tokens=20)
    print("OK: Gemini ajillaj baina. Model:", llm.GEMINI_MODEL, "| Hariult:", out[:60])
except llm.LLMUnavailable as e:
    print("ALDAA:", e)
    if "404" in str(e):
        # model hasagdsan baij magadgui: key-d bolomjtoi flash modeluudyg haruulna
        import httpx
        r = httpx.get("https://generativelanguage.googleapis.com/v1beta/models",
                      params={"key": os.getenv("GEMINI_API_KEY")}, timeout=15)
        if r.status_code == 200:
            names = [m["name"].split("/")[-1] for m in r.json().get("models", [])
                     if "generateContent" in m.get("supportedGenerationMethods", []) and "flash" in m["name"]]
            print("Bolomjtoi flash modeluud:", ", ".join(names[:12]))
            print("backend/.env dotor GEMINI_MODEL=<deerhees negiig> gej solino uu")
        else:
            print("Model jagsaalt avch chadsangui (%d): key buruu baij magadgui" % r.status_code)
    sys.exit(1)
