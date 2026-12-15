"""
Anhnii admin burtgel uusgene (bagshiin burtgeliig zuvhun admin uusgene).
Ajilluulah (backend/ hawtsaas):  python tools/create_admin.py <nevtreh_ner> "<Ner>"
Nuuts ugiig garaas asuuna (delgetsend haragdahgui, terminal history-d uldehgui).
"""
import getpass
import os
import secrets
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from dotenv import load_dotenv  # noqa: E402

load_dotenv()
from app.accounts import hash_password  # noqa: E402
from app.store import make_store  # noqa: E402

if len(sys.argv) < 3:
    print('Hereglee: python tools/create_admin.py admin "Админ Нэр"')
    sys.exit(1)
uname, name = sys.argv[1].strip().lower(), sys.argv[2].strip()
store = make_store()
if store.select("teachers", {"username": uname}):
    print("ALDAA: ene nevtreh ner burtgeltei")
    sys.exit(1)
pw = getpass.getpass("Nuuts ug (8+ temdegt): ")
if len(pw) < 8 or pw != getpass.getpass("Dahin: "):
    print("ALDAA: nuuts ug bogino esvel taarahgui")
    sys.exit(1)
store.insert("teachers", {"teacher_id": "T-" + secrets.token_hex(4), "username": uname, "display_name": name,
                          "password_hash": hash_password(pw), "role": "admin", "active": True,
                          "must_change_password": False, "created_at": time.time()})
print("OK: admin uuslee ->", uname)
