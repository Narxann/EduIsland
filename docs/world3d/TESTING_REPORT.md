# Testing report — `feature/3d-world`

Орчин: Godot **4.7.2.stable.official**, Linux. Rendering тест нь gl_compatibility, Xvfb + llvmpipe (software) дээр хийгдсэн.
**Анхаар:** software renderer-ийн FPS бодит утсыг төлөөлөхгүй тул draw call / primitive тоогоор хэмжсэн. Бодит Android утсан дээрх FPS **хараахан шалгагдаагүй**.

## 2026-12-11

| Тест | Команд | Үр дүн |
|---|---|---|
| A-ийн smoke test (36 шалгалт) | `godot --headless --path game -s res://tests/smoke_test.gd` | ✅ **0 FAIL** (өөрчлөлтийн өмнө ба дараа) |
| 3D ертөнцийн шинэ тест (25 шалгалт) | `godot --headless --path game -s res://tests/world3d_test.gd` | ✅ **0 FAIL** |
| B-ийн алхах тест (8 цэг) | `godot --headless --path game -s res://scripts/tools/district_walk_test.gd` | ✅ **8/8** (Академи → plaza → Thermal, Electrical-ийн дотор, Motion Park, шилэн гүүр → Geometry, 2.4 м платформ) |
| Import | `godot --headless --import` | ✅ алдаагүй |

### world3d_test.gd — юуг шалгаж байна вэ
- Дэлгэц нээгдэх, хэвтээ горим (1280×720), гарахад босоо руу буцах.
- Mage-ийн таяг, саваа, номнууд нуугдсан эсэх (алдааны засвар).
- Joystick-оор явах (60 frame-д 8.9 м).
- Камерын 3 горим: мөрөн дээгүүр (spring 3.2, h_offset 0.9), 1-р этгээд (толгой нуугдсан), 3-р этгээд рүү буцах.
- Station-д ойртоход prompt товч гарах ("E · Станц 1 нээх").
- Онооны самбараас хуурамч "--.-" утга арилсан эсэх.
- Бөмбөг: авах → тавих → суллах prompt-ууд дарааллаараа гарах.
- Photogate: **2.4 м налуу, 12 м → t = 2.42 с** (онол: v = √(10/7·g·h) ≈ 5.7 м/с → ≈ 2.1 с; эгнээ солигдох цэг дээрх алдагдлаас болж ~15% удаан). **1.0 м налуу → t = 3.52 с** (онол ≈ 3.3 с). Намхан налуу дээр удаан гэдэг нь ✅ батлагдсан.
- Карт дээр зөв сонголт (s/t) байх, хариулахад Физикийн мэдлэг нэмэгдэх (0 → 10), SyncManager queue-д event орох.
- Барианы хаалга 12 → 4 м болох.
- Станц 2: харьцуулах асуулт гарч, хариулахад мэдлэг нэмэгдэх.
- Зөвлөмж: 1-р нь үнэгүй, 2-р нь 5 coin, coin хүрэлцэхгүй бол авахгүй, 4-өөс илүү авах боломжгүй.

### Гүйцэтгэл (1280×720, gl_compatibility)
| Байрлал | Optimizer-гүй | Optimizer-тэй (batch + culling) |
|---|---|---|
| Академи | 1,370 draw call / 302k prim | **224** / 164k |
| Science талбай | 2,128 / 330k | **400** / 137k |
| Motion Park | 1,715 / 331k | **430** / 140k |

### Гараар шалгах хэрэгтэй (би хийж чадаагүй)
- Бодит Android утас: orientation солигдох, FPS, хүрэлтээр удирдах.
- Компьютер дээр Godot editor-оор: тоглогч хулганы баруун товчоор камер барих, цонхны хэмжээ солигдох.
- Дуу: тоглоомд одоогоор дуу огт байхгүй.

### Screenshot
`docs/world3d/screenshots/`: `w3_academy.png`, `w3_science.png`, `m1_ramps.png`, `m2_carry.png`, `m3_result_card.png`.

## Shat 2 (2026-12-11)
- `tests/world3d_test.gd`: 46 OK / 0 FAIL (motion, circuit 4 stants, nav, map, objective, audio faile).
- `tests/smoke_test.gd`: 0 FAIL (A-iin room-uud `legacy` horimoor).
- Screenshot: `screenshots/u1..u8` (xvfb, 1280x720, Compatibility). Bodit Android utas deer turshaagvi.
