# EduIsland UI/UX redesign v2: audit, design system, plan

Status: **concept, waiting for approval.** No changes to the game's logic or screens. The concept lives only in `ui/concept/` and `tests/concept_v2_shots.gd`.
Branch: `feature/ui-redesign` (PR #1 `feature/3d-world` untouched).

## 1. Current UI screens and their problems

| Screen / file | Current state | Problem |
|---|---|---|
| Top bar (`scenes/main.gd` `_build_top`) | A's 2D bar: title, coin, ☰ | Childish, coin/knowledge mixed together, A's style |
| world3d HUD (`world3d/world3d_screen.gd`) | Left nav with 3 text buttons, objective chip, camera buttons | Text buttons too large, they block the 3D view, no shared design with other screens |
| Map (`world3d/world_map.gd`) | Top-down photo + numbered buttons | Not like a game map, markers crowded, no island-level view |
| Lessons (`scenes/island_screen.gd`) | Text list of chapters/rooms in a 760px column | Plain list, little progress shown, no "quest" feel |
| Character (`scenes/avatar_screen.gd`) | **A's 3D boy**, shop below the fold | Mage not shown (violates the decision); no landscape layout |
| Profile (`scenes/profile_screen.gd`) | Name list | Icon overlaps text, plain |
| Room / quiz (`minigames/*.gd`, `room_screen`) | A's 2D cards, some with A's 3D desk (lab3d) | A's 3D/design still in use |
| Lab card (`world3d/experiment_session.gd`) | Plain Panel/Label | No shared style |
| Toast / menu (`main.gd`) | Black panel that covers the whole screen | Hides content, hard to read |
| Settings | Inside the ☰ menu | Lists everything with the same weight |

## 2. Design system v2 (implemented: `ui/theme/ui_style.gd` → `ui/theme/eduisland_theme.tres`)
- **Colours.** Primary is Deep Navy #172B3A (glass panels). Secondary is Deep Teal #245B62 (selected states). Accent is Antique Gold #D5B66B (GP, active glow, used sparingly). Actions and physics use Emerald #4C9B91. Text and journal paper use Warm Ivory #E9E4D8. Mystery and maths use Mystic Violet #796C9C.
- **Fonts.** Cormorant Garamond for large headings (Display, H1). Inter for the UI, numbers and body text (H2 included, for legibility). Both fully cover Mongolian Ө and Ү.
- **Theme type variations.** Glass, GlassThin, Journal, Slot, Chip, ChipGold, Tooltip / Primary, Ghost, Gold, InkGhost, Rail, RailActive, Tab, TabActive / Display, H1, H2, Title, Body, Caption, Overline, Number, Ink*.
- **Shape.** Radius 8/12, 1px borders, soft shadows, **no blur shader**. Animation is scale only, 0.06–0.12 s.
- **Knowledge.** Physics (emerald, atom) and maths (violet, abacus) are always shown separately. Game Points is gold, coin icon.

## 3. Free resources and licences (`game/assets/ui/CREDITS.md`)
| Resource | Licence | Used | Location |
|---|---|---|---|
| game-icons.net (Lorc, Delapouite, Skoll) | CC BY 3.0 | 34 icons, background removed, white → tinted by modulate | `assets/ui/icons/gi/` + author table |
| Lucide | ISC | 26 utility icons | `assets/ui/icons/lucide/` + LICENSE |
| Inter, Cormorant Garamond (fontsource) | SIL OFL 1.1 | latin+cyrillic+cyrillic-ext merged | `assets/ui/fonts/` + OFL |
| KayKit Adventurers 1.0 | CC0 | Rogue, Knight, Barbarian, Rogue_Hooded (same skeleton as the Mage) | `assets/characters/kaykit_adventurers/` |
| Kenney UI Pack, FreeGameUI | CC0 | **Not used**: sites unreachable from here, and a ready-made pack would bring back the childish look | — |

CC BY 3.0 requires credit inside the app too: add a "Credits" section to Settings.

## 4. Characters
- The Mage stays exactly as it is (default character).
- New characters from the same pack: Мөрдөгч (Rogue, unlocks at level 3), Хамгаалагч (Knight, 300 GP), Уулын баатар (Barbarian, 500 GP), Сүүдрийн судлаач (Rogue_Hooded, legendary, 1200 GP).
- **Game Points only, no real money.** The players are children, so there are no purchases. Characters are cosmetic and give no gameplay advantage.
- Weapons (sword, axe, knife) are hidden on every character because this is an educational game.

## 5. Code change plan (after approval)
1. `project.godot`: `gui/theme/custom = res://ui/theme/eduisland_theme.tres`; stretch `canvas_items` + `expand` (scaling).
2. New `ui/hud/` (HUD scene + script): rail, status bar, objective, joystick, actions. `world3d_screen.gd` builds the HUD from here. Gameplay signals (M/L/E, station_used) stay as they are.
3. `ui/map/iso_map.gd` + `world_map_v2.gd`: isometric map with fixed camera, drag/pinch/zoom, sidebar. Map-only decoration goes on visual layer 20, clouds on layer 19. The gameplay camera excludes layer 20.
4. `ui/journal/lessons_journal.gd`: replaces `island_screen` (ContentLoader reads only; the room-open call stays the same).
5. `ui/character/`: Character + Inventory screens. GameState gets new fields `owned_chars`, `active_char`, `inventory`, saved through `to_dict`/`from_dict`, so **the save format is extended**: old saves still load (defaults filled in).
6. Restyle quiz/hint/result/lab card: `minigame.gd`, `experiment_session.gd` UI functions only (hint costs and help logic unchanged).
7. Profile, My Progress (physics and maths dashboards separate), Settings + Credits.
8. Remove A's 3D (`assets/kit` usage, lab3d room desk, avatar boy) from the flow.
9. After each step: smoke_test + world3d_test + UI navigation tests (rail, tooltip, sidebar, map drag/zoom), checked at 1280x720 / 1920x1080 / 2400x1080.

## 6. Mockups (Godot renders, `docs/ui_redesign/`)
v0 design system · v1 Hub · v2 World Map (+ v2b after drag/zoom) · v3 Lessons journal · v4 Character · v5 Inventory
