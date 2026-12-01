# models/

Colab дээр сургасан файлуудыг Google Drive-ийн `MyDrive/EduIsland/models/` хавтаснаас энд хуулна:

- `student_model.joblib`: сурагчийн загвар (HistGradientBoosting, 8-р анги)
- `teacher_cluster.joblib`: багшийн KMeans (3 бүлэг)
- `config.json`, `metrics.csv`

`.joblib` файлууд GitHub-д орохгүй (.gitignore). Файл байхгүй бол backend энгийн дүрмээр (baseline) ажиллана.
Render дээр deploy хийхдээ build алхамд Drive эсвэл GitHub Release-ээс татаж авна.
