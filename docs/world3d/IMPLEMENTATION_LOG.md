# Implementation log — 3D ертөнц (`feature/3d-world`)

## 2026-12-11 · 1-р шат: B-г A руу оруулах + Motion Park-ийн бодит туршилт

### 1. B-ийн 3D орчныг бүтнээр нь оруулсан
- **Юу өөрчлөгдсөн:** B-ийн `assets/` (KayKit, Kenney), `scenes/` (main_island, science_district/…), `scripts/` (player, science, tools), `resources/`-ийг `game/` руу **`res://` замыг нь өөрчлөхгүйгээр** хуулсан. A-ийн файлтай давхцал гараагүй (урьдчилж шалгасан). B-ийн баримтууд `docs/world3d/`-д байна.
- **Өөрчилсөн файл:** `game/project.godot` — B-ийн input map (WASD, сум, jump, sprint, interact=E) болон шинэ `camera_mode` (C) нэмэгдсэн. Renderer нь A-ийнх хэвээр (gl_compatibility).
- **Дахин ашигласан:** B-ийн бүх scene, загвар. Builder script-үүдийг **хөлдөөсөн**: одоо `--force`-гүйгээр ажиллахгүй, scene-үүд үндсэн эх болсон.

### 2. `world3d` дэлгэц (хэвтээ)
- **Шинэ:** `game/world3d/world3d_screen.gd`
  - Дэлгэц хэвтээ болно: утсанд orientation-оор, компьютерт цонхны хэмжээгээр, мөн `content_scale` 1280×720. Гарахад босоо руу буцна.
  - B-ийн `main_island.tscn`-ийг SubViewport дотор ачаална. B-ийн HUD-ийн оронд A-ийн top bar (буцах, coin, ≡) харагдана.
  - Joystick (A-ийн `VJoystick`), "Үсрэх", "Камер" товч, үйлдлийн нэг prompt товч, дэлгэц чирж харах.
  - **InteractionManager:** `interactable` бүлгээс хамгийн ойрыг сонгож, E эсвэл товчоор ажиллуулна.
  - Станцын карт (баруун тал, A-ийн UI стиль).
  - B-ийн лабуудын дэлгэц дээрх хуурамч тогтмол утгуудыг ("T = 24.0 °C", "U = 4.5 В", "I = 0.30 А") ажиллах үед нь "—"-ээр сольдог.
- **Өөрчилсөн:** `scenes/main.gd` — `world3d` дэлгэцийг бүртгэсэн, `relayout()` нэмсэн. `scenes/world_screen.gd` — газрын зураг дээр "3D Академи" товч нэмсэн.

### 3. Гүйцэтгэл — `game/world3d/world_optimizer.gd` (шинэ)
- Ижил mesh, ижил материалтай статик объектуудыг (hex tile, мод, чулуу) **MultiMesh** болгон нэгтгэдэг.
- Жижиг объектод visibility range тавьж, сүүдэр тусгахгүй болгосон. Label3D зөвхөн 45 м дотор харагдана. Сүүдрийн зай 70 м.
- Compatibility renderer-т зориулж өнгө, контрастыг тохируулсан.
- **Үр дүн** (1280×720, gl_compatibility): Science талбай **2,128 → 400** draw call, Академи **1,370 → 224** (§TESTING_REPORT).

### 4. Тоглогч — `scripts/player.gd` (B-ийн файлыг өргөтгөсөн)
- **Алдааны засвар:** Mage нэг дор таяг, саваа, 2 ном барьсан харагддаг байсныг нуусан.
- **Камерын 3 горим:** 3-р этгээд → мөрөн дээгүүр → 1-р этгээд. Tween-ээр 0.35 с-д шилжинэ. 1-р этгээдэд толгой, малгайг нуудаг. C товч эсвэл дэлгэцийн товчоор солино.
- **Юм авч явах:** `carry()` нь `handslot.r` bone дээр бариулж `PickUp` animation тоглуулна. `drop_to()` нь `Interact` animation тоглуулна. Үйлдлийн animation тоглож байх үед хөдлөхгүй.
- `ext_move` / `ext_jump` (joystick), `controls_locked`.
- Унавал **сүүлийн аюулгүй цэг** рүү буцна (өмнө нь алс эхлэх арал руу буцдаг байсан).

### 5. Interaction систем — `scripts/interaction/interactable.gd` (шинэ, `class_name Interactable`)
- Бүх интерактив объект үүнээс удамшина: `prompt_text(player)`, `interact(player)`, `pick_priority`.
- `scripts/science/experiment_station.gd`-ийг үүн дээр шилжүүлсэн. Station-ий дугаар, гарчиг, алхмуудыг `content/world3d/stations.json`-оос (шинэ, 10 станц) уншина. 3D prompt 64 px болсон.

### 6. Motion & Speed Park — бодит туршилт (Станц 1, 2)
- **Шинэ:** `world3d/motion/motion_experiment.gd`. B-ийн park scene-ийг өөрчлөхгүйгээр ажиллах үед нэмдэг.
  - **Бөмбөг:** RigidBody3D, m = 0.4 кг, r = 0.2 м, үрэлт 1.0, damping 0. Тусдаа collision layer-тэй, налуу ба замтай нь тоглогч мөргөлдөхгүй.
  - **Урсгал:** тавцангаас авах → налуугийн оройд тавих → суллах. Бүгдийг E товч эсвэл дэлгэцийн товчоор хийнэ.
  - **Зай:** барианы хаалгаар 4, 8, 12 м-ээс сонгоно. Хаалга физикээр шилжинэ.
  - **Хугацаа:** 0 м болон s м дээр photogate хэмжинэ. Бөмбөгний байрлалаас interpolate хийж frame-ээс илүү нарийвчлалтай гаргана.
  - **Хүснэгт ба асуулт:** v = s/t асуултын 3 сонголтыг **хэмжсэн утгаас** бодно (s/t, s·t, t/s). Хуурамч утга ашиглахгүй.
  - **Станц 2:** ижил зайд 2 ба түүнээс олон налуу хэмжсэн бол "аль нь хурдан бэ" гэсэн асуулт гарна. Хариуг **бодит хэмжилтээс** тодорхойлно.
  - **Налуугийн харагдах байдал:** эгнээ тус бүр өнгөтэй (улаан, цэнхэр, шар). Өнгөт налуу тууз, цагаан хашлага, "Налуу N · h · °" шошго, өндрийн баганатай. Онооны самбар бодит үр дүнг харуулна.
- **Шинэ:** `world3d/experiment_session.gd` — асуулт, зөвлөмж, багшаас асуух, оноо. MiniGame-тэй ижил SyncManager event (`log_attempt`, `log_help_request`) ашиглана. Physics ch1 r1-тэй холбогдсон.

### 7. Оноо ба зөвлөмжийн дүрэм (шийдвэр 5)
- `autoload/game_state.gd`:
  - `knowledge_by` — Физик, Математикийн мэдлэгийг тусад нь хадгална. `knowledge` (нийт) нь багшийн вэбд зориулж хэвээр үлдсэн.
  - `HINT_MAX = 4`, `HINT_COSTS = [0, 5, 10, 15]`, `hint_cost()`, `buy_hint()`.
- `minigames/minigame.gd`: 2D/lab3d дасгалуудад ижил дүрэм (`room_hints`) мөрдөнө. "3 алдсаны дараа зөвлөмж гэрэлтэнэ" гэсэн одоогийн дүрэм хэвээр.

### Дуусаагүй (TODO)
- 1-р этгээдийн **гар** (Mage-ийн ArmLeft/Right mesh + бээлий shader). Камер бэлэн боловч гар хараахан харагдахгүй.
- Суух (`Sit_Chair_*` animation бэлэн), interior-ийн хаалга.
- Thermal, Electrical, Geometry-ийн туршилтын логик (Станц 3–10 нь "дараагийн шатанд" гэж шударгаар бичигдсэн).
- Академийн 4 өрөө, газрын зураг дээрх байршил, портал, найзаас тусламж хүсэх, дуу (Kenney audio хүлээж байна).

## Shat 2 (2026-12-11): UI/navigation, 1-r etgeedin gar, Tsahilgaan lab

- **Navigation B-iin 3D ertonts deer tovlorson.** `world`, `island3d`, `lab` route -> `world3d` (`args.legacy` bol huuchin delgets). A-iin 3D map, aral, lab rooms urсгалаас гарсан. A-iin save/coin/sync/content logic hevеэрээ.
- Hub: zuun talын nav (Gazriin zurag·M, Hicheeluud·L, Minii dvr), "Daraagiin: Stants N · ... · X m" chip + altan beacon, bvsiin neriig top bar-d haruulna, bairshlaa sanana.
- `WorldMap`: deerees harsan ortho zurag (scene-iin World3D-g ashiglana), gazar/stantsiin marker, togloggchiin sum, zoom, "Zam zaah"/"Shuud ochih", busad aral "udahgvi".
- 1-r etgeed: `FPArms` — Mage.glb-iin 2 dahi instance-aas zovhon gar, arisnii ongo -> beelii (`glove.gdshader`, linear ongoor tohiruulsan), upperarm + lowerarm bone pose. FP-d nav, chip nuugdana.
- `CircuitBench`: Stants 5–8, A-iin physics_circuit (room 3.1–3.3) logic-iig 3D-d. Ohm-iin huuli, plastic -> zadgai, voltmetr tsuvaa -> I≈0, ampermetr zeregtsee -> bogino holboo. Asuult, hint (GameState dvrem), bagshaas asuuh.
- `AudioManager`: Kenney Interface/Impact (CC0) duu, bvh tovchind click.
- Lab-iin ed angi odoohondoo **tembdegt tile**; `res://assets/lab/models/<kind>.glb` bairluulbal avtomataar solino.
