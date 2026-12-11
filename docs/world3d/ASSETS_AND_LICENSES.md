# Asset, эх сурвалж, лиценз

Шалгасан огноо: 2026-12-10. Бүх файлыг доорх албан ёсны repo-оос **бодитоор татаж**, Godot 4.3 дээр import хийж шалгасан.

## Ашигласан asset-ууд

| # | Asset | Эх сурвалж (URL) | Формат | Лиценз | Attribution |
|---|-------|------------------|--------|--------|-------------|
| 1 | **KayKit – Medieval Hexagon Pack 1.0** (Kay Lousberg) | https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0 (зохиогчийн сайт: https://kaylousberg.com/game-assets) | glTF (.gltf + .bin + PNG texture) | **CC0 1.0** | Заавал биш. Credit өгөх бол: "KayKit by Kay Lousberg – www.kaylousberg.com" |
| 2 | **KayKit – Adventurers Character Pack 1.0** (зөвхөн `Mage.glb` + `mage_texture.png`) | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 | GLB (rig + 76 animation) | **CC0 1.0** | Заавал биш (дээрхтэй адил) |

Эх LICENSE.txt файлууд asset бүрийн хавтсанд хуулагдсан.

### Төсөлд хаана байгаа вэ
- `assets/islands/kaykit_hexagon_tiles/` – hex газрын tile-ууд (base, coast, rivers, roads)
- `assets/buildings/kaykit_hexagon/blue/` – шилтгээн, цамхаг, сүм (номын сан), салхин тээрэм
- `assets/buildings/kaykit_hexagon/neutral/` – гүүр, хана, хашаа
- `assets/nature/kaykit_hexagon/nature/` – мод, ой, толгод, уул, чулуу, үүл, усны ургамал
- `assets/nature/kaykit_hexagon/props/` – туг, торх, хайрцаг, шуудай, хувин
- `assets/characters/kaykit_adventurers/` – Mage (тоглогчийн дүр)

Эх файлуудыг өөрчлөөгүй. Material/өнгийг scene дотор `material_override`-оор тохируулсан.

## Script-ээр үүсгэсэн (manual) элементүүд

Сонгосон багцуудад байхгүй байсан тул KayKit-ийн low-poly, flat-shaded хэв маягт тааруулж код/шейдерээр хийсэн:

| Элемент | Файл | Яагаад |
|---|---|---|
| Хөвөгч арлын доод хадан хэсэг | `resources/island_underside_mesh.res`, `islet_underside_mesh.res` | KayKit-д хөвөгч арлын доод хэсэг байхгүй |
| Ид шидийн болор (cluster + хөвөгч том болор) | `resources/crystal_mesh.res`, `floating_gem_mesh.res`, `assets/materials/crystal_*.tres` | Болор asset байхгүй |
| Хүрхрээ (mesh + shader) | `resources/waterfall_mesh.res`, `assets/effects/waterfall.gdshader` | Хүрхрээ asset байхгүй |
| Цэцэг, өвс (MultiMesh) | `resources/flower_mesh.res`, `grass_tuft_mesh.res` | Цэцэг asset байхгүй |

Эдгээрийг `scripts/tools/build_island.gd` дахин үүсгэдэг.

## Шалгасан боловч ашиглаагүй

| Эх сурвалж | Үр дүн |
|---|---|
| **Fantasy Free – Godot** (ithappystudios) https://github.com/ithappystudios/Fantasy-Free-Godot | Татаж шалгасан. Лиценз нь **AGPL-3.0** (copyleft) – тоглоомдоо оруулбал бүх эх кодоо AGPL-ээр нээх шаардлага гарч магадгүй. Start-up болгох төлөвлөгөөтэй тул **ашиглаагүй**. Мөн FBX формат. |
| **Kenney – Starter Kit 3D Platformer** https://github.com/KenneyNL/Starter-Kit-3D-Platformer | Татаж шалгасан (код MIT, asset CC0). Өнгөний palette нь KayKit-тэй таарахгүй тул art style нэгдмэл байлгахын тулд ашиглаагүй. |

## Хандаж чадаагүй эх сурвалжууд (сессийн сүлжээний хязгаар)

Доорх сайтууд энэ ажлын орчны network allowlist-д ороогүй тул **хандаж, татаж, лицензийг нь шалгаж чадаагүй**. Ямар нэг asset-ийг тэндээс татсан гэж бодохгүй байгаарай.

| Эх сурвалж | Хайх үг (prompt-оос) |
|---|---|
| https://itch.io/ | "Floating Isles Godot 4 Project" |
| https://poly.pizza/ | "Low-Poly Sky Islands – 30 Models", "Low Poly World – 368 Models" |
| https://sketchfab.com/ | "Floating Sky Islands – 5 Complete Models" (CC BY 4.0 бол attribution шаардлагатай) |
| https://quaternius.com/ | Nature / Fantasy packs |
| https://kenney.nl/assets | 3D assets |
| https://polyhaven.com/ | HDRI sky |
| https://ambientcg.com/ | PBR textures |

Эдгээрийг өөрийн компьютерээс татаж `assets/` руу нэмбэл дараагийн алхамд ашиглаж болно. Анхаарах зүйл: poly.pizza, Sketchfab-ийн ихэнх загвар **CC BY** – credit заавал өгнө. Мөн өөр зохиогчийн low-poly asset-ийг KayKit-тэй хольж хэрэглэхэд өнгө, масштаб зөрөх эрсдэлтэй.
