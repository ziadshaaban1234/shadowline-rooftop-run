extends Control

@onready var hero_card = $HeroCard
@onready var best_pill = $HeroCard/BestScorePill
@onready var start_btn = $HeroCard/MenuBox/StartButton
@onready var inst_btn = $HeroCard/MenuBox/InstructionsButton
@onready var settings_btn = $HeroCard/MenuBox/SettingsButton
@onready var hci_btn = $HeroCard/MenuBox/HCIGuideButton
@onready var exit_btn = $HeroCard/MenuBox/ExitButton
@onready var diff_btn = $SettingsDialog/SettingsVBox/DifficultyButton
@onready var sound_btn = $SettingsDialog/SettingsVBox/SoundButton

var anim_time: float = 0.0
var clouds: Array = []

func _ready():
	get_tree().paused = false
	$HeroCard/BestScorePill/HighScoreLabel.text = "Best: " + str(GameState.high_score) + "  •  Runs: " + str(GameState.games_played) + "  •  Tricks: " + str(GameState.unlocked_tricks)
	_update_settings_labels()
	
	for i in range(10):
		clouds.append({
			"x": randf_range(-100.0, 1380.0),
			"y": randf_range(35.0, 220.0),
			"w": randf_range(160.0, 300.0),
			"h": randf_range(28.0, 50.0),
			"spd": randf_range(12.0, 26.0)
		})
	
	# Original dark-glass panels and neon accents
	UITheme.style_card(hero_card, UITheme.SURFACE_DARK, UITheme.OUTLINE, 28)
	UITheme.style_pill(best_pill, UITheme.ACCENT_TINT, Color(0.27, 0.88, 0.82, 0.25), 999)
	
	UITheme.style_button(start_btn, "filled")
	UITheme.style_button(inst_btn, "tonal")
	UITheme.style_button(settings_btn, "outlined")
	UITheme.style_button(hci_btn, "outlined")
	UITheme.style_button(exit_btn, "danger")
	UITheme.style_button(diff_btn, "tonal")
	UITheme.style_button(sound_btn, "outlined")
	
	hero_card.modulate.a = 0.0
	hero_card.position.y += 16.0
	var tween = create_tween().set_parallel(true)
	tween.tween_property(hero_card, "modulate:a", 1.0, 0.40).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(hero_card, "position:y", hero_card.position.y - 16.0, 0.40).set_trans(Tween.TRANS_CUBIC)
	
	start_btn.pressed.connect(_start_game)
	inst_btn.pressed.connect(func(): $InstructionsDialog.popup_centered())
	settings_btn.pressed.connect(func(): $SettingsDialog.popup_centered())
	hci_btn.pressed.connect(func(): $HCIDialog.popup_centered())
	exit_btn.pressed.connect(func(): $ExitDialog.popup_centered())
	
	diff_btn.pressed.connect(_on_toggle_difficulty)
	sound_btn.pressed.connect(_on_toggle_sound)
	$ExitDialog.confirmed.connect(func(): get_tree().quit())

func _process(delta):
	anim_time += delta * 14.0
	for cl in clouds:
		cl["x"] -= cl["spd"] * delta
		if cl["x"] + cl["w"] < -120.0:
			cl["x"] = 1360.0
	queue_redraw()

func _start_game() -> void:
	GameState.register_game_started()
	get_tree().change_scene_to_file("res://game.tscn")

func _on_toggle_difficulty():
	if GameState.difficulty_name == "Normal":
		GameState.difficulty_name = "Fast"
		GameState.game_speed_multiplier = 1.25
	elif GameState.difficulty_name == "Fast":
		GameState.difficulty_name = "Pro"
		GameState.game_speed_multiplier = 1.45
	else:
		GameState.difficulty_name = "Normal"
		GameState.game_speed_multiplier = 1.0
	GameState.save_profile()
	_update_settings_labels()

func _on_toggle_sound():
	GameState.sound_enabled = not GameState.sound_enabled
	GameState.save_profile()
	SoundFX.update_music_state()
	_update_settings_labels()

func _update_settings_labels():
	diff_btn.text = "Speed: " + GameState.difficulty_name + " (" + str(GameState.game_speed_multiplier) + "x)"
	sound_btn.text = "Audio & Music: " + ("ON" if GameState.sound_enabled else "OFF")

func _draw():
	var w = size.x
	var h = size.y
	
	var bands = 16
	for i in range(bands):
		var t = float(i) / float(bands)
		var col: Color
		if t < 0.55:
			col = Color(0.13, 0.19, 0.28).lerp(Color(0.39, 0.49, 0.59), t / 0.55)
		else:
			col = Color(0.39, 0.49, 0.59).lerp(Color(0.85, 0.60, 0.43), (t - 0.55) / 0.45)
		draw_rect(Rect2(0, h * t, w, h / float(bands) + 2.0), col)
	
	for cl in clouds:
		draw_rect(Rect2(cl["x"], cl["y"], cl["w"], cl["h"]), Color(1.0, 1.0, 1.0, 0.24))
	
	draw_circle(Vector2(w * 0.22, h * 0.48), 240.0, Color(1.0, 0.98, 0.95, 0.28))
	draw_circle(Vector2(w * 0.22, h * 0.48), 130.0, Color(1.0, 0.99, 0.97, 0.36))
	
	var towers = [
		Rect2(w * 0.02, h * 0.22, 175, h * 0.78),
		Rect2(w * 0.16, h * 0.16, 210, h * 0.84),
		Rect2(w * 0.68, h * 0.18, 205, h * 0.82),
		Rect2(w * 0.84, h * 0.26, 185, h * 0.74)
	]
	for t in towers:
		draw_rect(t, Color(0.25, 0.32, 0.42))
		draw_rect(Rect2(t.position.x, t.position.y, t.size.x * 0.35, t.size.y), Color(0.39, 0.46, 0.55))
		draw_rect(Rect2(t.position.x - 3, t.position.y, t.size.x + 6, 8.0), Color(0.49, 0.56, 0.65))
		for wy in range(int(t.position.y) + 26, int(h) - 100, 32):
			draw_rect(Rect2(t.position.x + 12, wy, t.size.x - 24, 12), Color(0.16, 0.22, 0.31, 0.92))
	
	var roof_y = h - 82.0
	draw_rect(Rect2(0, roof_y, w, 82.0), Color(0.025, 0.035, 0.050))
	var f_top = roof_y - 52.0
	draw_rect(Rect2(24.0, f_top, w * 0.30, 5.0), Color(0.025, 0.035, 0.050))
	for px in range(24, int(w * 0.30) + 24, 70):
		draw_line(Vector2(px, roof_y), Vector2(px, f_top), Color(0.025, 0.035, 0.050), 4.5)
	for mx in range(30, int(w * 0.30) + 14, 12):
		draw_line(Vector2(mx, f_top + 4), Vector2(mx + 12, roof_y - 2), Color(0.055, 0.038, 0.042, 0.85), 1.5)
		draw_line(Vector2(mx + 12, f_top + 4), Vector2(mx, roof_y - 2), Color(0.055, 0.038, 0.042, 0.85), 1.5)
	
	HumanRenderer.draw_human_athlete(self, Vector2(w * 0.11, roof_y - 34.0), "jump", anim_time + 0.5, 0.0, -320.0, true, 1.18)
	HumanRenderer.draw_human_athlete(self, Vector2(w * 0.24, roof_y - 18.0), "jump", anim_time, 0.0, -240.0, false, 1.12)
