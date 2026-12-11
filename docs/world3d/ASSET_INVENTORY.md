# Asset inventory — EduIsland Science District

Шалгасан огноо: 2026-12-10. Бүх asset-ийг доор жагсаасан **албан ёсны GitHub repo-оос бодитоор татсан**. Godot 4.3 дээр import хийгээд, scene-д ашиглаж, render хийж шалгасан.

## Ашигласан багцууд

| Багц | Эх сурвалж | Лиценз | Import |
|---|---|---|---|
| KayKit Medieval Hexagon Pack 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0 | CC0 1.0 | ✅ |
| KayKit Adventurers 1.0 (Mage) | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 | CC0 1.0 | ✅ |
| KayKit Space Base Bits 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Space-Base-Bits-1.0 | CC0 1.0 | ✅ |
| KayKit Prototype Bits 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Prototype-Bits-1.0 | CC0 1.0 | ✅ |
| KayKit Furniture Bits 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0 | CC0 1.0 | ✅ |
| KayKit Restaurant Bits 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0 | CC0 1.0 | ✅ |
| Kenney Starter Kit City Builder (зөвхөн модел) | https://github.com/KenneyNL/Starter-Kit-City-Builder | Модел CC0, код MIT (кодыг ашиглаагүй) | ✅ |
| Kenney Starter Kit Racing (зөвхөн модел) | https://github.com/KenneyNL/Starter-Kit-Racing | Модел CC0, код MIT (кодыг ашиглаагүй) | ✅ |

KayKit багц бүрийн хавтсанд эх `LICENSE.txt` бий. Kenney-ийн хавтсанд кодын MIT лицензийг хуулсан. CC0 asset-д credit өгөх заавал биш, гэхдээ credit өгөх бол: *"KayKit by Kay Lousberg (kaylousberg.com), Kenney (kenney.nl)"*.

## Asset → орчин

| Asset | Ашигласан орчин | Өнгө өөрчилсөн эсэх |
|---|---|---|
| Space Base `basemodule_B`, `basemodule_E`, `tunnel_straight_A` | Thermal — бөмбөгөр төвийн хажуугийн модулиуд | улбар шар → цэнхэр |
| Space Base `structure_tall` | Electrical — энергийн цамхаг; Plaza — тэмдгийн тулгуур | цэнхэр |
| Space Base `solarpanel`, `windturbine_tall`, `containers_B/D` | Electrical — дээвэр, гадна тал | — |
| Space Base `basemodule_garage`, `cargo_A`, `landingpad_small` | Motion Park — багажны агуулах, ажиглалтын талбай | цэнхэр |
| Space Base `landingpad_large` | Geometry Dimension — гол платформ | улбар шар → нил ягаан |
| Space Base `lights` | Бүх орчин — гудамжны гэрэл | — |
| Prototype `Wall`, `Wall_Doorway`, `Wall_Window_Open/Closed`, `Pillar_A`, `Floor` | Thermal (10 талт), Electrical (тэгш өнцөгт) | лаб бүрт өөр өнгө |
| Prototype `Primitive_Slope`, `Primitive_Cube`, `Primitive_Stairs`, `Primitive_Floor`, `Primitive_Beam` | Motion Park — налуу, старт платформ, шат, хэмжих зам | цайвар чулуу / цэнхэр |
| Prototype `Pillar_B`, `Primitive_Doorway`, `table_medium`, `target_stand_A/B`, `Box_A/B` | Geometry (тавцан, хаалга, ширээ), Motion, Plaza | нил ягаан / цэнхэр |
| Furniture `table_medium_long`, `chair_stool`, `chair_B`, `lamp_table`, `shelf_B_large_decorated`, `cabinet_medium` | Thermal, Electrical, Motion — интерьер | — |
| Restaurant `kitchencounter_straight_A`, `stove_single`, `fridge_A`, `pot_A/B` | Thermal — лабын ширээ, халаах, хөргөх станц | цагаан/цэнхэр |
| Restaurant `jar_A/B/C/D` | Thermal — шилэн сав (шилэн материал) | шилэн материал |
| Kenney `pavement`, `pavement-fountain` | Чулуун зам, Plaza | — |
| Kenney `track-finish` | Motion Park — барианы нуман хаалга | улаан → цэнхэр |
| Medieval Hexagon tiles, trees, rocks, hills | Дүүргийн газар, байгаль (анхны арлын стиль) | — |

**Өнгө өөрчлөх арга:** эх texture-ийг огт хөндөөгүй. `scripts/tools/recolor_atlas.py` нь атласын хуулбарыг `assets/science/recolored/`-д үүсгэж, `assets/materials/kk_*.tres`-ээр material override болгон хэрэглэнэ.

## Restaurant asset-ийг хэрхэн ашигласан

Restaurant-ийн объектуудыг лабын багаж гэж танилцуулаагүй. Зөвхөн хэлбэрээрээ тохирох тавилга, саваар ашигласан: тавцан нь лабын ширээ, зуух нь халаах станцын суурь, хөргөгч нь хөргөх шүүгээ, лонх нь шилэн сав болсон. Жинхэнэ термометр, бикер, горелкийг дараагийн шатанд нэмнэ.

## Байхгүй тул дараагийн шатанд нэмэх (scene дотор `TODO_*` Marker3D)

| Багаж | Лаб | Санал болгох эх сурвалж |
|---|---|---|
| Секундомер, хэмжих тууз | Motion Park | Mint / Quaternius (сайт нээгдвэл) |
| Термометр (2), хэмжээст бикер | Thermal | Mint "science lab" цуглуулга |
| Батарей, утас, резистор, чийдэн, унтраалга, амперметр, вольтметр (4 иж бүрдэл) | Electrical | Mint / MilkAndBanana Lab Assets |
| Хэмжээ өөрчлөх UI slider | Geometry | Godot UI (asset хэрэггүй) |

## Хандаж чадаагүй эх сурвалжууд

| Эх сурвалж | Шалтгаан |
|---|---|
| quaternius.com, mint.gg, getassetpack.com (MilkAndBanana), store.godotengine.org, opengameart.org | Энэ сессийн сүлжээнд хаалттай. Гуравдагч этгээдийн GitHub хуулбарыг зориуд ашиглаагүй. |
| "Vinish" | Линк өгөгдөөгүй тул шалгаагүй |

`claude.ai → Settings → Capabilities` хэсэгт эдгээр домэйныг зөвшөөрвөл дараагийн шатанд нэмж болно. Mint, MilkAndBanana-ийн багцуудын лицензийг тус бүрд нь шалгах шаардлагатай: багцын нэг хэсэг үнэгүй байх нь бүхэлдээ үнэгүй гэсэн үг биш.

## Script-ээр хийсэн туслах объектууд (asset биш)

Шилэн бөмбөгөр, шилэн гүүр, голограм дэлгэц, гэрэлтэх хүрээ, температурын багана, станцын цагираг, налуу дээрх хэмжилтийн зураас, бөмбөг гэсэн 8 зүйлийг Godot-ийн primitive mesh-ээр энгийнээр хийсэн. Geometry Dimension дахь куб, бөмбөрцөг, цилиндр, конус, пирамид, 2D дүрсүүд нь хичээлийн агуулга учраас зориуд математикийн цэвэр дүрсээр үлдээсэн.

---

## 2026-12-11 шинэчлэл: A төсөлтэй нэгтгэсний дараах байдал

| Asset | Эх сурвалж | Лиценз | Attribution | Хаана ашигласан |
|---|---|---|---|---|
| Дээрх KayKit, Kenney бүх багц (B) | дээр жагсаасан | CC0 | Заавал биш | 3D ертөнц (`game/assets/...`, замууд өөрчлөгдөөгүй) |
| KayKit City/Hex/Space (A, `game/assets/kit`) | github.com/KayKit-Game-Assets | CC0 | Заавал биш | A-ийн 2D/3D дэлгэцүүд |
| Sketchfab-ийн 8 загвар (A, `game/assets/sketchfab`) | `assets/sketchfab/CREDITS.md` | **CC BY 4.0** | **Заавал** (CREDITS.md-д бий) | A-ийн лаб, дүр |
| Nunito фонт | Google Fonts | OFL | — | Бүх UI |
| Motion Park-ийн бөмбөг, photogate, хашлага | Godot primitive (кодоор хийсэн туслах объект) | — | — | `world3d/motion/motion_experiment.gd` |

### Хүсэлт (татаж чадахгүй байгаа, танаас хүлээж байна)
| Asset | Албан ёсны хуудас | Аль файл | Хаана хийх |
|---|---|---|---|
| Kenney Interface Sounds | https://kenney.nl/assets/interface-sounds | zip бүтнээр (`Audio/*.ogg`) | `game/assets/audio/kenney_interface/` |
| Kenney Impact Sounds | https://kenney.nl/assets/impact-sounds | zip бүтнээр | `game/assets/audio/kenney_impact/` |
| Kenney Nature Kit (дараагийн шат) | https://kenney.nl/assets/nature-kit | `Models/GLB format/` | `game/assets/kenney/nature_kit/` |
| Vinish Science Lab (CC BY 4.0, заавал биш) | линк хүлээж байна | glTF/GLB + зохиогчийн нэр | `game/assets/lab/vinish/` |

## Shat 2 nemelt
- `game/assets/audio/kenney_interface/`, `kenney_impact/` — Kenney Interface Sounds, Impact Sounds, CC0 (License.txt dotor). Hereglegch upload hiisen.
- Lab-iin ed angi (switch, r5/r9/r15/rx, bulb, plastic, ammeter, voltmeter, battery): odoogoor tembdegt tile. Mint/Vinish model-iig `game/assets/lab/models/<kind>.glb` ner-eer tavibal kod oorchlohgvi solino. Tvvhii faile + license screenshot: `game/assets/lab/mint/`, `game/assets/lab/vinish/`.
- A-iin 3D asset world3d-d ashiglagdaagvi.
