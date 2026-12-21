
import os
import joblib
import numpy as np

# Загварын файлын зам
BASE_DIR = os.path.dirname(os.path.dirname(__file__))
MODEL_PATH = os.path.join(
    BASE_DIR,
    "models",
    "eduisland_student_model.joblib"
)

# Сургасан ML загварыг ачаалах
model_package = joblib.load(MODEL_PATH)

kmeans = model_package["kmeans"]
scaler = model_package["scaler"]
features = model_package["features"]
cluster_names = model_package["cluster_names"]


def predict_cluster(student_data: dict):
    """
    Сурагчийн үзүүлэлтээр KMeans кластер тодорхойлно.
    """

    # Сургалтын үеийн feature дарааллыг хадгалах
    input_data = [[
        float(student_data[feature])
        for feature in features
    ]]

    # Өгөгдлийг өмнөх scaler-аар хувиргах
    scaled_data = scaler.transform(input_data)

    # Кластер таамаглах
    cluster_id = int(kmeans.predict(scaled_data)[0])

    # Кластерын нэр авах
    cluster_name = cluster_names[cluster_id]

    return {
        "status": "success",
        "cluster_id": cluster_id,
        "cluster_name": cluster_name,
        "features": {
            feature: student_data[feature]
            for feature in features
        }
    }
