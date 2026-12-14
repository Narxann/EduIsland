# EduIsland Teacher Web v2

Багшийн вэб апп-ын шинэ хувилбар (`feature/teacher-web-v2`). Хуучин `web/` хавтас хэвээрээ үлдсэн, энэ хувилбар түүнийг ашиглахгүй.
Godot тоглоом (`game/`) өөрчлөгдөөгүй. Тоглоомын `islands.json`, Mage загварыг зөвхөн уншиж ашигладаг.

## Ажиллуулах

```bash
# 1. Backend (repo-гийн үндсэн хавтаснаас)
cd backend && pip install -r requirements.txt && uvicorn app.main:app --reload

# 2. Багшийн вэб
cd teacher-web
cp .env.example .env        # VITE_API_URL=http://127.0.0.1:8000
npm install
npm run dev                 # http://localhost:5174
```

Нэвтрэхэд **ангийн код** болон **багшийн түлхүүр** хэрэгтэй. Эдгээрийг `POST /teacher/classes` нэг удаа өгдөг.
Түлхүүрийг зөвхөн тухайн tab-ын `sessionStorage`-д хадгална.

## Командууд

| Команд | Юу хийх |
|---|---|
| `npm run dev` | Хөгжүүлэлтийн сервер |
| `npm run typecheck` | TypeScript strict шалгалт (`@ts-nocheck` огт хэрэглээгүй) |
| `npm test` | Unit тест (ангийн зохион байгуулалт, камер) |
| `npm run build` | Production build (`dist/`) |
| `npm run prepare-avatar` | `game/.../Mage.glb`-ээс `public/models/mage.glb`-ийг дахин үүсгэх (4 animation үлдээнэ) |

## Тест fixture (зөвхөн `npm run dev`)

`http://localhost:5174/?fixture=1` (10, 20, 30, 50 ч болно) хаягаар backend-гүйгээр хуурамч ангийг browser дотор үүсгэнэ.

- Sidebar дээр **"ТЕСТ FIXTURE"** гэсэн тэмдэг гарна.
- Backend, өгөгдлийн санд ямар ч сурагч нэмэгдэхгүй.
- Production build-д fixture код огт ордоггүй (`import.meta.env.DEV` нөхцөлтэй dynamic import).

## Бүтэц

```
src/
  api/            backend client, төрлүүд
  auth/           нэвтрэх, session
  layout/         sidebar, 6 цэс
  features/classroom/
    layout.ts           сурагчийн тооноос хамаарсан ширээ/өрөөний хэмжээ, камер (unit тесттэй)
    useClassroom.ts     15 сек тутам шинэчлэх, синкийн төлөв
    scene/              R3F: Room, FurnitureInstances (InstancedMesh), MageAvatar, CameraRig ...
    panel/              самбарын картууд, toolbar, сурагчийн 5 tab-тай панел
  pages/          тохиргоо, дараагийн шатны хуудсууд
```

## Сурагчийн дэлгэрэнгүй (Phase 2)

- `GET /teacher/classes/{code}/students/{student_code}?period=day|week|month|all`
  - **Ахиц:** мэдлэгийн оноо цаг (өдөр) эсвэл өдрөөр (7 хоног / сар / бүх хугацаа), хичээлээр харуулна.
  - **Алдаа ба сул тал:** сэдвүүдийг сурах бичгийн хэсгээр (`textbook_section`) бүлэглэнэ. Асуултын текст, зөв хариулт, тайлбарыг `game/content`-оос `qid`-аар авна (`backend/app/content.py`).
  - **Хичээлүүд:** бүлэг, өрөө (түвшин), сэдэв, гүйцэтгэл, сүүлийн үйл ажиллагаа.
  - **Үйл ажиллагаа:** өрөө эхэлсэн (тухайн өрөөнд хийсэн анхны дасгал), дасгал, өрөө дуусгасан, тусламж.
  - **Өрөө дуусгасныг** зөвхөн `quiz` болон `lab3d` өрөөнд сүүлийн асуултын `qid`-аар тодорхойлж чадна. `physics_ramp`, `physics_circuit` өрөөнд "Хийсэн" гэж л харагдана.
- **Сурагчийн буруу хариултын текст** тоглоомоос ирдэггүй. UI дээр энэ тухай ил бичсэн.
- **"Сурагчийн ахиц" хуудас:** ангийн жагсаалт (эрэмбэлэх, хайх), дээр нь дарахад ижил 5 tab гарна.

## Өгөгдлийн зарчим

- **Онлайн төлөв** зөвхөн тоглоомын heartbeat-ээс гарна (`POST /presence/heartbeat`, 90 секунд). Сүүлийн үйлдлээс таамаглахгүй.
  Heartbeat огт ирээгүй сурагч "Мэдээлэлгүй" гэж харагдана.
- **Синкийн төлөв** (вэб ↔ backend) онлайн төлөвөөс тусдаа.
- **Мэдлэгийн оноо** sync хийгдсэн дасгалаас тоглоомын дүрмээр (`GameState.add_question_result`: 10 / 5 / 3) тооцоологдоно.
- **Game Points (coin)** энэ API, UI-д огт байхгүй.
- **Өнөөдрийн идэвхтэй хугацаа** гэдэг нь дасгал дээр зарцуулсан хугацаа (`attempt.sec`). Тоглоомын нийт хугацаа биш.
- Даалгаврын backend байхгүй тул самбарын 2 карт болон "Даалгавар өгөх" товч "бэлэн болоогүй" төлөвтэй харагдана.

## Тоглоомын heartbeat интеграц (тоглоомын багт)

Тоглоом одоогоор heartbeat илгээдэггүй. Тиймээс бодит ангид бүх сурагч "Мэдээлэлгүй" гэж харагдана. Тоглоом нээлттэй байх үед:

```http
POST /presence/heartbeat
{"student_code": "S-AB12CD", "class_code": "8А-4821", "session_id": "<тоглоом нээх бүрт шинэ uuid>", "state": "active"}
```

- 30 секунд тутам илгээнэ.
- Тоглоом хаагдах үед `"state": "ended"` илгээнэ.
- Supabase дээр `supabase/migrations/0004_presence.sql`-ийг ажиллуулсан байх ёстой.
