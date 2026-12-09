# Bad Debt (Godot 4.4)

Open-world crime comedy, Kuroshima 1995. This is the first playable slice:
**Prologue mission P1, "Receipts, Please"** (Shiomi Docks).

## Run it
1. Install Godot 4.4 (standard build, not .NET): https://godotengine.org/download
2. Godot Project Manager > Import > pick `project.godot` > open > press **F5**.
3. If anything is red in the Output panel, copy it and send it back. This slice was written without
   being able to run the engine, so first-run errors are likely and quick to fix.

## Controls
| | Keyboard / mouse | Touch |
|---|---|---|
| Move | WASD / arrows, or left-drag | left half: virtual stick |
| Camera | right-mouse drag | right half: drag |
| Talk / pet / pick | E or Enter | TALK button |
| Umbrella swing | Space or J | HIT button |
| Dialogue | click or E / Space | tap the box |

HUD buttons (top right): **Rain**, **Sun**, **Time-lapse x8**.

## What is in the slice
- Third-person Jun, umbrella attack, two-enemy brawl
- Shiomi Docks block built from code (no imported assets): Fumiko's noodle shop, Sasaki's fish stall, kei van, containers, crane
- Data-driven dialogue and haggling: `data/missions/p1_receipts_please.json` (story lives here, not in code)
- Three ways to finish: haggle him down with the price check, accept the lobsters, or open the umbrella
- Debt clock (+10% every 10 in-game days), ledger entries, receipt card, Face gauge (Kurogane), save at the cat
- Weather: rain soaks every surface and fills puddles; when the mission ends the rain stops and puddles dry
  slowly (ground first, puddles last). Time-lapse button speeds it up.

## Layout
```
scripts/game_state.gd     autoload: debt, flags, ledger, input map
scripts/toon.gd           cel-shaded materials + wetness
scripts/weather.gd        sky, rain, wetness model, puddles
scripts/world_builder.gd  the street
scripts/humanoid.gd       box person builder
scripts/player.gd, npc.gd, enemy.gd
scripts/mission_runner.gd interprets mission JSON (effects, fight, completion)
scripts/dialogue_ui.gd, hud.gd, ui_touch.gd
shaders/puddle.gdshader
data/missions/            one JSON per mission
```

## Placeholders to replace later
Characters are box people, Interest is a box cat, portraits are coloured squares, no audio yet.

## Export to phone
Project > Export > add Android (needs the Android SDK + export templates) or iOS (needs a Mac + Xcode).

## Play in the browser (GitHub Pages)
The `docs/` folder holds a Web export (Godot 4.4.1, Compatibility renderer, no threads).
Repo Settings -> Pages -> Deploy from a branch -> `main` / `/docs`.
Re-export: `godot --headless --export-release Web docs/index.html` (needs the 4.4.1 web export templates).
