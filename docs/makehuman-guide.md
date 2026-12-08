# Бодит дүр: MakeHuman + Mixamo → Godot (хувцас, үс солигддог)

Зорилго: PUBG шиг бодит 13–14 настай дүр, үс/дээд/доод хувцас/гутлыг сурагч өөрөө солино.
Код бэлэн (`game/world/human.gd`). Энэ заавраар **нэг файл** гаргаад `game/assets/human/`-д хийхэд л болно.
Хугацаа: ~1.5–2 цаг. Хариуцагч: багийн 1 гишүүн.

## 0. Лиценз (заавал уншина)
- **MakeHuman**: программын системийн assets-ээр (бие, хувцас, үс) хийсэн экспорт нь **CC0** → чөлөөтэй. Community-ийн нэмэлт хувцас татвал лицензийг нь тус бүр шалга (CC0 / CC-BY л авна, CC-BY бол `game/assets/human/CREDITS.md`-д нэрийг бич).
- **Mixamo** (Adobe): дүр rig хийх, animation үнэгүй, тоглоомд ашиглаж болно. Adobe ID хэрэгтэй.
- Брэндийн лого, бодит хүний царайг хуулахгүй.

## 1. MakeHuman-д бие бэлдэх
1. MakeHuman 1.2+ (makehumancommunity.org) суулга.
2. **Main → Macro**: Gender ~50% (эсвэл тусад нь хүү/охин 2 файл), Age ≈ **14 нас** (slider 0.3–0.35), Height дунд. Монгол төрх: Proportions-ийг тэнцвэртэй, Asian slider ~70–80%.
3. **Topologies**: `Proxy` → **Proxy741** (polycount бага, утсанд тохиромжтой).
4. **Skeleton**: `Game engine` сонго.
5. **Pose/Expression**: `T-pose` (Mixamo-д хэрэгтэй).

## 2. Хувцас, үс нэмэх (бүгдийг нэг дор!)
Нэг категорийн **олон** item-ийг зэрэг өмсүүлнэ (давхцаж харагдах нь зүгээр, тоглоом дотор нэг л нь харагдана):
- **Hair**: 3–4 төрөл (богино, урт, сүлжмэл гэх мэт)
- **Clothes → дээд**: футболк, hoodie, куртка, дээл маягийн цамц (3–4)
- **Clothes → доод**: жинс, спорт өмд, юбка (2–3)
- **Shoes**: пүүз, гутал (2)
- **Material**: арьсны өнгө — дунд (дараа нь Godot-д солигдохгүй, тиймээс 2 өөр арьстай хувилбар хийж болно).

## 3. Экспорт → Blender-д нэр өгөх
1. **Files → Export → FBX**, `Feet on ground`, scale **meter**.
2. Blender-д импортлоод **объект бүрийн нэрийг угтвартай болго** (код нэрээр нь танина):
   - бие: `body_main`
   - үс: `hair_short01`, `hair_long01`, `hair_braid01`
   - дээд: `top_tshirt`, `top_hoodie`, `top_jacket`
   - доод: `bottom_jeans`, `bottom_sport`
   - гутал: `shoes_sneaker`, `shoes_boot`
3. Текстуруудыг **1024px** болгож багасга (утсанд). Нийт polycount ≤ **20,000**.
4. **File → Export → FBX** (`human_named.fbx`), Path mode: **Copy + Embed textures**.

## 4. Mixamo-д rig + animation
1. mixamo.com → **Upload Character** → `human_named.fbx`. Auto-rigger цэгүүдийг тавина (эрүү, бугуй, тохой, өвдөг, цавь).
2. Animation **"Idle"** → Download: **FBX, With Skin, 30 fps** → `human_idle.fbx`.
3. Animation **"Walking"** → **In Place ✓** → Download: **FBX, Without Skin** → `walk.fbx`.
4. Blender-д `human_idle.fbx`-ийг нээгээд объектуудын нэр хэвээр эсэхийг шалга → **File → Export → glTF 2.0 (.glb)** → `human.glb`.
   `walk.fbx`-ийг мөн `walk.glb` болгож хөрвүүл.

## 5. Godot-д оруулах
```
game/assets/human/human.glb
game/assets/human/walk.glb
game/assets/human/CREDITS.md   (MakeHuman CC0, Mixamo; CC-BY item байвал зохиогч)
```
Godot-оо нээхэд автоматаар import хийгдэнэ. Код (`HUMAN.available()`) файлыг олмогц:
- тоглоом доторх дүр бүгд энэ бодит дүр болно (`LP.player`),
- **Миний дүр → Үс / Хувцас** табд item бүр товч болж гарна, дарахад шууд солигдоно.

## 6. Шалгах
- Дүр 1.75 м өндөртэй харагдаж байна уу (код автоматаар тааруулна).
- Алхахад Walking, зогсоход Idle тоглож байна уу.
- Хуучин утсанд 30 fps хэвээр үү (polycount, текстур).

## Анхааруулга
- Item нэмэх бол 2–4-р алхмыг дахин хийнэ (бүгд нэг FBX-д байх ёстой).
- Хувцас өмд/цамц доогуур арьс цоорч харагдвал MakeHuman-ий Clothes табд **Hide faces under clothes** (хувцасны доорх биеийг нуух) сонголтыг асаах эсвэл Blender-д бие дээрх тэр хэсгийг устгана.
