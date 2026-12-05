extends Node

const SAVE_PATH := "user://shadowline_profile.cfg"

var game_speed_multiplier: float = 1.0
var difficulty_name: String = "Normal"
var sound_enabled: bool = true
var high_score: int = 0
var last_score: int = 0
var games_played: int = 0
var total_collectibles: int = 0
var unlocked_tricks: int = 0

func _ready() -> void:
	load_profile()

func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	high_score = maxi(0, int(cfg.get_value("profile", "high_score", 0)))
	games_played = maxi(0, int(cfg.get_value("profile", "games_played", 0)))
	total_collectibles = maxi(0, int(cfg.get_value("profile", "total_collectibles", 0)))
	unlocked_tricks = maxi(0, int(cfg.get_value("profile", "unlocked_tricks", 0)))
	sound_enabled = bool(cfg.get_value("settings", "sound_enabled", true))
	difficulty_name = str(cfg.get_value("settings", "difficulty_name", "Normal"))
	var speed_by_difficulty := {"Normal": 1.0, "Fast": 1.25, "Pro": 1.45}
	if not speed_by_difficulty.has(difficulty_name):
		difficulty_name = "Normal"
	game_speed_multiplier = speed_by_difficulty[difficulty_name]

func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "high_score", high_score)
	cfg.set_value("profile", "games_played", games_played)
	cfg.set_value("profile", "total_collectibles", total_collectibles)
	cfg.set_value("profile", "unlocked_tricks", unlocked_tricks)
	cfg.set_value("settings", "sound_enabled", sound_enabled)
	cfg.set_value("settings", "difficulty_name", difficulty_name)
	cfg.set_value("settings", "game_speed_multiplier", game_speed_multiplier)
	var error := cfg.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save player profile (error %s)." % error)

func register_game_started() -> void:
	games_played += 1
	save_profile()

func register_collectible() -> void:
	total_collectibles += 1
	save_profile()

func register_trick() -> void:
	unlocked_tricks += 1
	save_profile()

func register_score(value: int) -> void:
	last_score = maxi(0, value)
	if last_score > high_score:
		high_score = last_score
	save_profile()
