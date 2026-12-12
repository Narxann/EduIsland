# UI/UX v2: implementation report (2026-12-12)

Branch: `feature/ui-redesign` (PR #1 `feature/3d-world` untouched).

## What was done
| Area | Files | Notes |
|---|---|---|
| Godot Theme | `ui/theme/ui_style.gd`, `ui/theme/eduisland_theme.tres`, `tools/build_theme.gd` | All colours, fonts, buttons and panels in one place. `main.theme` = this theme |
| Old UI helper | `scripts/ui.gd` | API unchanged, look moved to v2 → minigame/quiz/lab cards restyled **without touching their logic** |
| Top bar, toast, menu | `scenes/main.gd`, `ui/hud/status_bar.gd` | GP · Physics · Maths shown separately, notifications (sync), profile. Toast is a small glass pill |
| Left rail | `ui/hud/nav_rail.gd` | Map, Journal, Character, Bag, My Progress, Settings; tooltip, active glow |
| 3D HUD | `world3d/world3d_screen.gd`, `scripts/joystick.gd` | Objective chip, icon buttons, journal-paper card. Map/lessons go through the rail |
| World Map | `ui/map/iso_map.gd`, `ui/map/world_map_v2.gd` | Isometric, fixed camera, drag/pinch/zoom, island/station sidebar. Map-only decoration on layer 20, clouds on layer 19 (map does not show them) |
| Lessons | `ui/screens/journal_screen.gd` | Open journal, physics/maths tabs, rewards (knowledge / GP separate) |
| Character | `ui/screens/character_screen.gd`, `ui/character/char_preview.gd`, `scripts/player.gd`, `scripts/fp_arms.gd` | Mage unchanged. Rogue, Knight, Barbarian, Rogue_Hooded unlock with GP, and the chosen character appears in the 3D world, first person included. Weapons hidden |
| Bag / shop | `ui/screens/inventory_screen.gd` | Bag, shop, items to find; cosmetic hat/cloak tints |
| My Progress | `ui/screens/progress_screen.gd` | Physics and maths dashboards separate |
| Settings | `ui/screens/settings_screen.gd` | Sound, profile, sync, teacher, **Credits** |
| Profile | `scenes/profile_screen.gd` | Icon overlapping text fixed, v2 colours |
| GameState | `autoload/game_state.gd` | **Additions only:** CHARACTERS, ITEMS, char/item state, buy and equip. Stored in the profile's `avatar` dictionary, old saves load (defaults Mage, empty bag) |
| lab3d (5 rooms) | `minigames/lab3d.gd` | Colours changed to v2; lamp, stand and thermometer use Mint models. Logic unchanged |

Logic not changed: SaveManager, ContentLoader, SyncManager, hint cost, teacher help, friend help, experiment logic.

## Tests
- `tests/smoke_test.gd`: 0 FAIL
- `tests/world3d_test.gd`: 0 FAIL (map v2: markers, zoom, pan, station sidebar, locked island, teleport, journal)
- `tests/ui_v2_test.gd`: 20/20 (theme, rail tooltip, navigation, character purchase → 3D model + first person, shop, equip, journal → room, old routes)
- `tests/inventory_test.gd`: 14/14 (old save, purchase, equip, save)
- Screenshots: `impl/` at 1280x720; `res_1920x1080.png`, `res_2400x1080.png` (stretch `canvas_items` + `expand`)

## Still missing / next steps
- Five rooms (maths 1.1, 2.1, 3.1, physics 2.1, 2.2) still use the restyled lab3d mini-game. Building B-world stations for them is a separate phase (thermal/geometry).
- Not yet tested on a real Android phone (FPS, touch).
- On the map, stations 5–8 sit close together (show more clearly when zoomed in).

## Design review fixes (2026-12-12, edu-app-reviewer + UI/UX)
- **Contrast (WCAG AA):** primary button ivory-on-emerald was 2.6:1 → background `ACTION #276B62` (4.9:1). Caption text 4.1:1 → 5.2:1. Text on paper 4.3:1 → 6:1.
- **Text size:** card/quiz text 16px → 18px (`UI.SIZE_K` 0.76, minimum 15).
- **Hub title:** "EduIsland · zone" moved into a glass pill (readable over bright sky).
- **Map:** overlapping station markers (5–8) are now pushed apart, with a thin line to their point. Sidebar buttons are pinned at the bottom, content scrolls.
- **Offline / sync:** the bell shows the number of waiting actions; its tooltip says "Офлайн · N үйлдэл хадгалагдсан".
- **My Progress:** each subject has a "Үргэлжлүүлэх: <next task>" button (no empty space, clear next step).
- **Journal:** each task shows its type (3D station / lab exercise / quiz) and status (Done · stars / Do now / Finish the previous one).
- **Onboarding:** on first visit, a 4-step guide (objective → left menu → movement → open station), with skip; shown once.
- Tests: smoke 0 FAIL · world3d 0 FAIL · ui_v2 22/22 · inventory 14/14.
