"""
Supabase holbolt, husnegtuudyg shalgana (key-g hezee ch hevlehgui).
Ajilluulah (backend/ hawtsaas):  python3 tools/check_supabase.py
"""
import os
import sys

import httpx
from dotenv import load_dotenv

load_dotenv(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".env"))
url, key = os.getenv("SUPABASE_URL", "").rstrip("/"), os.getenv("SUPABASE_SERVICE_KEY", "")
if not url or not key:
    print("ALDAA: backend/.env dotor SUPABASE_URL, SUPABASE_SERVICE_KEY baihgui")
    sys.exit(1)
if key.startswith("sb_publishable_"):
    print("ALDAA: publishable key bain. Supabase -> Project Settings -> API Keys -> Secret key (sb_secret_...) heregtei")
    sys.exit(1)
h = {"apikey": key, "Authorization": f"Bearer {key}"}
TABLES = {
    "classes": "0001", "students": "0001", "events": "0001", "presence": "0004",
    "class_groups": "0005", "assignments": "0005", "assignment_submissions": "0005",
    "class_settings": "0006", "ai_reports": "0007", "teachers": "0008", "auth_sessions": "0008", "teacher_classes": "0008",
}
bad = 0
for t, mig in TABLES.items():
    try:
        r = httpx.get(f"{url}/rest/v1/{t}", headers=h, params={"select": "*", "limit": "1"}, timeout=15)
    except httpx.HTTPError as e:
        print(f"ALDAA: Supabase ruu holbogdoj chadsangui ({type(e).__name__})")
        sys.exit(1)
    ok = r.status_code == 200
    bad += not ok
    if ok:
        print(f"OK   {t}")
    elif r.status_code == 403:
        print(f"ERHGUI {t:22} -> husnegt bain, gehdee service_role-d erh alga: 0009_service_role_grants.sql ajilluul")
    else:
        msg = (r.json().get("message", "") if r.headers.get("content-type", "").startswith("application/json") else "")[:80]
        print(f"ALGA {t:24} -> migration {mig} ({r.status_code}) {msg}")
# Phase 6 baganuud
r = httpx.get(f"{url}/rest/v1/students", headers=h, params={"select": "status,manual", "limit": "1"}, timeout=15)
print(("OK  " if r.status_code == 200 else "ALGA") + " students.status baganuud" + ("" if r.status_code == 200 else " -> migration 0008"))
bad += r.status_code != 200
print("\nBUGD BELEN" if not bad else f"\n{bad} zuil dutuu: supabase/all_migrations.sql-iig SQL Editor-t ajilluulna uu")
sys.exit(1 if bad else 0)
