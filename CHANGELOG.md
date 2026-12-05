# Changelog

These entries document development milestones. The Godot application version remains `0.3`.

## v0.3.2 — Input debugging overlay

- Added an F3 overlay for editor playtesting with raw and processed key state, input source, direction, position, velocity, focus, FPS, survival time, and a short event history.
- Highlighted unexpected input and movement mismatches while recognizing normal stops at the playfield edge.
- Added overlay regression tests and excluded the diagnostics and test scripts from the supplied Windows, Android, and Web export presets.

## v0.3.1 — Input reliability

- Fixed opposing movement keys canceling each other during reversals. The most recently pressed direction now takes priority.
- Separated keyboard holds from mouse and touch targeting, and cleared held input at round reset and window focus loss.
- Added regression coverage for sustained holds, reversals, mixed inputs, focus, life loss, difficulty transitions, and repeated restarts.

## v0.3 — The Flavor Update

- Replaced hearts with BBQ sauce bottles and added recoverable sauce pickups and full-life bonus points.
- Added rare golden ribs, combo scoring up to 5×, and animated milestones.
- Added six vegetable types with timed unlocks, distinct trajectories, and wave scheduling that preserves escape routes.
- Updated the HUD, menu, and **OUT OF SAUCE!** screen. Added procedural visual effects, locally synthesized audio, and a saved mute preference while preserving high scores.

## v0.2 — Difficulty progression

- Added the five time-based difficulty stages, a survival timer, and animated stage announcements.
- Increased fall speed, wave frequency, vegetable proportion, and simultaneous drops over time. Added wave patterns with reachable open lanes and a four-minute cap.

## v0.1 — First playable build

- Built the portrait Godot arcade game with a controllable grill, falling ribs and vegetables, three lives, and local high-score saving.
- Added mouse, keyboard, and touchscreen controls, colorful placeholder graphics, a main menu, and a game-over screen with restart.
