# EduIsland deploy

| Heseg | Haana | Hayag |
|---|---|---|
| Backend (FastAPI) | Render (free, singapore) | https://eduisland-api.onrender.com |
| Bagshiin web | Vercel | https://eduisland-teacher.vercel.app |
| Suragchiin togloom | Android APK (utas) | Drive / Telegram / GitHub Releases, daraa ni Play internal testing |
| Togloomyn web demo | Vercel (zuvhun shuugch, komp'yutert) | https://eduisland-play.vercel.app |
| Ugugdul | Supabase | (uuriin tusul) |

Key-uudiig HEZEE CH repo-d bichihgui: Render, Vercel dashboard-iin Environment Variables-d l oruulna.

## 1. Backend - Render
1. render.com -> New -> Blueprint -> `Narxann/EduIsland`, branch `feature/teacher-web-v2` (merge hiisnii daraa `main`).
2. `render.yaml` unshina. Asuuhad: `SUPABASE_URL`, `SUPABASE_SERVICE_KEY` (`sb_secret_...`), `GEMINI_API_KEY`.
3. Shalgah: `https://eduisland-api.onrender.com/health`.
4. Unegui server 15 min hereglegdeegui bol untdag (sereh ~1 min). Demo-giin umnu `/health`-iig neg neej sereene.
5. `ALLOW_OPEN_CLASS_CREATE`-g production-d HEZEE CH bvv nem.

## 2. Bagshiin web - Vercel
1. vercel.com -> Add New -> Project -> ene repo. Root Directory = `teacher-web`, project ner = `eduisland-teacher`.
2. Environment Variables: `VITE_API_URL=https://eduisland-api.onrender.com`.
3. Settings -> Git -> Production Branch = `feature/teacher-web-v2` (esvel `main` ruu merge hiine).

## 3. Suragchiin APK (Android)
Neg udaa: JDK 17 (`brew install openjdk@17`), Android Studio (SDK), Godot -> Editor Settings -> Export -> Android-d zamuudyg zaana,
Editor -> Manage Export Templates -> Download.

Export: Project -> Export -> **Android** preset (`game/export_presets.cfg`-d belen: arm64 + armv7, Internet zuvshuurul,
`mn.eduisland.game`) -> Export Project (debug APK pilot-d hangalttai). Ur dun: `build/android/EduIsland.apk` (git-d orohgui).

Utsan deer shuud turshih: Settings -> About phone -> Build number 7 udaa -> Developer options -> USB debugging.
USB-eer holbood Godot-iin baruun deed buland Android tovch (one-click deploy), esvel `adb install -r build/android/EduIsland.apk`.

### 3.1 Release keystore (NEG L UDAA, hvvhdvvded tarakhaas umnu)
Shine huvilbar suulgahad Android ijil keystore-oor gariin vseg zursan APK-g l "shinechlel" gej
avna. Oor keystore bol "App not installed" gej aldaa ogno, suragchiin yavts (user://) ustana.
Tiimees neg keystore uusgeed HEZEE CH bvv gee, repo-d bvv hiine.

```bash
# Mac Terminal (JDK 17 dotor keytool bii)
keytool -genkeypair -v -keystore ~/eduisland-release.keystore -alias eduisland \
  -keyalg RSA -keysize 2048 -validity 10000
# nuuts vg asuuna -> 2 udaa ijil vg. Nuuts vg + keystore file-iig Google Drive / USB-d noots bolgo.
```
Godot -> Project -> Export -> Android -> Keystore:
`Release` = `~/eduisland-release.keystore` (bvten zam), `Release User` = `eduisland`, `Release Password` = nuuts vg.
"Export With Debug"-iin chagtyg avch Export Project. (Nuuts vg `.godot/export_credentials.cfg`-d hadgalagdana, git-d orohgvi.)

### 3.2 Shine huvilbar gargah (ved bvr)
1. `game/autoload/sync_manager.gd`: `APP_VERSION_CODE` +1, `APP_VERSION_NAME` (jish. 1.0.1).
2. `game/export_presets.cfg`: `version/code`, `version/name`-iig IJIL bolgo (`tests/update_test.gd` shalgana).
3. Release keystore-oor APK gargaj `deploy/game-web/eduisland.apk` bolgoj Vercel-d deploy.
4. Render -> Environment: `APP_LATEST_CODE`, `APP_LATEST_NAME` (+ `APP_LATEST_NOTES`)-iig shine utgaar.
   Hutsiin huvilbartai utas internet-tei neehed "Шинэ хувилбар · Татах" garna (`GET /app/version`).

## 4. Togloomyn web demo - Vercel
Web demo zuvhun shuugch/bagsh komp'yuteroos togloj uzehed. Suragchid APK ashiglana (offline, hemjee).

1. Godot -> Project -> Export -> **Web** -> Export Project (path belen: `deploy/game-web/index.html`).
   Single-threaded export tul COOP/COEP header hereggui.
   - Export preset-iin `html/head_include` ni `dl-button.js`-iig achaalna: togloom deer "📱 Android апп татах" tovch.
   - Android APK-g `deploy/game-web/eduisland.apk` ner-eer huulna (`download.html` -> "Android апп татах").
     APK 100 MB-aas ih bol Vercel huleen avahgvi baij magadgvi: Google Drive-d tavij, `download.html`-iin
     `id="dl"` tovchnii `href`-iig Drive-iin link-eer solino.
2. `cd deploy/game-web && npx vercel deploy --prod` -> ehnii udaa project ner `eduisland-play`.
   Tatah huudas: https://eduisland-play.vercel.app/download.html (backend `APP_DOWNLOAD_URL`-iin default).
3. Hemjee: ~85MB (pck ~45MB + wasm ~40MB). Vercel Hobby CLI upload 1 deploy-d 100MB hurtel.
   Asset nemehdee hemjeeg hyanana.
4. Backend-iin `CORS_ORIGINS`-d `https://eduisland-play.vercel.app` bii, `CORS_ORIGIN_REGEX` ni Vercel-iin deploy burdiin hayagiig (`...-narxanns-projects.vercel.app`) zuvshuurnu (`render.yaml`).

## Hemjee bagasgah (APK, web)
`export_presets.cfg`-iin `exclude_filter` ashiglagdahgui asset-uudyg hasna (tatsan bagtsuud, ashiglagdahgui sketchfab, testuud).
Shine asset nemvel kodoos ashiglaj baigaa esehiig shalgaad, ashiglahgui bol exclude-d nem.

## 5. Test suragchid (bagshiin web-iig shalgah)
Jinhene hvvhedgvigeer bagshiin web-iin uil ajillagaag (virtual angi, online tuluv, dashboard, ersdel, daalgavar)
shalgahad `backend/tools/simulate_students.py` ashiglana. Togloomtoi yag ijil API-gaar ajillana.

1. Admin -> Ангиуд -> TUSDAA turshiltyn angi uusgene (jish: `Туршилт 8Т`), bagsh onoono (admin ooroo angi harj chadahgui tul `test_bagsh` gh met bagshiin burtgel uusgeed tuund onoono).
   Jinhene suragchtai angid HEZEE CH bvv ajilluul.
2. Mac deer (backend/ hawtsaas):
   ```
   .venv/bin/python tools/simulate_students.py --class <ANGIIN_KOD> --n 8
   ```
   8 "Тест ..." suragch 14 honogiin dasgalyn tuuhtei (sain / dund / sul / ersdeltei) elseh huselt ilgeene.
3. Bagshiin web -> Тохиргоо -> Элсэлт -> batalna.
4. Online bolgoh: `.venv/bin/python tools/simulate_students.py --live --minutes 15`
   (30 sek tutamd heartbeat, shine dasgal, daalgavryn hariult). Ctrl+C -> bugd offline.
5. Duussanii daraa: `.venv/bin/python tools/simulate_students.py --cleanup` (backend/.env-iin Supabase-aas ustgana).
   Turshiltyn angiig admin-aas ustgaj bolno.

## 6. Togloomyg hvvhdvvded tvrshvvleh
- Android APK (3-r heseg) -> Google Drive / Telegram-aar linkeer tarana. Utsan deer "Install unknown apps" zuvshuurul heregtei.
- Ehleed bagsh/ezen hvvhdiin eceg eh-ees zuvshuurul avna (hvvhed nasand hvreegvi), jinhene ner bish togloomyn ner ashiglana.
- Ehleed 3-5 hvvhed, 1 anginn kod. Ajiglah: offline -> online sync, bagshiin web-d haragdah, utasny hurd, APK hemjee.
- Web demo (4-r heseg) zuvhun komp'yuteroos uzehed.
