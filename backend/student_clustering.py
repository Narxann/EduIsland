
import os
import joblib
import numpy as np

MODEL_PATH = os.path.join(
    os.path.dirname(__file__),
    "..",
    "models",
    "eduisland_student_model.joblib"
)

model_package = None

if os.path.exists(MODEL_PATH):
    model_package = joblib.load(MODEL_PATH)


def predict_cluster(student_data: dict):
    if model_package is None:
        return {"error": "ML model not loaded"}

    features = model_package["features"]
    kmeans = model_package["kmeans"]
    scaler = model_package["scaler"]
    cluster_names = model_package["cluster_names"]

    values = [[float(student_data[f]) for f in features]]
    scaled = scaler.transform(values)
    cluster = int(kmeans.predict(scaled)[0])

    return {
        "cluster": cluster,
        "cluster_name": cluster_names[cluster]
    }
