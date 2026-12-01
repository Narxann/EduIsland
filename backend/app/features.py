"""
ML feature-uudiig app-iin oroldlogoos tootsno.
ml/EduIsland_Junyi_ML.ipynb dotorh make_features()-tei YAG IJIL baih yostoi
(uur bolvol zagvar buruu taamaglana).

Junyi-d "dasgal" (ucid) baisan bol manai app-d "skill_id" = textbook_section.
y = asuultad ANH UDAA zuv hariulsan eseh (attempts == 1).
"""
import math

FEATURES = ["u_n", "u_acc", "u_sec_mean", "s_n", "s_acc", "s_last3",
            "s_hint_rate", "s_att_mean", "gap_log", "difficulty"]

NO_GAP_SEC = 30 * 24 * 3600   # umnuh oroldlogo baihgui bol 30 honog gej uzne


def clip_attempt(a: dict) -> dict:
    """Notebook-tei adil heterhii utguudiig hyazgaarlana."""
    return {
        **a,
        "attempts": min(max(int(a.get("attempts", 1)), 0), 20),
        "hints_used": min(max(int(a.get("hints_used", 0)), 0), 10),
        "sec": min(max(float(a.get("sec", 0)), 0), 3600),
    }


def label(a: dict) -> int:
    return 1 if a.get("correct") and int(a.get("attempts", 1)) <= 1 else 0


def make_features(history: list[dict], skill_id: str, difficulty: int, ts: float) -> list[float]:
    """
    history: ene suragchiin umnuh oroldlogo (tsagaar eremblesen), odoogiin asuult orohgui.
    Neg mor feature butsaana (FEATURES-iin daraallaar).
    """
    hist = [clip_attempt(a) for a in history]
    n = len(hist)
    ys = [label(a) for a in hist]

    u_acc = (sum(ys) + 1) / (n + 2)            # Laplace smoothing
    u_sec_mean = (sum(a["sec"] for a in hist) / n) if n else 0.0
    u_sec_mean = math.log1p(min(u_sec_mean, 3600))

    same = [a for a in hist if a.get("skill_id") == skill_id]
    sy = [label(a) for a in same]
    s_n = len(same)
    s_acc = (sum(sy) + 1) / (s_n + 2)
    last3 = sy[-3:]
    s_last3 = sum(last3) / len(last3) if last3 else 0.5
    s_hint_rate = sum(a["hints_used"] for a in same) / s_n if s_n else 0.0
    s_att_mean = sum(a["attempts"] for a in same) / s_n if s_n else 1.0

    gap = (ts - float(hist[-1]["ts"])) if n else NO_GAP_SEC
    gap_log = math.log1p(max(gap, 0))

    return [math.log1p(n), u_acc, u_sec_mean, math.log1p(s_n), s_acc, s_last3,
            s_hint_rate, s_att_mean, gap_log, float(difficulty)]
