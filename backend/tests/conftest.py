"""
Testuud hezee ch jinhene Supabase, Gemini ruu handahgui.
backend/.env-d key baisan ch hooson utga ogno (load_dotenv bairshsan env-g darj bichdeggui),
tiimees make_store() SQLite songono.
"""
import os

os.environ["SQLITE_PATH"] = ":memory:"
os.environ["SUPABASE_URL"] = ""
os.environ["SUPABASE_SERVICE_KEY"] = ""
os.environ["GEMINI_API_KEY"] = ""
# huuchin testuud /teacher/classes-g nevtrelgui duuddag tul testd l neene
os.environ["ALLOW_OPEN_CLASS_CREATE"] = "1"
