"""
GenAI heseg (Gemini API). API key ZUVHUN serverdeer (.env), app dotor hezee ch baihgui.
Suragchiin ner, nuuts neriig LLM ruu ilgeehgui: zuvhun asuult, hariult, statistik.
"""
import os

import httpx

GEMINI_MODEL = os.getenv("GEMINI_MODEL", "gemini-2.5-flash")


class LLMUnavailable(Exception):
    pass


def ask(prompt: str, max_tokens: int = 400) -> str:
    key = os.getenv("GEMINI_API_KEY")
    if not key:
        raise LLMUnavailable("GEMINI_API_KEY tohiruulaagui")
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{GEMINI_MODEL}:generateContent"
    body = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"maxOutputTokens": max_tokens, "temperature": 0.3},
    }
    r = httpx.post(url, params={"key": key}, json=body, timeout=30)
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
