"""
Surgasan zagvaruudiig achaalna.
models/student_model.joblib, models/teacher_cluster.joblib-iig Google Drive-aas
(MyDrive/EduIsland/models/) huulj tavina. Fail baihgui bol engiin duremeer ajillana
(tegeheer test, demo zogsohgui).
"""
from pathlib import Path

import numpy as np

from .features import FEATURES

MODEL_DIR = Path(__file__).resolve().parent.parent / "models"


class StudentModel:
    def __init__(self, path: Path = MODEL_DIR / "student_model.joblib"):
        self.model = None
        self.name = "baseline (s_acc durem)"
        if path.exists():
            import joblib
            self.model = joblib.load(path)
            self.name = type(self.model).__name__

    def predict(self, rows: list[list[float]]) -> list[float]:
        if not rows:
            return []
        X = np.array(rows, dtype=float)
        if self.model is None:
            # baseline: tuhain sedev deerh zuv huvi (notebook-iin baseline-tei adil)
            return X[:, FEATURES.index("s_acc")].tolist()
        import pandas as pd
        return self.model.predict_proba(pd.DataFrame(X, columns=FEATURES))[:, 1].tolist()


GROUPS = ["red", "yellow", "green"]   # ulaan = tuslamj heregtei, shar = dund, nogoon = sain


class TeacherCluster:
    def __init__(self, path: Path = MODEL_DIR / "teacher_cluster.joblib"):
        self.bundle = None
        if path.exists():
            import joblib
            self.bundle = joblib.load(path)
            # notebook-d cluster -> "🔴 ulaan ..." gej hadgalsan, tuuniig red/yellow/green bolgono
            self.cmap = {}
            for k, v in self.bundle["color"].items():
                v = str(v).lower()
                self.cmap[int(k)] = "red" if "ulaan" in v else ("yellow" if "shar" in v else "green")

    def group(self, zov_huvi: float, hint_dundaj: float, oroldlogo_dundaj: float, suuliin20_prob: float) -> str:
        if self.bundle is None:
            # zagvar baihgui uyed engiin bosgo
            if zov_huvi < 0.5:
                return "red"
            return "yellow" if zov_huvi < 0.75 else "green"
        x = np.array([[zov_huvi, hint_dundaj, oroldlogo_dundaj, suuliin20_prob]])
        c = int(self.bundle["kmeans"].predict(self.bundle["scaler"].transform(x))[0])
        return self.cmap.get(c, "yellow")
