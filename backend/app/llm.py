"""
GenAI heseg (Gemini API). API key ZUVHUN serverdeer (.env), app dotor hezee ch baihgui.
Suragchiin ner, nuuts neriig LLM ruu ilgeehgui: zuvhun asuult, hariult, statistik.
"""
import os
import time

import httpx

GEMINI_MODEL = os.getenv("GEMINI_MODEL", "gemini-2.5-flash")
# undsen model achaalaltai (503) uyed oroh nootsiin model
GEMINI_FALLBACK_MODEL = os.getenv("GEMINI_FALLBACK_MODEL", "gemini-2.5-flash-lite")
# 429/5xx tur zuuriin aldaa, dahin oroldoj bolno
RETRY_CODES = {429, 500, 502, 503, 504}


class LLMUnavailable(Exception):
    pass


def ask(prompt: str, max_tokens: int = 400, json_mode: bool = False) -> str:
    key = os.getenv("GEMINI_API_KEY")
    if not key:
        raise LLMUnavailable("GEMINI_API_KEY tohiruulaagui")
    body = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"maxOutputTokens": max_tokens, "temperature": 0.3},
    }
    if json_mode:
        # Gemini zuvhun JSON butsaana (eeljit tuluvluguu urt JSON tul hereg bolno)
        body["generationConfig"]["responseMimeType"] = "application/json"
    r = None
    models = [GEMINI_MODEL] + ([GEMINI_FALLBACK_MODEL] if GEMINI_FALLBACK_MODEL and GEMINI_FALLBACK_MODEL != GEMINI_MODEL else [])
    for model in models:
        url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
        cfg = dict(body["generationConfig"])
        if "2.5-flash" in model:
            # 2.5 flash "boddog" token zartsuulaad hariult hooson garch boldog tul unturaana
            cfg["thinkingConfig"] = {"thinkingBudget": 0}
        for attempt in range(3):
            try:
                r = httpx.post(url, params={"key": key}, json={**body, "generationConfig": cfg}, timeout=90 if json_mode else 30)
            except httpx.HTTPError:
                r = None
            if r is not None and r.status_code not in RETRY_CODES:
                break
            time.sleep(1 + attempt * 2)  # 1s, 3s, 5s huleene
        if r is not None and r.status_code == 200:
            break
    if r is None:
        raise LLMUnavailable("Gemini ruu holbogdoj chadsangui")
    if r.status_code != 200:
        raise LLMUnavailable(f"Gemini aldaa {r.status_code}")
    try:
        return r.json()["candidates"][0]["content"]["parts"][0]["text"].strip()
    except (KeyError, IndexError):
        raise LLMUnavailable("Gemini hariult hooson")


def explain_prompt(subject: str, question: str, student_answer: str, correct_answer: str) -> str:
    return (
        "Чи 8-р ангийн сурагчид туслах эелдэг багш. Хариултаа монголоор, энгийн үгээр, "
        "3-4 өгүүлбэрт багтааж бич. Зөв хариултыг шууд хэлэхгүй, алдаа хаана байгааг "
        "ойлгуулж, дараагийн алхмыг чиглүүл.\n\n"
        f"Хичээл: {subject}\nАсуулт: {question}\n"
        f"Сурагчийн хариулт: {student_answer}\nЗөв хариулт (сурагчид бүү хэл): {correct_answer}\n"
    )


def class_report_prompt(stats: dict) -> str:
    return (
        "Чи сургуулийн багшид туслах шинжээч. Доорх ангийн статистикаас 5 өгүүлбэрт багтаан "
        "монголоор дүгнэлт бич: (1) ангийн ерөнхий байдал, (2) хамгийн сул 2 сэдэв, "
        "(3) эрсдэлтэй сурагчдын тоо, (4) багш энэ долоо хоногт юу хийж болох 2 санал. "
        "Тоог өөрчилж болохгүй, байхгүй мэдээлэл зохиож болохгүй.\n\n"
        f"Статистик: {stats}\n"
    )
