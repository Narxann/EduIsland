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
    sys.exit(1)
