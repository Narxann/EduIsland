"""
ML zagvar backend-d zuv achaalagdaj bgaag shalgana (Render-d tavihaas umnu).
Ajilluulah (backend/ hawtsaas):  python tools/check_model.py
  - models/student_model.joblib, models/teacher_cluster.joblib baigaa eseh
  - scikit-learn huvilbar Colab-d surgasantai taarch bgaa eseh (taarahgvi bol anhaaruulga)
  - neg jishee suragch deer taamaglal
"""
import os
import sys
import warnings

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import sklearn  # noqa: E402

print("scikit-learn:", sklearn.__version__, "(requirements.txt-d 1.6.1)")
with warnings.catch_warnings(record=True) as w:
    warnings.simplefilter("always")
    from app.model import MODEL_DIR, StudentModel, TeacherCluster  # noqa: E402
    sm, tc = StudentModel(), TeacherCluster()
    for x in w:
        if "version" in str(x.message).lower():
            print("ANHAAR: ", str(x.message)[:200])
            print("  -> Colab-d `import sklearn; sklearn.__version__` haraad requirements.txt-iin huvilbaryg tuuntei ijil bolgo")

print("hawtas:", MODEL_DIR, [f.name for f in MODEL_DIR.glob("*.joblib")])
print("suragchiin zagvar:", sm.name, "OK" if sm.model is not None else "-> BAIHGVI (baseline durem ajillana)")
print("bagshiin KMeans:", "OK" if tc.bundle is not None else "-> BAIHGVI (engiin bosgo ajillana)")
# jishee: 40 dasgal hiisen, 60% zuv, ene sedev deer 5 udaa 2 zuv, suuliin 3-aas 1 zuv
from app.features import FEATURES  # noqa: E402
row = dict(u_n=40, u_acc=0.6, u_sec_mean=35, s_n=5, s_acc=0.4, s_last3=0.33, s_hint_rate=0.2, s_att_mean=1.8, gap_log=2.0, difficulty=2)
p = sm.predict([[row[f] for f in FEATURES]])[0]
print(f"jishee suragch: anh udaa zuv bodoh magadlal = {p:.2f}")
print("bvleg (zov 55%, hint 0.3, oroldlogo 1.6, suuliin20 0.48):", tc.group(0.55, 0.3, 1.6, 0.48))
