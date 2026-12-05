# SHADOWLINE — Rooftop Run (Original Edition)


## ▶️ [Play in your browser](https://ziadshaaban1234.github.io/shadowline-rooftop-run/web-build/)

A self-contained 2D parkour chase prototype built with **Godot 4.2+**. The project focuses on quick, readable rooftop movement, timing-based obstacles, a pursuer, collectibles, and a three-sector escape run.

> This is an original genre-inspired project. It does not include or reproduce Vector's proprietary characters, level layouts, animations, artwork, audio, names, or dialogue. Characters and scenery in this project are drawn procedurally in GDScript and the sound effects/music are synthesized at runtime.

## Run the project

1. Install Godot **4.2 or newer**.
2. Extract this ZIP to a folder.
3. Open Godot Project Manager → **Import** → select `project.godot` inside this folder.
4. Open the project and press **F6** to run the main scene, or **F5** to run the project.

No external asset downloads or third-party plugins are required.

## Controls

| Action | Keyboard |
|---|---|
| Jump / trick / speed-vault | `Space`, `W`, or `↑` |
| Slide / fast-drop | `S` or `↓` |
| Pause / resume | `P` or `Esc` |
| Confirm menu buttons | Mouse click or keyboard focus + `Enter` |

On touch devices, use the on-screen **JUMP** and **SLIDE** buttons, or swipe up to jump and down to slide. Hold the buttons to extend the action where supported.

Movement is now stateful rather than a single fixed jump/slide timer: tap or briefly hold jump for variable height, hold Down to sustain a slide and release into recovery, and hold Down in mid-air for a fast-drop. Jump buffering and coyote time help with rooftop transitions. A fresh key press is required for each jump; holding jump will not auto-repeat on landing. A contextual cue at the bottom of the screen calls out the next low or overhead obstacle before it reaches the runner.

## Gameplay systems

- Three progressively faster rooftop sectors.
- Procedurally arranged rooftops, gaps, low obstacles, overhead bars, trick pads, and energy shards.
- Variable-height jump, sustained slide with blended entry/recovery, air fast-drop, speed vault, ledge mantle, landing roll, and aerial trick animation states.
- Pursuer AI that gains ground gradually, jumps rooftop gaps, and reacts once per obstacle without repeating the same vault forever.
- Score, combo, lives, timer, route progress, contextual obstacle warnings, pause, restart, victory, and game-over screens.
- Locally saved high score, run count, collectible total, trick total, difficulty, and sound preference.
- Procedural city skyline, dust, particles, synthesized sound effects, and looping ambient music.

## Version 2 movement and presentation pass

- Corrected the runner's readable side profile so the face points in the direction of travel, the hair trails behind, and the knees flex forward instead of reading as a backward gait, and elbow bends adapt to the arm's swing direction.
- Added a subtle forward-facing visor accent, increased sprint stride and arm drive, and blended the slide pose into and out of the run cycle.
- Shifted the city palette to a dusk/industrial look while keeping the player silhouette readable.
- Fixed the pursuer's repeated obstacle reaction and added gradual chase pressure.
- Normal jump landings no longer force an unnecessary roll; the roll is reserved for hard drops or a held landing input.
- Added touch-screen jump/slide buttons and up/down swipe gestures, with obstacle-specific timing cues in the HUD.

## Technical notes

- Engine: Godot 4.2+ (GL Compatibility renderer).
- Main scene: `main_menu.tscn`.
- All runtime assets are generated in code; the supplied `icon.svg` is an original project icon.
- Player profile is written under the Godot `user://` directory as `shadowline_profile.cfg`.

## Known verification limitation

The source project was inspected and statically checked in the packaging environment, but a Godot executable was not installed there. Therefore a live editor import, runtime play-test, and platform export could not be performed in this environment. Open the project in Godot to let the engine perform its own import and parser checks.

## What this ZIP contains

This is the complete editable Godot **source project**. It is not a precompiled `.exe` or Android `.apk`; use Godot's editor/export workflow to create platform builds. On Windows, `RUN_ON_WINDOWS.bat` starts the project when Godot 4.2+ is available on `PATH`.
