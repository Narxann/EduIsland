# EduIsland UI shinechlel — Concept v1 (2026-12-12)

Status: **waiting for approval.** The concept is not wired into the game; `ui_kit/` and `ui_concept/` are used only for screenshots (`tests/concept_shots.gd`).

Principles: keep B's 3D world as it is. Take no 3D assets or design from A. Gameplay, save, sync, coin and knowledge logic stay unchanged.

| File | Content |
|---|---|
| c0_design_system.png | Colours, type, buttons, pills, nav, 26 icons, spacing/animation rules |
| c1_hub_A.png | Hub option A "Sky glass": left vertical nav, quest ribbon at the top |
| c2_hub_B.png | Hub option B "Adventure board": bottom dock, quest list on the left |
| c3_map.png | Adventure map: stations numbered along one path, island states, detail card |
| c4_lessons.png | Lessons: "continue" card + chapter card grid |
| c5_profile_shop.png | Live Mage preview + wardrobe (hat/cloak/gloves/staff) |
| c6_lab_card.png | Lab question card: measurement table, formula, answers, hint, ask the teacher |
| c7_reward_popup.png | Reward popup + greeting toast + offline notice |

Code: `game/ui_kit/kit.gd` (tokens + components), `game/ui_kit/kit_icon.gd` (SVG icons, rasterised at runtime and cached).
