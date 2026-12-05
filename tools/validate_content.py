"""
Kontentiin JSON failuudiig shalgana.
Ajilluulah: python tools/validate_content.py
Aldaa baival dugaartai ni hevlej, exit code 1 butsaana (CI deer ashiglana).
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "game" / "content"
SUBJECTS = {"math", "physics", "informatics", "chemistry"}   # MVP: math, physics (busad ni content/_next)
TYPES = {"mcq", "number", "order"}
# tusgai togloomuud: game_data-d zaaval baih talbaruud (game/minigames/registry.gd-tei taaruulna)
GAMES = {
    "quiz": [],
    "physics_circuit": ["items", "question", "options", "answer"],
    "chem_neutralize": ["ph_steps", "target", "question"],
    "info_robot": ["levels"],
    "math_numberline": ["min", "max", "targets"],
    "lab3d": ["objects", "steps"],
    "physics_ramp": ["length", "question"],
}

errors = []
warnings = []


def err(where, msg):
    errors.append(f"[ALDAA] {where}: {msg}")


def warn(where, msg):
    warnings.append(f"[ANHAAR] {where}: {msg}")


def check_question(q, where, seen_qids):
    for key in ["qid", "type", "text", "answer", "difficulty", "hints", "explanation"]:
        if key not in q:
            err(where, f"'{key}' talbar alga")
    if errors and not all(k in q for k in ["qid", "type"]):
        return

    qid = q.get("qid")
    if qid in seen_qids:
        err(where, f"qid davhardsan: {qid}")
    seen_qids.add(qid)

    t = q.get("type")
    if t not in TYPES:
        err(where, f"type '{t}' buruu. Zuvhun {sorted(TYPES)}")

    if q.get("difficulty") not in (0, 1, 2):
        err(where, "difficulty ni 0, 1, 2-iin neg baih yostoi")

    hints = q.get("hints", [])
    if not isinstance(hints, list) or len(hints) < 1:
        err(where, "hints dor hayaj 1 baina")
    elif len(hints) > 3:
        warn(where, "hint 3-aas olon baina")

    # turul burt tusgai shalgalt
    if t == "mcq":
        ch = q.get("choices", [])
        if not isinstance(ch, list) or len(ch) < 2:
            err(where, "mcq-d choices dor hayaj 2 baina")
        elif not isinstance(q.get("answer"), int) or not (0 <= q["answer"] < len(ch)):
            err(where, "mcq-iin answer ni choices-iin index (0-ees ehelne)")
        # hint dotor zuv hariult shuud bichigdsen eseh
        elif any(str(ch[q["answer"]]) == h.strip() for h in hints):
            warn(where, "hint ni zuv hariultiig shuud helj baina")
    elif t == "number":
        if not isinstance(q.get("answer"), (int, float)):
            err(where, "number-iin answer ni too baina")
    elif t == "order":
        items = q.get("items", [])
        ans = q.get("answer", [])
        if not isinstance(items, list) or len(items) < 2:
            err(where, "order-d items dor hayaj 2 baina")
        elif sorted(ans) != list(range(len(items))):
            err(where, "order-iin answer ni items-iin index-uudiin buren daraalal baina")


def main():
    islands_file = CONTENT / "islands.json"
    if not islands_file.exists():
        err("islands.json", "fail alga")
        return finish()

    islands = json.loads(islands_file.read_text(encoding="utf-8"))["islands"]
    seen_qids = set()
    total_q = 0
    total_rooms = 0

    for isl in islands:
        sid = isl["id"]
        if sid not in SUBJECTS:
            err("islands.json", f"tanigdahgui hicheel: {sid}")
        chapters = isl.get("chapters", [])
        if len(chapters) != 3:
            warn("islands.json", f"{sid}: buleg {len(chapters)} (MVP: 3 buleg)")
        for ci, ch in enumerate(chapters, start=1):
            rooms = ch.get("rooms", [])
            if len(rooms) > 3:
                warn("islands.json", f"{sid} {ci}-r buleg: {len(rooms)} uruu (MVP: 3)")
            for ri, rf in enumerate(rooms, start=1):
                path = CONTENT / sid / rf
                where = f"{sid}/{rf}"
                if not path.exists():
                    err(where, "islands.json-d bichigdsen ch fail alga")
                    continue
                try:
                    data = json.loads(path.read_text(encoding="utf-8"))
                except json.JSONDecodeError as e:
                    err(where, f"JSON buruu: {e}")
                    continue
                total_rooms += 1
                if data.get("subject") != sid:
                    err(where, f"subject '{data.get('subject')}' ni hawtasnii ner '{sid}'-tei taarahgui")
                if data.get("chapter") != ci or data.get("room") != ri:
                    err(where, f"chapter/room ({data.get('chapter')}/{data.get('room')}) ni islands.json-ii bairlaltai ({ci}/{ri}) taarahgui")
                sec = data.get("textbook_section", "")
                if not sec or sec.startswith("TODO"):
                    warn(where, "textbook_section buglugduugui (ML-iin sedev ene talbaraas tootsogdono)")
                game = data.get("game", "quiz")
                if game not in GAMES:
                    err(where, f"game '{game}' burtgeegui. Bolomjtoi: {sorted(GAMES)}")
                for key in GAMES.get(game, []):
                    if key not in data.get("game_data", {}):
                        err(where, f"game_data.{key} alga ({game}-d zaaval)")
                if game == "lab3d":
                    ids = {o.get("id") for o in data.get("game_data", {}).get("objects", [])}
                    for si_, st in enumerate(data.get("game_data", {}).get("steps", [])):
                        for t in st.get("targets", [st.get("target")]):
                            if t not in ids:
                                err(where, f"alham {si_ + 1}: target '{t}' objects-d alga")
                        if not st.get("goal"):
                            warn(where, f"alham {si_ + 1}: goal (zorilgo) buglugduugui")
                qs = data.get("questions", [])
                if game != "quiz":
                    continue
                if not (3 <= len(qs) <= 10):
                    warn(where, f"asuultiin too {len(qs)} (zuvlumj: 5-8)")
                for i, q in enumerate(qs):
                    check_question(q, f"{where} #{i + 1} ({q.get('qid', '?')})", seen_qids)
                total_q += len(qs)

    print(f"Niit {len(islands)} aral, {total_rooms} uruu, {total_q} asuult shalgalaa.")
    return finish()


def finish():
    for w in warnings:
        print(w)
    for e in errors:
        print(e)
    if errors:
        print(f"\n{len(errors)} aldaa oldloo.")
        sys.exit(1)
    print("OK")


if __name__ == "__main__":
    main()
