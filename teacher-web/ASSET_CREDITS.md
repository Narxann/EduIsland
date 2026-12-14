# Teacher Web v2 — Asset credits

| Asset | Файл | Эх сурвалж | Лиценз | Credit заавал эсэх | Шалгасан |
|---|---|---|---|---|---|
| Mage дүр (загвар, texture, 4 animation) | `public/models/mage.glb` | Тоглоомын `game/assets/characters/kaykit_adventurers/Mage.glb`. KayKit Adventurers Character Pack 1.0, Kay Lousberg (kaylousberg.com) | CC0 1.0 (`public/models/KAYKIT_LICENSE.txt`) | Үгүй (хүсвэл) | Repo доторх LICENSE.txt |
| Inter Variable фонт | `@fontsource-variable/inter` (npm) | Rasmus Andersson | SIL OFL 1.1 | Үгүй (лицензийг package дотор хадгална) | npm package |
| Ангийн барилга, тавилга, ширээ, сандал, самбар, цонх, тавиур, ном, цаг, ургамал, эмблем, шорооны тоос | `src/features/classroom/scene/*` | Багийн өөрсдийн procedural Three.js geometry. Мод, шохой, самбарын texture-ийг canvas дээр кодоор зурсан | Өөрсдийн | — | — |
| Орчны тусгал | `three/examples/jsm/environments/RoomEnvironment` | three.js | MIT | — | npm package |

## Тэмдэглэл

- **Mage-ийн тухай.** Mage нь тоглоомын үндсэн дүр тул тоглоомтой ижил байлгахын тулд KayKit загварыг ашигласан. Энэ нь "KayKit-ийг үндсэн эх сурвалж болгохгүй" гэсэн дүрмийн цорын ганц, зориудын үл хамаарал.
  Тоглоомын `char_preview.gd`-тэй адил зэвсэг, номыг нуусан. Ширээний ард багшийн дүрд нээлттэй ном үлдээсэн.
  Багшийн малгай, нөмрөгийг тоглоомын `apply_tints`-тэй адил аргаар цэнхэр өнгөөр будсан.
- **Хүрч чадаагүй эх сурвалжууд.** Poly Haven, Sketchfab, ambientCG-ээс asset татах оролдлого энэ ажлын орчны сүлжээнээс 403 алдаа өгсөн.
  Тиймээс ангийн бүх объектыг procedural-аар хийсэн. Гаднаас нэг ч asset татаагүй, тиймээс лиценз шаардлагагүй.
- **Хасагдсан asset-ууд.** `game/assets/`-д commit хийгээгүй байсан Nasha, Low Poly Library, SlavicWorld, azure-realms зэрэг багцыг ашиглаагүй.
