# EduIsland – Fantasy World (1-р арал: Ид шидийн академийн арал)

EduIsland-ийн шинэ, тусдаа Godot 4 төсөл. Эхний milestone: **нэг** хөвөгч арал.

![overview](screenshots/overview.png)

## Нээж ажиллуулах

1. **Godot 4.3** (эсвэл 4.3+; Standard хувилбар, .NET хэрэггүй) татах: https://godotengine.org/download
2. Godot → **Import** → энэ хавтасны `project.godot`-г сонгоно.
3. Анх нээхэд asset-уудыг автоматаар import хийнэ (10–30 сек).
4. **F5** (Run Project) → `scenes/main/main_island.tscn` ажиллана.

### Удирдлага
| Товч | Үйлдэл |
|---|---|
| WASD / сумнууд | явах |
| Shift | гүйх |
| Space | үсрэх |
| Хулгана (дэлгэц дээр click хийсний дараа) | камер эргүүлэх |
| Mouse wheel | камерыг ойртуулах / холдуулах |
| Esc | хулганыг чөлөөлөх |

Арлаас унавал эхлэх цэг рүү буцна.

## Бүтэц

```
EduIsland_Fantasy_World/
  project.godot
  assets/
    islands/kaykit_hexagon_tiles/   hex газар (CC0)
    buildings/kaykit_hexagon/       академи, цамхаг, гүүр (CC0)
    nature/kaykit_hexagon/          мод, уул, чулуу, үүл, props (CC0)
    characters/kaykit_adventurers/  Mage дүр (CC0)
    materials/                      болор, үүл, хад, ургамлын material
    effects/                        waterfall.gdshader
    environment/, textures/         (одоохондоо хоосон – HDRI/PBR-д)
  scenes/
    main/main_island.tscn           ГОЛ SCENE
    characters/player.tscn          тоглогч
    environment/                    (дараагийн аралд)
  scripts/
    player.gd                       third-person controller
    floating_crystal.gd, cloud_drift.gd
    tools/build_island.gd           арлыг үүсгэгч (доор үз)
    tools/screenshot.gd, walk_test.gd
  resources/                        үүсгэсэн mesh, collision
  documentation/                    энэ файл, лиценз, screenshot
```

## Арлыг яаж бүтээсэн бэ

Арал гараар чирж байрлуулаагүй, **`scripts/tools/build_island.gd`** script-ээр угсардаг (hex grid, ой, гол, академи, collision бүгд нэг дор). Өөрчлөх бол script-ийн координатыг засаад дахин ажиллуулна:

```
godot --headless --path . -s res://scripts/tools/build_island.gd
```

⚠️ Энэ нь `main_island.tscn`-г **дарж бичнэ**. Editor дээр гараар өөрчилсөн зүйл байвал эхлээд хуулбар ав.

Масштаб: 1 hex tile = 6 м (`S = 3`). Академи нь ×1.9, тоглогч ~1.8 м.

## Бэлэн болсон

- [x] Тусдаа шинэ Godot 4 төсөл, цэвэр хавтасны бүтэц
- [x] Hex tile-уудаас бүтсэн хөвөгч арал + low-poly хадан доод хэсэг
- [x] Ид шидийн академи: цэнхэр шилтгээн, 4 цамхаг, номын сан, салхин цагийн цамхаг, хана, туг
- [x] Ой (≈30 tile), ганц модод, толгод, уул, чулуунууд
- [x] Гол → гүүр → арлын захаас унах хүрхрээ (animated shader + манан)
- [x] Эхлэх жижиг арал + тэнгэрийн гүүр
- [x] Гэрэлтэх болорууд, академийн дээр хөвөх том болор, тойрон хөвөх жижиг болорууд
- [x] Цэцэг (~460), өвс (~1400) – MultiMesh (2 draw call)
- [x] Procedural тэнгэр, нарны гэрэл + сүүдэр, SSAO, бага зэргийн glow, fog, хөдөлгөөнт үүлс
- [x] Collision: газар, барилга, гүүр (trimesh), мод (cylinder)
- [x] Third-person player (KayKit Mage, Idle/Walk/Run/Jump animation), WASD, хулгана, үсрэлт, таталцал
- [x] Автомат тест: тоглогч эхлэх арлаас тэнгэрийн гүүр, голын гүүрээр академийн хаалга хүртэл гүйж хүрсэн (`walk_test.gd`)
- [x] Godot 4.3 дээр нээж, ажиллуулж, screenshot авсан (`documentation/screenshots/`)

## Цаашид хийх

- [ ] **Гүйцэтгэлийг жинхэнэ laptop, утсан дээр хэмжих** (тест software renderer дээр хийгдсэн). Аюулгүй алхам: Forward+ → **Mobile** renderer, SSAO-г унтраах, collision-г энгийн хэлбэрээр солих (одоо ~29k гурвалжин).
- [ ] Арлын доод хадан хэсэг зарим өнцгөөс цайвар нил ягаан харагддаг → texture эсвэл илүү нарийн vertex color
- [ ] Академийн дотор орох, шилтгээний хаалга нээгдэх (одоо гаднаас харагдана)
- [ ] Хүрхрээний доор splash particle, усны дуу, дэвсгэр хөгжим
- [ ] Ой хэт нягт – тоглогч ой дотор явах зам
- [ ] Prompt-д дурдсан бусад эх сурвалжийг (itch.io, poly.pizza, Sketchfab, Poly Haven) өөрийн компьютерээс татаж шалгах – энэ сессээс хандаж чадаагүй (`ASSETS_AND_LICENSES.md`)
- [ ] Хичээлийн контент (JSON level, NPC багш) холбох – EduIsland-ийн тоглоомын логик
- [ ] Android export тест (APK хэмжээ, 30 fps)
