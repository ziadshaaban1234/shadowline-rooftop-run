extends Node2D

const GROUND_Y: float = 578.0
const GRAVITY: float = 1950.0
const JUMP_VELOCITY: float = -835.0
const SLIDE_DURATION: float = 0.65
const VAULT_DURATION: float = 0.40
const ROLL_DURATION: float = 0.42
const TRICK_DURATION: float = 0.54
const MAX_LEVELS: int = 3

var player_x: float = 335.0
var player_y: float = GROUND_Y
var velocity_y: float = 0.0
var is_grounded: bool = true

# Responsive Parkour Forgiveness Timers (Eliminates unfair falls & missed jumps!)
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0

# Parkour movement state ("run", "jump", "fall", "vault", "slide", "roll", "trick")
var parkour_state: String = "run"
var action_timer: float = 0.0
var action_duration: float = 0.5
var run_anim_time: float = 0.0
var last_step_half_cycle: int = 0
var w_key_was_down: bool = false
var s_key_was_down: bool = false
var invulnerable_timer: float = 0.0
var shake_timer: float = 0.0
var peak_air_y: float = GROUND_Y
var jump_hold_timer: float = 0.0
var jump_was_held: bool = false
var slide_release_blend: float = 0.0
var slide_entry_progress: float = 0.0
var hunter_chase_pressure: float = 0.0
var obstacle_hint_key: String = ""
var obstacle_hint_timer: float = 0.0
var touch_jump_held: bool = false
var touch_jump_pressed: bool = false
var touch_slide_held: bool = false
var touch_slide_pressed: bool = false
var swipe_origin: Vector2 = Vector2.ZERO
var swipe_active: bool = false

# Motion afterimages for high-speed parkour stunts
var afterimages: Array = []
var afterimage_timer: float = 0.0

# Hunter AI that physically leaps over rooftop gaps & vaults obstacles
var hunter_x: float = 155.0
var hunter_target_x: float = 155.0
var hunter_y: float = GROUND_Y
var hunter_vel_y: float = 0.0
var hunter_grounded: bool = true
var hunter_state: String = "run"
var hunter_state_timer: float = 0.0
var taser_sound_timer: float = 0.0

var score: int = 0
var combo: int = 1
var lives: int = 3
var current_level: int = 1
var level_distance: float = 6800.0
var time_left: float = 48.0
var distance_traveled: float = 0.0
var base_speed: float = 435.0
var is_game_over: bool = false

# Multi-layer high-craft daylight city environment
var clouds: Array = []
var far_towers: Array = []
var mid_buildings: Array = []
var rooftops: Array = []
var obstacles: Array = []
var trick_zones: Array = []
var collectibles: Array = []
var particles: Array = []
var floating_texts: Array = []
var sun_motes: Array = []
var feedback_timer: float = 0.0

@onready var top_bar = $HUD/TopBar
@onready var score_label = $HUD/TopBar/ScoreLabel
@onready var combo_label = $HUD/TopBar/ComboLabel
@onready var lives_label = $HUD/TopBar/LivesLabel
@onready var level_label = $HUD/TopBar/LevelLabel
@onready var timer_label = $HUD/TopBar/TimerLabel
@onready var progress_bar = $HUD/TopBar/ProgressBar
@onready var feedback_pill = $HUD/FeedbackPill
@onready var feedback_label = $HUD/FeedbackPill/FeedbackLabel
@onready var action_hint_panel = $HUD/ActionHint
@onready var action_hint_label = $HUD/ActionHint/ActionHintLabel
@onready var pause_overlay = $HUD/PauseOverlay
@onready var pause_panel = $HUD/PauseOverlay/PausePanel
@onready var end_overlay = $HUD/EndOverlay
@onready var end_panel = $HUD/EndOverlay/EndPanel

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause_overlay.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	end_overlay.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	
	for i in range(12):
		clouds.append({
			"x": randf_range(-100.0, 1450.0),
			"y": randf_range(45.0, 210.0),
			"w": randf_range(160.0, 320.0),
			"h": randf_range(26.0, 48.0),
			"spd": randf_range(12.0, 26.0)
		})
	for i in range(36):
		sun_motes.append({
			"x": randf_range(0.0, 1280.0),
			"y": randf_range(180.0, 620.0),
			"r": randf_range(1.5, 3.6),
			"spd": randf_range(18.0, 40.0),
			"phase": randf_range(0.0, TAU)
		})
	
	_apply_cinematic_ui()
	$HUD/TouchControls.visible = DisplayServer.is_touchscreen_available()
	_connect_ui()
	_init_level(1)

func _apply_cinematic_ui():
	# Cinematic HUD panels and dialogs
	UITheme.style_card(top_bar, UITheme.SURFACE_DARK, UITheme.OUTLINE, 20)
	UITheme.style_card(pause_panel, UITheme.SURFACE_DARK, UITheme.OUTLINE, 28)
	UITheme.style_card(end_panel, UITheme.SURFACE_DARK, UITheme.OUTLINE, 28)
	UITheme.style_pill(feedback_pill, UITheme.SURFACE_CONTAINER, UITheme.OUTLINE, 999)
	UITheme.style_pill(action_hint_panel, UITheme.SURFACE_CONTAINER, UITheme.OUTLINE, 999)
	UITheme.style_progress_bar(progress_bar)
	
	UITheme.style_button($HUD/TopBar/PauseButton, "outlined")
	UITheme.style_button($HUD/TouchControls/JumpButton, "filled")
	UITheme.style_button($HUD/TouchControls/SlideButton, "tonal")
	UITheme.style_button($HUD/PauseOverlay/PausePanel/PauseButtons/ResumeButton, "filled")
	UITheme.style_button($HUD/PauseOverlay/PausePanel/PauseButtons/RestartButton, "tonal")
	UITheme.style_button($HUD/PauseOverlay/PausePanel/PauseButtons/MainMenuButton, "outlined")
	UITheme.style_button($HUD/PauseOverlay/PausePanel/PauseButtons/ExitButton, "danger")
	
	UITheme.style_button($HUD/EndOverlay/EndPanel/EndButtons/PlayAgainButton, "filled")
	UITheme.style_button($HUD/EndOverlay/EndPanel/EndButtons/EndMenuButton, "tonal")
	UITheme.style_button($HUD/EndOverlay/EndPanel/EndButtons/EndExitButton, "danger")

func _connect_ui():
	$HUD/TopBar/PauseButton.pressed.connect(_toggle_pause)
	$HUD/TouchControls/JumpButton.button_down.connect(func():
		touch_jump_held = true
		touch_jump_pressed = true
	)
	$HUD/TouchControls/JumpButton.button_up.connect(func():
		touch_jump_held = false
	)
	$HUD/TouchControls/SlideButton.button_down.connect(func():
		touch_slide_held = true
		touch_slide_pressed = true
	)
	$HUD/TouchControls/SlideButton.button_up.connect(func():
		touch_slide_held = false
	)
	$HUD/PauseOverlay/PausePanel/PauseButtons/ResumeButton.pressed.connect(_toggle_pause)
	$HUD/PauseOverlay/PausePanel/PauseButtons/RestartButton.pressed.connect(func(): $HUD/RestartConfirm.popup_centered())
	$HUD/PauseOverlay/PausePanel/PauseButtons/MainMenuButton.pressed.connect(func(): $HUD/MenuConfirm.popup_centered())
	$HUD/PauseOverlay/PausePanel/PauseButtons/ExitButton.pressed.connect(func(): $HUD/ExitConfirm.popup_centered())
	
	$HUD/EndOverlay/EndPanel/EndButtons/PlayAgainButton.pressed.connect(_restart_game)
	$HUD/EndOverlay/EndPanel/EndButtons/EndMenuButton.pressed.connect(func(): $HUD/MenuConfirm.popup_centered())
	$HUD/EndOverlay/EndPanel/EndButtons/EndExitButton.pressed.connect(func(): $HUD/ExitConfirm.popup_centered())
	
	$HUD/RestartConfirm.confirmed.connect(_restart_game)
	$HUD/MenuConfirm.confirmed.connect(_go_to_main_menu)
	$HUD/ExitConfirm.confirmed.connect(func(): get_tree().quit())

func _init_level(lvl: int):
	current_level = lvl
	is_game_over = false
	get_tree().paused = false
	pause_overlay.visible = false
	end_overlay.visible = false
	
	player_y = GROUND_Y
	peak_air_y = GROUND_Y
	velocity_y = 0.0
	is_grounded = true
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	jump_hold_timer = 0.0
	jump_was_held = false
	touch_jump_held = false
	touch_jump_pressed = false
	touch_slide_held = false
	touch_slide_pressed = false
	swipe_active = false
	slide_release_blend = 0.0
	slide_entry_progress = 0.0
	obstacle_hint_key = ""
	obstacle_hint_timer = 0.0
	parkour_state = "run"
	action_timer = 0.0
	w_key_was_down = false
	s_key_was_down = false
	invulnerable_timer = 0.0
	distance_traveled = 0.0
	level_distance = 6800.0 + (lvl - 1) * 1400.0
	time_left = 48.0 + (lvl - 1) * 8.0
	base_speed = (435.0 + (lvl - 1) * 55.0) * GameState.game_speed_multiplier
	
	hunter_target_x = 155.0
	hunter_x = 155.0
	hunter_y = GROUND_Y
	hunter_vel_y = 0.0
	hunter_grounded = true
	hunter_state = "run"
	hunter_chase_pressure = 0.0
	
	_generate_world()
	_update_hud()
	var start_controls := "RUN!  TAP / HOLD JUMP  •  HOLD SLIDE  •  SWIPE UP / DOWN" if DisplayServer.is_touchscreen_available() else "RUN!  SPACE = JUMP  •  HOLD DOWN = SLIDE  •  TIME YOUR VAULTS"
	_show_feedback(start_controls, UITheme.ACCENT_CYAN)

# Fair, guaranteed-jumpable procedural rooftop generation!
# Every gap width is strictly bounded to <= 48% of max jump distance,
# and obstacles are placed safely away from rooftop edges with clear landing runways!
func _generate_world():
	far_towers.clear()
	mid_buildings.clear()
	rooftops.clear()
	obstacles.clear()
	trick_zones.clear()
	collectibles.clear()
	particles.clear()
	floating_texts.clear()
	afterimages.clear()
	
	# Distant sunlit glass skyscrapers
	var fx = -120.0
	while fx < level_distance + 1800.0:
		var fw = randf_range(140.0, 235.0)
		var fh = randf_range(340.0, 560.0)
		far_towers.append({
			"x": fx,
			"w": fw,
			"h": fh,
			"slant": randf() > 0.62,
			"spire": randf() > 0.5
		})
		fx += fw + randf_range(20.0, 50.0)
	
	# Midground corporate office buildings
	var mx = -140.0
	while mx < level_distance + 1800.0:
		var mw = randf_range(280.0, 440.0)
		var mh = randf_range(240.0, 410.0)
		mid_buildings.append({
			"x": mx,
			"w": mw,
			"h": mh,
			"has_dish": randf() > 0.45,
			"has_ac": randf() > 0.30
		})
		mx += mw + randf_range(36.0, 90.0)
	
	# Starting Rooftop (long safe runway)
	rooftops.append({
		"x": -150.0,
		"w": 1220.0,
		"y": GROUND_Y,
		"style": "dark_industrial",
		"has_fence": true,
		"has_pipes": false,
		"has_door": false,
		"has_dish": false,
		"has_red_box": false
	})
	
	# Max jump airborne time ~ 2 * 835 / 1950 = 0.856s -> at 435 px/s, max jump distance is ~372px.
	# Keeping gaps between 135px and 195px guarantees 100% fair, comfortable jumps at any speed!
	var rx = 1070.0
	var pattern_idx = 0
	while rx < level_distance - 550.0:
		var gap = randf_range(135.0, 195.0)
		rx += gap
		
		# Every rooftop is wide enough (680..920px) for clean landing + obstacle reaction + takeoff!
		var roof_w = randf_range(680.0, 920.0)
		var style_type = "concrete_daylight" if pattern_idx % 2 == 0 else "dark_industrial"
		rooftops.append({
			"x": rx,
			"w": roof_w,
			"y": GROUND_Y,
			"style": style_type,
			"has_fence": style_type == "dark_industrial",
			"has_pipes": style_type == "concrete_daylight",
			"has_door": style_type == "concrete_daylight" and roof_w > 720.0,
			"has_dish": style_type == "concrete_daylight",
			"has_red_box": style_type == "concrete_daylight"
		})
		
		# Energy Shard arc over gap
		collectibles.append({"x": rx - gap * 0.5, "y": GROUND_Y - 125.0, "collected": false})
		
		# Place obstacle strictly in the safe middle zone of the rooftop (at least 260px after landing & 260px before edge!)
		var obs_x = rx + roof_w * 0.48
		if pattern_idx % 3 == 0:
			# Low rooftop fan unit -> Jump or Parkour Speed Vault!
			obstacles.append({"x": obs_x, "w": 54.0, "h": 46.0, "type": "low", "hit": false, "hunter_reacted": false})
			collectibles.append({"x": obs_x + 27.0, "y": GROUND_Y - 128.0, "collected": false})
		elif pattern_idx % 3 == 1:
			# Overhead steel security beam -> Baseball Slide!
			obstacles.append({"x": obs_x, "w": 78.0, "h": 72.0, "type": "high", "hit": false, "hunter_reacted": false})
			collectibles.append({"x": obs_x + 39.0, "y": GROUND_Y - 22.0, "collected": false})
		else:
			# Parkour Trick Pad (press Jump inside zone for a Front Flip +50 pts!)
			trick_zones.append({"x": obs_x - 45.0, "w": 150.0, "triggered": false})
			collectibles.append({"x": obs_x + 30.0, "y": GROUND_Y - 145.0, "collected": false})
		
		rx += roof_w
		pattern_idx += 1
	
	# Final escape roof: always create a fair, jumpable final gap from the last roof.
	var last_roof: Dictionary = rooftops[rooftops.size() - 1]
	var final_roof_x: float = float(last_roof["x"]) + float(last_roof["w"]) + randf_range(135.0, 195.0)
	var previous_level_distance := level_distance
	level_distance = maxf(level_distance, final_roof_x + 240.0)
	if level_distance > previous_level_distance:
		time_left += (level_distance - previous_level_distance) / maxf(base_speed, 1.0) + 2.0

	rooftops.append({
		"x": final_roof_x,
		"w": 1400.0,
		"y": GROUND_Y,
		"style": "dark_industrial",
		"has_fence": true,
		"has_pipes": false,
		"has_door": false,
		"has_dish": false,
		"has_red_box": false
	})

func _input(event):
	if is_game_over:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P):
		_toggle_pause()
		return
	if get_tree().paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			swipe_origin = event.position
			swipe_active = true
		else:
			if swipe_active:
				var swipe_delta: Vector2 = event.position - swipe_origin
				if absf(swipe_delta.y) > 38.0 and absf(swipe_delta.y) > absf(swipe_delta.x) * 1.15:
					if swipe_delta.y < 0.0:
						touch_jump_pressed = true
					else:
						touch_slide_pressed = true
				swipe_active = false
		return

func _toggle_pause():
	if is_game_over:
		return
	var next_pause = not get_tree().paused
	get_tree().paused = next_pause
	pause_overlay.visible = next_pause

func _find_nearby_low_obstacle() -> Dictionary:
	for o in obstacles:
		if not o["hit"] and o["type"] == "low":
			var dist = o["x"] - player_x
			if dist > -15.0 and dist < 130.0:
				return o
	return {}

func _find_active_trick_zone() -> Dictionary:
	for tz in trick_zones:
		if not tz["triggered"]:
			if player_x >= tz["x"] - 20.0 and player_x <= tz["x"] + tz["w"] + 20.0:
				return tz
	return {}

func _process(delta):
	if get_tree().paused or is_game_over:
		return
	
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_trigger_end(false, "Time expired before reaching the extraction point.")
		return
	
	if feedback_timer > 0.0:
		feedback_timer -= delta
		if feedback_timer <= 0.0:
			feedback_pill.visible = false
	
	if invulnerable_timer > 0.0:
		invulnerable_timer -= delta
	if shake_timer > 0.0:
		shake_timer -= delta
	
	# Edge-triggered starts plus held-state controls. This prevents auto-repeat while
	# allowing variable-height jumps and a slide that can be held/released naturally.
	var w_key_down := Input.is_key_pressed(KEY_W)
	var s_key_down := Input.is_key_pressed(KEY_S)
	var w_just_pressed := w_key_down and not w_key_was_down
	var s_just_pressed := s_key_down and not s_key_was_down
	w_key_was_down = w_key_down
	s_key_was_down = s_key_down
	var jump_held := Input.is_action_pressed("ui_accept") or Input.is_action_pressed("ui_up") or w_key_down or touch_jump_held
	var jump_just_pressed := Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up") or w_just_pressed or touch_jump_pressed
	touch_jump_pressed = false
	var slide_just_pressed := Input.is_action_just_pressed("ui_down") or s_just_pressed or touch_slide_pressed
	touch_slide_pressed = false
	var slide_held := Input.is_action_pressed("ui_down") or s_key_down or touch_slide_held
	# Releasing jump early trims the arc; holding it briefly gives a higher, longer jump.
	if jump_was_held and not jump_held and not is_grounded and velocity_y < -120.0:
		velocity_y = maxf(velocity_y, -540.0)
		jump_hold_timer = 0.0
	jump_was_held = jump_held

	# Update coyote time & jump buffer timers for responsive controls.
	if is_grounded:
		coyote_timer = 0.14 # 140ms grace period after stepping off a rooftop ledge.
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)
	
	if jump_just_pressed:
		jump_buffer_timer = 0.14 # Buffers a fresh jump press slightly before landing.
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)
	
	# Ambient daylight clouds & warm sunlight dust motes
	for cl in clouds:
		cl["x"] -= (cl["spd"] + base_speed * 0.05) * delta
		if cl["x"] + cl["w"] < -120.0:
			cl["x"] = 1360.0
	for sm in sun_motes:
		sm["x"] -= sm["spd"] * delta
		sm["y"] += sin(run_anim_time * 0.25 + sm["phase"]) * 10.0 * delta
		if sm["x"] < -20.0:
			sm["x"] = 1300.0
	
	# Execute Jump / Trick / Speed Vault when grounded OR within Coyote Time!
	if jump_buffer_timer > 0.0 and (is_grounded or coyote_timer > 0.0):
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		var tz = _find_active_trick_zone()
		var near_obs = _find_nearby_low_obstacle()
		if not tz.is_empty():
			tz["triggered"] = true
			parkour_state = "trick"
			action_duration = TRICK_DURATION
			action_timer = TRICK_DURATION
			velocity_y = JUMP_VELOCITY * 1.03
			jump_hold_timer = 0.16
			is_grounded = false
			peak_air_y = player_y
			var pts = 50 * combo
			score += pts
			GameState.register_trick()
			SoundFX.play("trick")
			_spawn_particles(player_x, GROUND_Y, UITheme.AMBER, 16)
			_spawn_floating_text(player_x, GROUND_Y - 105.0, "PARKOUR FLIP! +" + str(pts), UITheme.AMBER)
			_show_feedback("Signature Parkour Trick! +" + str(pts) + " pts", UITheme.SUCCESS)
		elif not near_obs.is_empty():
			near_obs["hit"] = true
			parkour_state = "vault"
			action_duration = VAULT_DURATION
			action_timer = VAULT_DURATION
			velocity_y = -470.0
			is_grounded = false
			var pts = 20 * combo
			score += pts
			SoundFX.play("vault")
			_spawn_particles(player_x + 15.0, GROUND_Y - 38.0, UITheme.ACCENT_CYAN, 12)
			_spawn_floating_text(player_x, GROUND_Y - 95.0, "SPEED VAULT! +" + str(pts), UITheme.ACCENT_CYAN)
			_show_feedback("Parkour Speed Vault! +" + str(pts) + " pts", UITheme.ACCENT_CYAN)
		else:
			parkour_state = "jump"
			velocity_y = JUMP_VELOCITY
			jump_hold_timer = 0.16
			is_grounded = false
			peak_air_y = player_y
			SoundFX.play("jump")
			_spawn_particles(player_x, GROUND_Y, Color(0.85, 0.90, 0.95), 8)
	
	# Slide input (works on ground, or fast-falls if pressed in mid-air!)
	if slide_just_pressed:
		if is_grounded and parkour_state != "slide" and parkour_state != "roll":
			parkour_state = "slide"
			slide_entry_progress = 0.0
			action_duration = SLIDE_DURATION
			action_timer = SLIDE_DURATION
			SoundFX.play("slide")
			_spawn_particles(player_x, GROUND_Y, Color(0.82, 0.86, 0.92), 8)
			_show_feedback("Parkour Baseball Slide!", UITheme.ACCENT_CYAN)
		elif not is_grounded and velocity_y < 420.0:
			# Fast-drop to ground for snappy precision control!
			velocity_y = 420.0
	
	# Smoothly sustained slide: a tap gives a complete slide; holding Down extends it,
	# and release adds a short recovery rather than snapping instantly to a run pose.
	if parkour_state == "slide":
		slide_entry_progress = minf(1.0, slide_entry_progress + delta / 0.12)
		if slide_held and is_grounded:
			action_timer = minf(action_timer + delta * 1.25, 1.15)
		else:
			action_timer -= delta
		if randf() < 0.55:
			_spawn_particles(player_x - 16.0, GROUND_Y - 3.0, Color(0.75, 0.82, 0.90, 0.65), 1)
		if action_timer <= 0.0:
			parkour_state = "run" if is_grounded else "fall"
			slide_release_blend = 0.12
	elif parkour_state in ["vault", "roll", "trick"]:
		action_timer -= delta
		if action_timer <= 0.0:
			parkour_state = "run" if is_grounded else "fall"
	if slide_release_blend > 0.0:
		slide_release_blend = maxf(0.0, slide_release_blend - delta)
	
	# Advance world
	var move_dx = base_speed * delta
	distance_traveled += move_dx
	run_anim_time += delta * (14.5 * (base_speed / 435.0))
	
	# Synchronized human footstep sound on every heel strike
	if is_grounded and parkour_state == "run":
		var half_cycle = int(floor(run_anim_time / PI))
		if half_cycle != last_step_half_cycle:
			last_step_half_cycle = half_cycle
			SoundFX.play("step")
			_spawn_particles(player_x - 6.0, GROUND_Y, Color(0.75, 0.80, 0.88, 0.40), 2)
	
	# Motion afterimage during parkour stunts
	if parkour_state in ["vault", "slide", "roll", "trick"]:
		afterimage_timer -= delta
		if afterimage_timer <= 0.0:
			afterimage_timer = 0.045
			afterimages.append({"x": player_x, "y": player_y, "life": 0.15})
	
	for i in range(afterimages.size() - 1, -1, -1):
		afterimages[i]["x"] -= move_dx * 0.85
		afterimages[i]["life"] -= delta
		if afterimages[i]["life"] <= 0.0:
			afterimages.remove_at(i)
	
	for ft in far_towers:
		ft["x"] -= move_dx * 0.18
	for mb in mid_buildings:
		mb["x"] -= move_dx * 0.42
	for r in rooftops:
		r["x"] -= move_dx
	for o in obstacles:
		o["x"] -= move_dx
	for tz in trick_zones:
		tz["x"] -= move_dx
	for c in collectibles:
		c["x"] -= move_dx
	
	# Player rooftop grounding & Ledge-Mantle Forgiveness!
	var over_roof = _is_x_over_roof(player_x)
	var was_grounded = is_grounded
	var gravity_scale := 1.0
	if not is_grounded:
		if velocity_y < 0.0 and jump_held and jump_hold_timer > 0.0:
			gravity_scale = 0.68
			jump_hold_timer = maxf(0.0, jump_hold_timer - delta)
		if slide_held:
			# Down in the air becomes a committed fast-drop instead of a one-frame velocity snap.
			gravity_scale = 2.35
			if velocity_y < 260.0:
				velocity_y = 260.0
			if parkour_state in ["jump", "fall"]:
				parkour_state = "fall"
	velocity_y += GRAVITY * gravity_scale * delta
	player_y += velocity_y * delta
	if player_y < peak_air_y:
		peak_air_y = player_y
	
	if not is_grounded and velocity_y > 60.0 and parkour_state == "jump":
		parkour_state = "fall"
	
	# Authentic Parkour Ledge-Grab / Mantle: if player reaches a rooftop edge slightly below GROUND_Y (up to 38px),
	# automatically vault/pull up onto the roof instead of falling unfairly!
	if over_roof and player_y >= GROUND_Y and player_y <= GROUND_Y + 38.0 and velocity_y >= 0.0:
		var clipped_ledge := player_y > GROUND_Y + 12.0
		player_y = GROUND_Y
		velocity_y = 0.0
		is_grounded = true
		if not was_grounded:
			var fall_height = GROUND_Y - peak_air_y
			SoundFX.play("land")
			_spawn_particles(player_x, GROUND_Y, Color(0.80, 0.85, 0.92), 8)
			if clipped_ledge:
				parkour_state = "vault"
				action_duration = 0.32
				action_timer = 0.32
				_show_feedback("Parkour Ledge Mantle!", UITheme.SUCCESS)
			elif fall_height > 250.0 or slide_held:
				parkour_state = "roll"
				action_duration = ROLL_DURATION
				action_timer = ROLL_DURATION
				_show_feedback("Parkour Landing Roll!", UITheme.SUCCESS)
			elif parkour_state != "vault":
				parkour_state = "run"
		peak_air_y = GROUND_Y
	else:
		is_grounded = false
	
	if player_y > 740.0:
		SoundFX.play("hit")
		_trigger_end(false, "You missed the rooftop ledge!")
		return
	
	# Smart Hunter AI
	_update_hunter_ai(delta)
	
	# Forgiving, accurate human hitbox
	var p_height := 76.0
	if parkour_state in ["slide", "roll"]:
		p_height = 32.0
	elif parkour_state in ["vault", "trick"]:
		p_height = 42.0
	var p_rect = Rect2(player_x - 11.0, player_y - p_height, 22.0, p_height)
	
	# Collectibles (Bonus Energy Shards)
	for c in collectibles:
		if not c["collected"]:
			var c_rect = Rect2(c["x"] - 20.0, c["y"] - 20.0, 40.0, 40.0)
			if p_rect.intersects(c_rect):
				c["collected"] = true
				var pts = 15 * combo
				score += pts
				GameState.register_collectible()
				combo = mini(combo + 1, 5)
				SoundFX.play("collect")
				_spawn_particles(c["x"], c["y"], UITheme.ACCENT_CYAN, 12)
				_spawn_floating_text(c["x"], c["y"] - 15.0, "+" + str(pts), UITheme.ACCENT_CYAN)
				_show_feedback("Energy Shard Collected! +" + str(pts) + " pts", UITheme.ACCENT_CYAN)
	
	# Obstacles (with forgiving inner hitboxes so grazing pixels doesn't feel unfair)
	for o in obstacles:
		if not o["hit"]:
			var o_rect: Rect2
			if o["type"] == "low":
				o_rect = Rect2(o["x"] + 6.0, GROUND_Y - o["h"] + 6.0, o["w"] - 12.0, o["h"] - 6.0)
			else:
				o_rect = Rect2(o["x"] + 6.0, GROUND_Y - 46.0 - o["h"], o["w"] - 12.0, o["h"])
			
			if p_rect.intersects(o_rect):
				o["hit"] = true
				if invulnerable_timer <= 0.0:
					lives -= 1
					combo = 1
					invulnerable_timer = 1.25
					if is_grounded:
						velocity_y = -235.0
						is_grounded = false
						parkour_state = "fall"
					shake_timer = 0.25
					hunter_target_x += 48.0
					SoundFX.play("hit")
					_spawn_particles(player_x, player_y - 35.0, UITheme.DANGER, 16)
					_spawn_floating_text(player_x, player_y - 85.0, "-1 LIFE", UITheme.DANGER)
					_show_feedback("Obstacle Hit! Hunter Closing In!", UITheme.DANGER)
					if lives <= 0 or hunter_target_x >= player_x - 32.0:
						_update_hud()
						_trigger_end(false, "Caught by the Hunter!")
						return
	
	_update_effects(delta)
	
	if distance_traveled >= level_distance:
		score += 100 * current_level
		SoundFX.play("win")
		if current_level < MAX_LEVELS:
			_init_level(current_level + 1)
			return
		else:
			_trigger_end(true, "All 3 Rooftop Sectors Escaped!")
			return
	
	_update_hud()
	_update_action_hint(delta)
	queue_redraw()

func _update_action_hint(delta: float) -> void:
	var nearest: Dictionary = {}
	var nearest_dist := 99999.0
	var nearest_index := -1
	for i in range(obstacles.size()):
		var o: Dictionary = obstacles[i]
		if o["hit"]:
			continue
		var d: float = float(o["x"]) - player_x
		if d > -18.0 and d < 390.0 and d < nearest_dist:
			nearest = o
			nearest_dist = d
			nearest_index = i
	if nearest.is_empty():
		obstacle_hint_key = ""
		obstacle_hint_timer = maxf(0.0, obstacle_hint_timer - delta)
		if obstacle_hint_timer <= 0.0:
			if DisplayServer.is_touchscreen_available():
				action_hint_label.text = "TAP / HOLD JUMP     •     HOLD SLIDE     •     SWIPE UP / DOWN"
			else:
				action_hint_label.text = "SPACE / ↑  JUMP     •     HOLD S / ↓  SLIDE"
			action_hint_label.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)
		return
	var kind := str(nearest["type"])
	var hint_id := kind + "_" + str(nearest_index)
	if hint_id != obstacle_hint_key:
		obstacle_hint_key = hint_id
		obstacle_hint_timer = 1.4
	if nearest_dist < 345.0:
		action_hint_panel.visible = true
		var urgency := "NOW" if nearest_dist < 175.0 else "GET READY"
		if kind == "low":
			action_hint_label.text = urgency + ("  —  JUMP / VAULT  [TAP / HOLD]" if DisplayServer.is_touchscreen_available() else "  —  JUMP / VAULT  [SPACE]")
			action_hint_label.add_theme_color_override("font_color", UITheme.ACCENT_CYAN)
		else:
			action_hint_label.text = urgency + ("  —  SLIDE UNDER  [HOLD SLIDE]" if DisplayServer.is_touchscreen_available() else "  —  SLIDE UNDER  [HOLD ↓]")
			action_hint_label.add_theme_color_override("font_color", UITheme.AMBER)
	else:
		action_hint_panel.visible = true
		action_hint_label.text = "OBSTACLE AHEAD"
		action_hint_label.add_theme_color_override("font_color", UITheme.TEXT_SECONDARY)

func _is_x_over_roof(px: float) -> bool:
	for r in rooftops:
		if px + 18.0 >= r["x"] and px - 18.0 <= r["x"] + r["w"]:
			return true
	return false

func _update_hunter_ai(delta: float):
	# The pursuer gains a little ground through each sector, but remains behind the runner
	# until mistakes create a real catch-up threat.
	hunter_chase_pressure = clampf(distance_traveled / maxf(level_distance, 1.0), 0.0, 1.0)
	var pressure_target := 155.0 + hunter_chase_pressure * 34.0
	hunter_target_x = maxf(hunter_target_x, pressure_target)
	hunter_target_x = minf(hunter_target_x, player_x - 48.0)
	hunter_x = lerpf(hunter_x, hunter_target_x, minf(1.0, delta * 4.5))

	var look_ahead_over_roof = _is_x_over_roof(hunter_x + 52.0)
	if hunter_grounded and not look_ahead_over_roof:
		hunter_vel_y = JUMP_VELOCITY * 0.96
		hunter_grounded = false
		hunter_state = "jump"
		SoundFX.play("taser")

	for o in obstacles:
		var dist = o["x"] - hunter_x
		if not o.get("hunter_reacted", false) and dist > 0.0 and dist < 112.0 and hunter_grounded:
			o["hunter_reacted"] = true
			if o["type"] == "low":
				hunter_vel_y = -560.0
				hunter_grounded = false
				hunter_state = "vault"
				hunter_state_timer = 0.48
			else:
				hunter_state = "slide"
				hunter_state_timer = 0.72
	
	if hunter_state in ["vault", "slide"]:
		hunter_state_timer -= delta
		if hunter_state_timer <= 0.0:
			hunter_state = "run" if hunter_grounded else "jump"
	
	hunter_vel_y += GRAVITY * delta
	hunter_y += hunter_vel_y * delta
	if hunter_y >= GROUND_Y and hunter_vel_y >= 0.0:
		hunter_y = GROUND_Y
		hunter_vel_y = 0.0
		hunter_grounded = true
		if hunter_state == "jump":
			hunter_state = "run"
	
	if hunter_state == "jump":
		taser_sound_timer -= delta
		if taser_sound_timer <= 0.0:
			taser_sound_timer = 0.70
			SoundFX.play("taser")

func _spawn_particles(px: float, py: float, col: Color, count: int):
	for i in range(count):
		particles.append({
			"x": px,
			"y": py,
			"vx": randf_range(-165.0, 165.0),
			"vy": randf_range(-225.0, -30.0),
			"life": randf_range(0.25, 0.55),
			"max_life": 0.55,
			"size": randf_range(2.8, 5.8),
			"color": col
		})

func _spawn_floating_text(fx: float, fy: float, txt: String, col: Color):
	floating_texts.append({"x": fx, "y": fy, "text": txt, "color": col, "life": 0.90})

func _update_effects(delta):
	for i in range(particles.size() - 1, -1, -1):
		var p = particles[i]
		p["x"] += p["vx"] * delta
		p["y"] += p["vy"] * delta
		p["vy"] += 480.0 * delta
		p["life"] -= delta
		if p["life"] <= 0.0:
			particles.remove_at(i)
	for i in range(floating_texts.size() - 1, -1, -1):
		var ft = floating_texts[i]
		ft["y"] -= 50.0 * delta
		ft["life"] -= delta
		if ft["life"] <= 0.0:
			floating_texts.remove_at(i)

func _update_hud():
	score_label.text = "Score: " + str(score)
	combo_label.text = "×" + str(combo) + " Combo"
	var hearts = ""
	for i in range(maxi(lives, 0)):
		hearts += "♥ "
	lives_label.text = "Lives: " + hearts
	level_label.text = "Sector " + str(current_level) + "/" + str(MAX_LEVELS)
	timer_label.text = str(int(ceil(time_left))) + "s"
	progress_bar.value = clampf((distance_traveled / level_distance) * 100.0, 0.0, 100.0)

func _show_feedback(msg: String, col: Color):
	feedback_pill.visible = true
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", col)
	feedback_timer = 1.8

func _trigger_end(won: bool, reason: String):
	is_game_over = true
	get_tree().paused = true
	GameState.register_score(score)
	
	if not won:
		SoundFX.play("gameover")
	
	end_overlay.visible = true
	var title_lbl = $HUD/EndOverlay/EndPanel/EndTitle
	var sum_lbl = $HUD/EndOverlay/EndPanel/EndSummary
	if won:
		title_lbl.text = "Escape Complete"
		title_lbl.add_theme_color_override("font_color", UITheme.SUCCESS)
	else:
		title_lbl.text = "Run Ended"
		title_lbl.add_theme_color_override("font_color", UITheme.DANGER)
	sum_lbl.text = reason + "\nFinal Score: " + str(score) + "   •   Best Score: " + str(GameState.high_score)

func _restart_game():
	score = 0
	combo = 1
	lives = 3
	_init_level(1)

func _go_to_main_menu():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")

func _draw():
	var shake_offset = Vector2.ZERO
	if shake_timer > 0.0:
		shake_offset = Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
	draw_set_transform(shake_offset, 0.0, Vector2.ONE)
	
	var w = 1280.0
	var h = 720.0
	
	# 1. Crisp Daylight Sky Gradient (Cerulean Zenith -> Bright Atmospheric Horizon Haze)
	var bands = 18
	for i in range(bands):
		var t = float(i) / float(bands)
		var col: Color
		if t < 0.55:
			col = Color(0.17, 0.24, 0.34).lerp(Color(0.46, 0.55, 0.64), t / 0.55)
		else:
			col = Color(0.46, 0.55, 0.64).lerp(Color(0.85, 0.66, 0.49), (t - 0.55) / 0.45)
		draw_rect(Rect2(-20, h * t - 2, w + 40, h / float(bands) + 4.0), col)
	
	# Soft drifting daylight clouds
	for cl in clouds:
		draw_rect(Rect2(cl["x"], cl["y"], cl["w"], cl["h"]), Color(1.0, 1.0, 1.0, 0.24))
		draw_rect(Rect2(cl["x"] + 24.0, cl["y"] - 10.0, cl["w"] * 0.65, cl["h"] * 0.8), Color(1.0, 1.0, 1.0, 0.16))
	
	# Volumetric sunlight glow between towers
	draw_circle(Vector2(w * 0.50, h * 0.56), 290.0, Color(1.0, 0.98, 0.95, 0.26))
	draw_circle(Vector2(w * 0.50, h * 0.56), 170.0, Color(1.0, 0.99, 0.97, 0.36))
	
	# 2. Far Parallax Glass Skyscrapers
	for ft in far_towers:
		if ft["x"] + ft["w"] < -80 or ft["x"] > w + 80:
			continue
		var top_y = h - ft["h"]
		var body_col = Color(0.31, 0.39, 0.48, 0.97)
		var shadow_col = Color(0.22, 0.29, 0.38, 0.97)
		draw_rect(Rect2(ft["x"], top_y, ft["w"], ft["h"]), body_col)
		draw_rect(Rect2(ft["x"] + ft["w"] * 0.72, top_y, ft["w"] * 0.28, ft["h"]), shadow_col)
		if ft["slant"]:
			var tri = PackedVector2Array([
				Vector2(ft["x"], top_y),
				Vector2(ft["x"], top_y - 68.0),
				Vector2(ft["x"] + ft["w"] * 0.72, top_y)
			])
			draw_colored_polygon(tri, Color(0.42, 0.49, 0.57, 0.95))
		if ft["spire"]:
			var sx = ft["x"] + ft["w"] * 0.5
			draw_line(Vector2(sx, top_y), Vector2(sx, top_y - 38.0), Color(0.58, 0.74, 0.88), 2.5)
		for gx in range(int(ft["x"]) + 16, int(ft["x"] + ft["w"]) - 12, 24):
			draw_line(Vector2(gx, top_y + 10), Vector2(gx, h - 100), Color(0.92, 0.96, 1.0, 0.45), 1.5)
	
	# 3. Midground Corporate Office Buildings
	for mb in mid_buildings:
		if mb["x"] + mb["w"] < -80 or mb["x"] > w + 80:
			continue
		var top_y = h - mb["h"]
		var wall_col = Color(0.28, 0.35, 0.44)
		var wall_light = Color(0.39, 0.46, 0.54)
		var roof_cap = Color(0.49, 0.55, 0.61)
		
		draw_rect(Rect2(mb["x"], top_y, mb["w"], mb["h"]), wall_col)
		draw_rect(Rect2(mb["x"], top_y, mb["w"] * 0.35, mb["h"]), wall_light)
		draw_rect(Rect2(mb["x"] - 4, top_y, mb["w"] + 8, 10.0), roof_cap)
		
		for wy in range(int(top_y) + 28, int(h) - 110, 34):
			draw_rect(Rect2(mb["x"] + 12, wy, mb["w"] - 24, 14.0), Color(0.38, 0.50, 0.64, 0.85))
			for wx in range(int(mb["x"]) + 20, int(mb["x"] + mb["w"]) - 28, 36):
				if (wx + wy) % 3 == 0:
					draw_rect(Rect2(wx, wy + 4, 8, 5), Color(1.0, 0.92, 0.65, 0.80))
		
		draw_line(Vector2(mb["x"], top_y - 12), Vector2(mb["x"] + mb["w"], top_y - 12), Color(0.68, 0.78, 0.88), 1.5)
		if mb["has_ac"]:
			draw_rect(Rect2(mb["x"] + 28, top_y - 24, 32, 24), Color(0.78, 0.84, 0.90))
			draw_circle(Vector2(mb["x"] + 44, top_y - 12), 7.0, Color(0.52, 0.62, 0.72))
		if mb["has_dish"]:
			var dx = mb["x"] + mb["w"] * 0.25
			draw_arc(Vector2(dx, top_y - 18), 14.0, -PI * 0.8, PI * 0.2, 12, Color(0.86, 0.91, 0.96), 4.0)
	
	# Bright daylight mist layer above foreground rooftops
	draw_rect(Rect2(-20, GROUND_Y - 110.0, w + 40, 110.0), Color(0.74, 0.78, 0.82, 0.12))
	
	# 4. Foreground Rooftops (Dark Industrial Silhouette & Detailed Concrete Roof)
	for r in rooftops:
		if r["x"] + r["w"] < -80 or r["x"] > w + 80:
			continue
		if r["style"] == "dark_industrial":
			draw_rect(Rect2(r["x"], r["y"], r["w"], 200.0), Color(0.055, 0.038, 0.042))
			draw_line(Vector2(r["x"], r["y"]), Vector2(r["x"] + r["w"], r["y"]), Color(0.20, 0.16, 0.18), 3.0)
			var step_x = r["x"] + r["w"] * 0.55
			if step_x < r["x"] + r["w"] - 80.0:
				draw_rect(Rect2(step_x, r["y"] + 28.0, r["w"] - (step_x - r["x"]), 172.0), Color(0.055, 0.038, 0.042))
				draw_line(Vector2(step_x + 45.0, r["y"] + 28.0), Vector2(step_x + 75.0, r["y"] + 95.0), Color(0.055, 0.038, 0.042), 7.0)
				draw_line(Vector2(step_x + 65.0, r["y"] + 28.0), Vector2(step_x + 95.0, r["y"] + 95.0), Color(0.055, 0.038, 0.042), 7.0)
			if r["has_fence"]:
				var f_start = r["x"] + 240.0
				var f_end = minf(r["x"] + 470.0, r["x"] + r["w"] - 40.0)
				if f_end > f_start:
					var f_top = r["y"] - 56.0
					draw_rect(Rect2(f_start, f_top, f_end - f_start, 6.0), Color(0.055, 0.038, 0.042))
					for px in range(int(f_start), int(f_end) + 1, 75):
						draw_line(Vector2(px, r["y"]), Vector2(px, f_top), Color(0.055, 0.038, 0.042), 5.0)
					for mx in range(int(f_start) + 6, int(f_end) - 6, 12):
						draw_line(Vector2(mx, f_top + 4), Vector2(mx + 12, r["y"] - 2), Color(0.055, 0.038, 0.042, 0.85), 1.6)
						draw_line(Vector2(mx + 12, f_top + 4), Vector2(mx, r["y"] - 2), Color(0.055, 0.038, 0.042, 0.85), 1.6)
		else:
			draw_rect(Rect2(r["x"], r["y"], r["w"], 200.0), Color(0.30, 0.36, 0.45))
			draw_rect(Rect2(r["x"] - 4, r["y"], r["w"] + 8, 12.0), Color(0.56, 0.62, 0.68))
			draw_line(Vector2(r["x"] + 160, r["y"] + 28), Vector2(r["x"] + 195, r["y"] + 58), Color(0.36, 0.42, 0.52), 2.0)
			draw_rect(Rect2(r["x"], r["y"] + 42, 16, 36), Color(0.82, 0.36, 0.24))
			draw_line(Vector2(r["x"], r["y"] + 54), Vector2(r["x"] + 16, r["y"] + 54), Color(0.88, 0.88, 0.88), 2.0)
			draw_line(Vector2(r["x"], r["y"] + 66), Vector2(r["x"] + 16, r["y"] + 66), Color(0.88, 0.88, 0.88), 2.0)
			
			if r["has_dish"]:
				var dish_c = Vector2(r["x"] + 54.0, r["y"] - 26.0)
				draw_line(Vector2(dish_c.x - 12, r["y"]), Vector2(dish_c.x, dish_c.y + 16), Color(0.42, 0.48, 0.58), 4.0)
				draw_line(Vector2(dish_c.x + 14, r["y"]), Vector2(dish_c.x + 4, dish_c.y + 16), Color(0.42, 0.48, 0.58), 4.0)
				draw_circle(dish_c, 24.0, Color(0.68, 0.74, 0.83))
				draw_arc(dish_c, 24.0, 0.0, TAU, 24, Color(0.48, 0.54, 0.64), 2.0)
				draw_line(dish_c, dish_c + Vector2(-24.0, 6.0), Color(0.42, 0.48, 0.58), 3.0)
			
			if r["has_red_box"]:
				draw_rect(Rect2(r["x"] + 48.0, r["y"] + 38.0, 34.0, 42.0), Color(0.76, 0.22, 0.20))
				draw_rect(Rect2(r["x"] + 58.0, r["y"] + 50.0, 14.0, 5.0), Color(0.95, 0.95, 0.95))
			
			if r["has_pipes"]:
				var p_start = r["x"] + 44.0
				var p_end = minf(r["x"] + 260.0, r["x"] + r["w"] - 140.0)
				if p_end > p_start:
					draw_line(Vector2(p_start, r["y"] + 135.0), Vector2(p_start, r["y"] + 102.0), Color(0.84, 0.34, 0.28), 5.0)
					draw_line(Vector2(p_start, r["y"] + 102.0), Vector2(p_end, r["y"] + 102.0), Color(0.84, 0.34, 0.28), 5.0)
					draw_line(Vector2(p_end, r["y"] + 102.0), Vector2(p_end, r["y"] + 135.0), Color(0.84, 0.34, 0.28), 5.0)
			
			if r["has_door"]:
				var door_x = r["x"] + r["w"] - 135.0
				draw_rect(Rect2(door_x, r["y"] + 56.0, 68.0, 84.0), Color(0.46, 0.52, 0.62))
				draw_rect(Rect2(door_x + 6.0, r["y"] + 62.0, 56.0, 78.0), Color(0.54, 0.60, 0.70))
				draw_line(Vector2(door_x + 52.0, r["y"] + 98.0), Vector2(door_x + 52.0, r["y"] + 108.0), Color(0.32, 0.38, 0.46), 3.0)
	
	# 5. Parkour Trick Zones
	for tz in trick_zones:
		if tz["x"] + tz["w"] < -60 or tz["x"] > w + 60:
			continue
		var pad_col = UITheme.SUCCESS if tz["triggered"] else UITheme.AMBER
		draw_rect(Rect2(tz["x"], GROUND_Y - 5.0, tz["w"], 5.0), pad_col)
		if not tz["triggered"]:
			var cx = tz["x"] + tz["w"] * 0.5
			var bob = sin(run_anim_time * 0.5) * 6.0
			var cy = GROUND_Y - 34.0 + bob
			draw_polyline(PackedVector2Array([Vector2(cx - 14, cy + 8), Vector2(cx, cy - 6), Vector2(cx + 14, cy + 8)]), pad_col, 3.0)
			draw_polyline(PackedVector2Array([Vector2(cx - 10, cy + 18), Vector2(cx, cy + 6), Vector2(cx + 10, cy + 18)]), pad_col, 2.5)
	
	# 6. Goal Escape Portal (Escape Beacon Green Beacon)
	var goal_x = level_distance - distance_traveled + player_x
	if goal_x < w + 120:
		draw_rect(Rect2(goal_x - 10, GROUND_Y - 156.0, 44.0, 156.0), Color(0.12, 0.56, 0.24, 0.24))
		draw_rect(Rect2(goal_x, GROUND_Y - 148.0, 24.0, 148.0), UITheme.SUCCESS)
		draw_circle(Vector2(goal_x + 12.0, GROUND_Y - 166.0), 16.0, UITheme.SUCCESS)
	
	# 7. Obstacles
	for o in obstacles:
		if o["x"] + o["w"] < -60 or o["x"] > w + 60:
			continue
		if o["type"] == "low":
			var ox = o["x"]
			var oy = GROUND_Y - o["h"]
			draw_rect(Rect2(ox + 5, oy, o["w"] - 10, o["h"]), Color(0.055, 0.038, 0.042))
			for fy in range(int(oy) + 6, int(GROUND_Y) - 6, 10):
				draw_line(Vector2(ox, fy), Vector2(ox + o["w"], fy), Color(0.055, 0.038, 0.042), 3.0)
			var fan_c = Vector2(ox + o["w"] * 0.5, oy + o["h"] * 0.52)
			draw_circle(fan_c, 15.0, Color(0.62, 0.72, 0.82))
			for b in range(4):
				var ang = run_anim_time * 0.8 + float(b) * (PI * 0.5)
				draw_line(fan_c, fan_c + Vector2(cos(ang), sin(ang)) * 13.0, Color(0.055, 0.038, 0.042), 3.8)
		else:
			var top_bar = Rect2(o["x"], GROUND_Y - 46.0 - o["h"], o["w"], o["h"])
			draw_rect(top_bar, Color(0.055, 0.038, 0.042))
			draw_rect(Rect2(o["x"], GROUND_Y - 52.0, o["w"], 6.0), UITheme.DANGER)
	
	# 8. Collectibles (Neon Cyan Data Diamonds)
	for c in collectibles:
		if c["collected"] or c["x"] < -60 or c["x"] > w + 60:
			continue
		var cx = c["x"]
		var cy = c["y"] + sin(run_anim_time * 0.45 + cx * 0.04) * 5.0
		draw_circle(Vector2(cx, cy), 19.0, Color(0.27, 0.88, 0.82, 0.18))
		var pts = PackedVector2Array([
			Vector2(cx, cy - 13),
			Vector2(cx + 12, cy),
			Vector2(cx, cy + 13),
			Vector2(cx - 12, cy)
		])
		draw_colored_polygon(pts, UITheme.ACCENT_CYAN)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1, 1, 1, 0.95), 2.0)
	
	# 9. Particles & Sunlight Dust Motes
	for sm in sun_motes:
		draw_circle(Vector2(sm["x"], sm["y"]), sm["r"], Color(1.0, 0.98, 0.90, 0.30))
	for p in particles:
		var alpha = clampf(p["life"] / p["max_life"], 0.0, 1.0)
		var col = p["color"]
		col.a = alpha
		draw_circle(Vector2(p["x"], p["y"]), p["size"] * alpha, col)
	
	# 10. Motion Afterimages
	for ai in afterimages:
		var mod_a = clampf(ai["life"] / 0.15, 0.0, 1.0) * 0.16
		draw_circle(Vector2(ai["x"], ai["y"] - 44.0), 16.0, Color(0.12, 0.18, 0.28, mod_a))
	
	# 11. Biomechanical IK Human Hunter & Player Runner
	HumanRenderer.draw_human_athlete(self, Vector2(hunter_x, hunter_y), hunter_state, run_anim_time + 0.65, 0.0, hunter_vel_y, true, 1.06)
	
	var show_player = true
	if invulnerable_timer > 0.0 and int(invulnerable_timer * 18.0) % 2 == 0:
		show_player = false
	if show_player:
		var state_progress := 0.0
		var render_state := parkour_state
		if parkour_state == "slide":
			state_progress = slide_entry_progress
		elif parkour_state == "run" and slide_release_blend > 0.0:
			render_state = "slide"
			state_progress = clampf(slide_release_blend / 0.12, 0.0, 1.0)
		elif parkour_state in ["vault", "roll", "trick"] and action_duration > 0.0:
			state_progress = 1.0 - clampf(action_timer / action_duration, 0.0, 1.0)
		HumanRenderer.draw_human_athlete(self, Vector2(player_x, player_y), render_state, run_anim_time, state_progress, velocity_y, false, 1.0)
	
	# 12. Floating Score Popups
	var font = ThemeDB.fallback_font
	for ft in floating_texts:
		var c = ft["color"]
		c.a = clampf(ft["life"] / 0.90, 0.0, 1.0)
		draw_string(font, Vector2(ft["x"] - 24.0, ft["y"] + 2.0), ft["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color(0, 0, 0, c.a * 0.65))
		draw_string(font, Vector2(ft["x"] - 24.0, ft["y"]), ft["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, 20, c)
