# Архитектур

```mermaid
flowchart LR
  subgraph Phone["Сурагчийн утас (Android, offline)"]
    G["Godot 4 апп<br/>3D арал → лаборатори → ширээ (тоглоом)"]
    Q[("user:// queue.json<br/>оролдлого, тусламж")]
    G --> Q
  end
  subgraph Cloud["Сервер (онлайн)"]
    API["FastAPI (Render)<br/>/sync /predict /teacher /ai"]
    DB[("Supabase Postgres<br/>classes, students, events")]
    ML["student_model.joblib<br/>teacher_cluster.joblib"]
    LLM["Gemini API<br/>(нэр илгээхгүй)"]
    API --> DB
    API --> ML
    API --> LLM
  end
  T["Багшийн вэб (React, Vercel)<br/>виртуал анги, сул сэдэв, AI тайлан"]
  Q -- "интернэт орж ирэхэд /sync" --> API
  T -- "ангийн код + түлхүүр" --> API
  C["Colab notebook<br/>Junyi датасет"] -. "сургаад joblib" .-> ML
```

## Өгөгдлийн урсгал
1. Сурагч өрөөнд асуулт бүрт зөв хариулахад апп нэг `attempt` event-ийг `user://queue.json`-д бичнэ. Event-д `skill_id`, оролдлогын тоо, hint, хугацаа орно.
2. "Багшаас асуух" товч дарахад `help` event бичигдэнэ.
3. Интернэттэй болмогц `SyncManager` нь `/sync` руу 50, 50-аар нь илгээнэ. `event_id` давхардахгүй тул дахин илгээсэн ч асуудалгүй.
4. Анх синк хийх үед сервер `local-...` кодыг жинхэнэ `S-XXXXXX` кодоор сольж өгнө.
5. Багшийн вэб `/teacher/classes/{code}/summary`-г 30 секунд тутам дуудна. Сурагч бүрийн хувьд:
   - сүүлийн 20 оролдлогын загварын таамаг,
   - эрсдэлтэй эсэх,
   - KMeans бүлэг,
   - ангийн сул болон сайн сэдвүүд.

## Хувийн мэдээлэл
- Сурагчаас зөвхөн тоглоомын нэр болон ангийн кодыг авна. Жинхэнэ нэр, утас, регистрийн дугаар авахгүй.
- Багшийн түлхүүрийг серверт sha256 хэлбэрээр хадгална.
- Supabase-ийн бүх хүснэгтэд RLS асаалттай. Зөвхөн backend (`service_role`) хандана.
- LLM руу зөвхөн асуулт, хариулт, ангийн статистикийг илгээнэ. Нэр илгээхгүй.

## Тоглоомын бүтэц
- `scenes/world_screen.gd`: 3D дэлхийн газрын зураг (4 хөвөгч арал)
- `world/island_world.gd`: хичээлийн арал = 4 жижиг арал (бүлэг) + гүүр, явган дүр, сэргэх animation
- `scenes/avatar_screen.gd`: дүр тохируулах, дэлгүүр (coin)
- `world/lab_world.gd`: лабораторийн дотор, ширээ бүр нэг өрөө
- `minigames/`: өрөөний тоглоомууд. `MiniGame` суурь нь зөвлөмж, багшаас асуух, синк, оноог хариуцна. `quiz` нь нөөц тоглоом.
- `scenes/island_screen.gd`: жагсаалтан харагдац (хуучин утас, хүртээмжид)

## Агуулгын бүтэц
`game/content/islands.json` → 4 арал → тус бүр 4 бүлэг → тус бүр 4 өрөө. Нэг өрөө нь нэг JSON файл бөгөөд 5–8 асуулттай. Дэлгэрэнгүйг [content-guide.md](content-guide.md)-ээс үзнэ үү.
