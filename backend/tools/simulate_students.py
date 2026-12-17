"""
Huuramch (TEST) suragchid: bagshiin web-iin uil ajillagaag shalgahad zoriulsan.
Jinhene togloomtoi yag ijil API ashiglana (/sync, /presence/heartbeat, /student/assignments),
tiimees bagshiin talaas harahad jinhene suragchtai adilhan.

ANHAAR:
  - Zuvhun TUSDAA TURSHILTYN ANGID ajilluulna (admin "Туршилт 8Т" gh met angi uusgeed kod-iig ni ogno).
    Jinhene suragchidtai angid bvv ajilluul.
  - Ner bvr "Тест ..." gej ehelne -> bagsh jinhene suragchaas yalgana.
  - Duussanii daraa --cleanup-aar buh ul moriig ustgana.

Ajilluulah (backend/ hawtsaas):
  .venv/bin/python tools/simulate_students.py --class 8Т-1234 --n 8
      -> elseh huselt ilgeene (bagsh web-ees batalna), 14 honogiin dasgalyn tuuh ilgeene,
         daraa ni --minutes hugatsaand online baij (heartbeat), shine dasgal, daalgavryn hariult ilgeene.
  .venv/bin/python tools/simulate_students.py --class 8Т-1234 --live --minutes 15
      -> umnu uusgesen test suragchdyg dahin online bolgono
  .venv/bin/python tools/simulate_students.py --cleanup
      -> test suragchid, tednii event/heartbeat/daalgavryn hariultyg ustgana (backend/.env-iin Supabase-aas)
"""
import argparse
import json
import os
import random
import secrets
import sys
import time
from pathlib import Path

import httpx

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
STATE = HERE / ".sim_students.json"   # .gitignore-d bii
DEFAULT_API = "https://eduisland-api.onrender.com"

NAMES = ["Од", "Нар", "Сар", "Мөнх", "Цэцэг", "Билгүүн", "Тэмүүлэн", "Ану", "Гэрэл", "Сүрэн", "Төгс", "Номин",
         "Хулан", "Эрдэм", "Солонго", "Бат", "Оюу", "Түвшин", "Ундрах", "Мишээл"]
# chadvaryn tuvshin: (anh udaa zuv hariulah magadlal, tuslamj avah magadlal, dundaj sekund, idevh)
LEVELS = {
    "sain":    (0.85, 0.05, 18, 1.0),
    "dund":    (0.60, 0.15, 30, 0.8),
    "sul":     (0.35, 0.30, 45, 0.6),
    "ersdel":  (0.20, 0.40, 60, 0.25),   # baga idevhtei, olon aldaatai -> ersdeltei gej garah yostoi
}


def load_questions():
    # jinhene togloomyn agulgaas qid avna (bagsh web asuultyn tekstiig haruulna)
    from app.content import QUESTIONS, ROOMS
    by_room = {}
    for qid, q in QUESTIONS.items():
        by_room.setdefault(q["room"], []).append(qid)
    rooms = sorted(by_room)
    if not rooms:
        sys.exit("ALDAA: game/content oldsongui (repo-giin backend/ hawtsaas ajilluulna uu)")
    return rooms, by_room, ROOMS


def make_events(level, n, days_back, rooms, by_room, room_info, t_end=None):
    p_first, p_help, sec, _ = LEVELS[level]
    t_end = t_end or time.time()
    evs = []
    # dasgal ehnees n daraalan (uruunuud daraallaar), tsag ni sungaj tarana
    start_room = 0
    for i in range(n):
        key = rooms[min(start_room + i // 4, len(rooms) - 1)]
        qid = random.choice(by_room[key])
        sub, ch, r = key
        ts = t_end - random.uniform(0, days_back * 86400) if days_back else t_end - random.uniform(0, 60)
        wrong = 0 if random.random() < p_first else random.choice([1, 1, 2, 3])
        evs.append({
            "type": "attempt", "qid": qid, "subject": sub, "chapter": ch, "room": r,
            "skill_id": room_info.get(key, {}).get("topic") or f"{ch}.{r}",
            "difficulty": random.choice([1, 1, 2, 2, 3]), "correct": True, "attempts": wrong + 1,
            "hints_used": 1 if random.random() < p_help else 0,
            "sec": round(max(4.0, random.gauss(sec, sec / 3)), 1),
            "event_id": "sim-" + secrets.token_hex(6), "ts": ts,
        })
        if random.random() < p_help / 3:
            evs.append({"type": "help", "subject": sub, "chapter": ch, "room": r, "qid": qid,
                        "event_id": "sim-" + secrets.token_hex(6), "ts": ts + 1})
    return sorted(evs, key=lambda e: e["ts"])


def avatar():
    return {"skin": random.randint(0, 4), "hair": random.randint(0, 5), "hair_col": random.randint(0, 5),
            "shirt": random.choice(["#2f6fde", "#d9534f", "#2e9e6b", "#8e5bd6", "#e0a43a"]), "wear": {}}


def sync(c, api, s, cls, events):
    r = c.post(f"{api}/sync", json={"student_code": s["code"], "class_code": cls, "nickname": s["name"],
                                    "avatar": s["avatar"], "events": events})
    r.raise_for_status()
    d = r.json()
    s["code"], s["enrollment"] = d["student_code"], d.get("enrollment", "active")
    return d


def heartbeat(c, api, s, cls, state="active"):
    r = c.post(f"{api}/presence/heartbeat", json={"student_code": s["code"], "class_code": cls,
                                                  "session_id": s["session"], "state": state})
    return r.status_code == 200


def answer_assignments(c, api, s, cls):
    r = c.get(f"{api}/student/assignments", params={"class_code": cls, "student_code": s["code"]})
    if r.status_code != 200:
        return 0
    p_first = LEVELS[s["level"]][0]
    done = 0
    for a in r.json().get("assignments", []):
        if a["kind"] != "custom" or a["status"] != "not_submitted":
            continue
        answers = []
        for q in a.get("questions") or []:
            opts = q.get("options") or []
            if opts:
                answers.append(random.choice(opts))      # zuv/buruu songono, server dungelne
            else:
                answers.append(random.choice(["Мэдэхгүй", "Хурд = зам / хугацаа", "2.5", "Ньютон"]))
        rr = c.post(f"{api}/student/assignments/{a['assignment_id']}/submit",
                    json={"class_code": cls, "student_code": s["code"], "answers": answers})
        done += rr.status_code == 200
        if random.random() > p_first:
            break
    return done


def save(st):
    STATE.write_text(json.dumps(st, ensure_ascii=False, indent=1), encoding="utf-8")


def create(args, c):
    rooms, by_room, info = load_questions()
    cls = args.cls.upper()
    if c.get(f"{args.api}/health").status_code != 200:
        sys.exit("ALDAA: backend hariu ugsongui")
    lv = list(LEVELS)
    names = random.sample(NAMES, len(NAMES))
    st = {"api": args.api, "class_code": cls, "students": []}
    for i in range(args.n):
        level = lv[i % len(lv)] if i < len(lv) else random.choice(["sain", "dund", "dund", "sul"])
        s = {"code": "local-sim-" + secrets.token_hex(4), "name": f"Тест {names[i % len(names)]} {i + 1:02d}",
             "avatar": avatar(), "level": level, "session": ""}
        n = int(random.randint(25, 60) * LEVELS[level][3])
        evs = make_events(level, n, 14, rooms, by_room, info)
        # 50-aar huvaaj ilgeene (togloomtoi adil)
        for k in range(0, len(evs), 50):
            sync(c, args.api, s, cls, evs[k:k + 50])
        st["students"].append(s)
        print(f"  {s['name']:<18} {level:<7} {len(evs):>3} event  -> {s['code']} ({s['enrollment']})")
        save(st)
    pend = [s for s in st["students"] if s["enrollment"] == "pending"]
    if pend:
        print(f"\n{len(pend)} suragch BATLAGDAHYG HULEEJ BAINA: bagshiin web -> Тохиргоо -> Элсэлт -> батлах."
              "\nBatalsny daraa: --live gej ajilluulbal online bolno.")
    return st


def live(args, c, st):
    rooms, by_room, info = load_questions()
    cls = st["class_code"]
    api = st["api"]
    for s in st["students"]:
        s["session"] = "sim-" + secrets.token_hex(8)
    end = time.time() + args.minutes * 60
    print(f"{args.minutes} min online (30 sek tutamd heartbeat). Zogsooh: Ctrl+C")
    tick = 0
    try:
        while time.time() < end:
            online = 0
            for s in st["students"]:
                # sync: elseltiin tuluviig shinechilne (batalsan esehiig medne)
                if tick % 4 == 0 or s.get("enrollment") != "active":
                    sync(c, api, s, cls, [])
                if s.get("enrollment") != "active":
                    continue
                act = LEVELS[s["level"]][3]
                # ersdeltei suragch ihenhdee offline baina
                if random.random() > act:
                    continue
                if heartbeat(c, api, s, cls):
                    online += 1
                if random.random() < 0.35 * act:
                    sync(c, api, s, cls, make_events(s["level"], random.randint(1, 3), 0, rooms, by_room, info))
                if tick % 6 == 1:
                    answer_assignments(c, api, s, cls)
            print(f"  {time.strftime('%H:%M:%S')}  online: {online}/{len(st['students'])}")
            tick += 1
            save(st)
            time.sleep(30)
    except KeyboardInterrupt:
        pass
    for s in st["students"]:
        if s.get("enrollment") == "active":
            heartbeat(c, api, s, cls, "ended")
    print("Duuslaa: buh test suragch offline.")


def cleanup():
    from dotenv import load_dotenv
    load_dotenv(HERE.parent / ".env")
    if not STATE.exists():
        sys.exit("Test suragchiin jagsaalt (.sim_students.json) alga")
    st = json.loads(STATE.read_text(encoding="utf-8"))
    from app.store import make_store
    store = make_store()
    codes = [s["code"] for s in st["students"] if not s["code"].startswith("local-")]
    for code in codes:
        for table in ("events", "presence", "assignment_submissions", "students"):
            try:
                store.delete(table, "student_code", code)
            except Exception as e:   # husnegt baihgui gh met
                print(f"  {table}: {type(e).__name__}")
    STATE.unlink()
    print(f"{len(codes)} test suragchiin buh ugugdul ustlaa ({type(store).__name__}).")


def main():
    ap = argparse.ArgumentParser(description="EduIsland test suragchid")
    ap.add_argument("--api", default=DEFAULT_API)
    ap.add_argument("--class", dest="cls", help="TURSHILTYN angiin kod")
    ap.add_argument("--n", type=int, default=8, help="hed suragch (1-20)")
    ap.add_argument("--minutes", type=float, default=10, help="online baih hugatsaa")
    ap.add_argument("--live", action="store_true", help="umnuh test suragchdyg dahin online bolgoh")
    ap.add_argument("--cleanup", action="store_true", help="test ugugdliig ustgah")
    args = ap.parse_args()
    if args.cleanup:
        return cleanup()
    with httpx.Client(timeout=90) as c:   # Render untaj baival sereh ~1 min
        if args.live:
            if not STATE.exists():
                sys.exit("Ehleed --class ... --n ... gej test suragch uusge")
            return live(args, c, json.loads(STATE.read_text(encoding="utf-8")))
        if not args.cls:
            sys.exit("--class <turshiltyn angiin kod> heregtei")
        if STATE.exists():
            sys.exit("Test suragchid umnu uusgesen bain: --live esvel ehleed --cleanup")
        args.n = max(1, min(args.n, 20))
        st = create(args, c)
        if all(s["enrollment"] == "active" for s in st["students"]):
            live(args, c, st)


if __name__ == "__main__":
    main()
