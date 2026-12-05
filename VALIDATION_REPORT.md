# Validation Report — SHADOWLINE Enhanced Edition

## Static and numerical checks completed

- Confirmed all 9 `res://` resource references resolve to files in the project.
- Confirmed all 31 gameplay-script node paths and all 14 main-menu-script node paths exist in their scene trees, including the touch buttons and contextual action-hint panel.
- Checked GDScript string / bracket delimiter balance across all six scripts. This is a static text check, not a Godot parser run.
- Verified every `UITheme` constant referenced by the scripts is defined.
- Verified the main-menu dialog properties remain single-line scene entries with escaped newlines.
- Reviewed the side-view animation geometry and corrected forward knee articulation plus swing-aware elbow bends; added a small forward-facing visor cue.
- Verified keyboard, touch-button, and swipe instructions are present in the project documentation and menu.

## Movement and level fairness simulations

- Short jump profile: about 74 px peak height and 0.55 s airborne time. Across the three sector speeds (435 / 490 / 545 px/s), that gives about 239 / 270 / 300 px of forward travel.
- Held jump profile: about 215 px peak height and 0.95 s airborne time, giving about 413 / 466 / 518 px of forward travel.
- Procedural rooftop layouts were sampled with 5,000 deterministic random seeds. Gaps remained in the 135–195 px range. Low/high obstacles were placed at least 326 px after landing, with at least 275 px of clear runway after the obstacle.
- A 0.65 s slide covers about 283 px at the slowest sector speed. The modeled high-beam clearance distance from the cue point is 270 px; holding Slide extends the action.
- The action hint appears in advance (`GET READY`) and changes to `NOW` as the obstacle approaches.

## Engine-level test limitation

The Godot executable is not installed in this packaging environment. Therefore this report does **not** claim that the Godot editor parser, live gameplay, touch-device behavior, or export pipeline has been run. The new touch APIs (`DisplayServer.is_touchscreen_available()` and `BaseButton.button_down` / `button_up`) are present in the Godot 4.2 documentation, but an actual device test is still required. Open the project in Godot 4.2+ for the final engine-level play-test.
