# RibRush

RibRush is an offline portrait arcade game about a North Carolina cookout gone sideways. Move a barbecue grill to catch ribs, dodge vegetables, and keep your sauce bottles stocked. It uses Godot 4 and GDScript, a 720 × 1280 viewport, and the Compatibility renderer. The project includes Windows, Android, and Web export presets.

## Run locally

Open `project.godot` in Godot 4.7.2 or a compatible Godot 4 release and press **F5**. Select **Start game**. The game uses built-in drawing and locally synthesized sound effects. It needs no asset downloads, plugins, or network connection.

| Input | Move the grill |
| --- | --- |
| Keyboard | Hold **← / →** or **A / D** |
| Mouse | Move across the playfield or click a position |
| Touchscreen | Tap or drag across the playfield |

When opposite movement keys overlap, the latest press takes priority. Keyboard movement takes priority over mouse and touch while a movement key is held.

## Gameplay

- Catch regular ribs for 10 base points and rare golden ribs for 100. Build a streak to reach 2×, 3×, 4×, and 5× at 5, 10, 20, and 30 consecutive catches. Missing a rib or catching a vegetable resets the combo.
- Start with three sauce bottles. Vegetables cost a bottle. Sauce pickups restore one bottle or award 50 points when full.
- Falling speed and wave density rise through Warm-up, Heating Up, Grill Master, BBQ Chaos, and Ribocalypse. Broccoli, carrot, onion, cabbage, corn, and bell pepper unlock over the first two minutes. Difficulty caps at four minutes.
- The HUD shows score, best score, sauce, survival time, difficulty, combo, and multiplier. Best score and the sound preference are saved locally by Godot. The game-over screen shows round stats and offers a restart or return to the menu.

## Debugging and tests

In a Godot editor run, press **F3** to toggle the input overlay. Green keycaps show raw key state, and filled dots show keys accepted by the movement system. The overlay also shows the active input method, pointer and touch state, requested and actual direction, position, velocity, focus, FPS, survival time, and recent input events. Red flags an unexpected mismatch. **EDGE STOP** indicates a normal stop at the playfield boundary.

The event history stays in memory. The supplied export presets omit the overlay and test scripts.

Save local export output under `exports/` so Windows and Android builds and the full set of generated Web files stay out of Git. Keep signing keys and export credentials outside the repository.

Run these suites from the project folder using the Godot console executable. Replace `godot` with the installed executable path if it is outside your PATH.

```powershell
godot --headless --path . --script res://tests/flavor_test.gd
godot --headless --path . --script res://tests/movement_test.gd
godot --headless --path . --script res://tests/input_debug_test.gd
```

The suites cover gameplay and persistence, seeded wave safety, mixed-input movement regressions, and overlay isolation. Manual playtesting complements them by checking feel, visual clarity, touch responsiveness, and audio on real devices.

## AI-assisted development

The project has been developed in small iterations with AI assistance for GDScript implementation, debugging, automated tests, and documentation. The project owner defines the features and playtests the results. Manual reports guide fixes, and reproducible failures become regression tests. Balance settings live in `flavor_rules.gd` for future tuning.

See [CHANGELOG.md](CHANGELOG.md) for the version history.
