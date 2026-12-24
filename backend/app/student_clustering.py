"""
Suragchiin suraltsah tuvshnii KMeans buleg (Bayarmaagiin surgasan zagvar).
Zagvar: backend/models/eduisland_student_model.joblib  (ml/ hawtsad eh huulbar ni bii)
  - features : total_questions, accuracy, avg_time, avg_attempts, hint_rate, avg_hints
  - cluster_names : {0: High Performance, 1: Needs Support, 2: Active Practice}

Zagvar achaalahgvi bol (file alga, sklearn huvilbar zurj) server unahgvi:
endpoint 503 butsaana, busad API hevendee ajillana.
"""
from functools import lru_cache
from pathlib import Path

MODEL_PATH = Path(__file__).resolve().parent.parent / "models" / "eduisland_student_model.joblib"

# Bvlgiin neriig bagshid oilgomjtoi mongoloor haruulna
CLUSTER_MN = {
    "High Performance": "Өндөр гүйцэтгэлтэй",
    "Needs Support": "Дэмжлэг хэрэгтэй",
    "Active Practice": "Идэвхтэй дасгалжиж байна",
}


class ModelUnavailable(Exception):
    pass


@lru_cache(maxsize=1)
def _model() -> dict:
    # anh duudahad l neg udaa achaalna (server ehlehed unahgvi)
    if not MODEL_PATH.exists():
        raise ModelUnavailable("ML загварын файл олдсонгүй")
    try:
        import joblib

        pkg = joblib.load(MODEL_PATH)
        for k in ("kmeans", "scaler", "features", "cluster_names"):
            pkg[k]
        return pkg
    except Exception as e:  # noqa: BLE001
        raise ModelUnavailable(f"ML загвар ачаалж чадсангүй: {type(e).__name__}")


def predict_cluster(student_data: dict) -> dict:
    """Suragchiin 6 vzvvleltees KMeans buleg taamaglana."""
    import pandas as pd

    pkg = _model()
    feats = pkg["features"]
    # scaler feature neretei surgagdsan tul DataFrame-eer ugnu (anhaaruulga garahgvi)
    x = pd.DataFrame([[float(student_data[f]) for f in feats]], columns=feats)
    cluster_id = int(pkg["kmeans"].predict(pkg["scaler"].transform(x))[0])
    name = pkg["cluster_names"][cluster_id]
    return {
        "status": "success",
        "cluster_id": cluster_id,
        "cluster_name": name,
        "cluster_name_mn": CLUSTER_MN.get(name, name),
        "features": {f: student_data[f] for f in feats},
    }
