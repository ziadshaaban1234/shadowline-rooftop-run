extends Node

# Solves 2-bone Inverse Kinematics (Hip -> Knee -> Ankle) so human feet plant naturally on surfaces!
func _solve_leg_ik(hip: Vector2, ankle_target: Vector2, thigh_l: float, shin_l: float, bend_dir: float = -1.0) -> Vector2:
	var to_target := ankle_target - hip
	var max_reach := (thigh_l + shin_l) * 0.985
	var min_reach := absf(thigh_l - shin_l) + 2.0
	var dist := clampf(to_target.length(), min_reach, max_reach)
	var dir := to_target.normalized() if to_target.length() > 0.001 else Vector2.DOWN
	
	# Law of cosines for knee bend angle
	var cos_a := clampf((thigh_l * thigh_l + dist * dist - shin_l * shin_l) / (2.0 * thigh_l * dist), -1.0, 1.0)
	var angle_a := acos(cos_a)
	var normal := Vector2(-dir.y, dir.x) * bend_dir # -1 bends the knee toward the runner's forward (+X) direction
	var knee_dir := dir * cos(angle_a) + normal * sin(angle_a)
	return hip + knee_dir * thigh_l

# Solves 2-bone Inverse Kinematics for Arms (Shoulder -> Elbow -> Wrist)
func _solve_arm_ik(shoulder: Vector2, wrist_target: Vector2, upper_l: float, fore_l: float, bend_dir: float = -1.0) -> Vector2:
	var to_target := wrist_target - shoulder
	var max_reach := (upper_l + fore_l) * 0.98
	var min_reach := absf(upper_l - fore_l) + 2.0
	var dist := clampf(to_target.length(), min_reach, max_reach)
	var dir := to_target.normalized() if to_target.length() > 0.001 else Vector2.DOWN
	
	var cos_a := clampf((upper_l * upper_l + dist * dist - fore_l * fore_l) / (2.0 * upper_l * dist), -1.0, 1.0)
	var angle_a := acos(cos_a)
	var normal := Vector2(-dir.y, dir.x) * bend_dir # Selects which side of the shoulder-to-wrist line the elbow bends toward.
	var elbow_dir := dir * cos(angle_a) + normal * sin(angle_a)
	return shoulder + elbow_dir * upper_l

func draw_human_athlete(
	canvas: CanvasItem,
	foot_pos: Vector2,
	state: String,        # "run", "jump", "fall", "slide", "vault", "roll", "trick"
	phase: float,         # continuous animation phase
	state_t: float,       # 0.0..1.0 normalized progress
	vel_y: float,
	is_hunter: bool,
	scale_factor: float = 1.0
):
	var s := scale_factor
	var body_col := Color(0.035, 0.055, 0.095, 1.0) if is_hunter else Color(0.07, 0.055, 0.065, 1.0)
	var far_limb_col := Color(0.09, 0.14, 0.21, 1.0) if is_hunter else Color(0.18, 0.16, 0.18, 1.0)
	var rim_col := Color(0.45, 0.82, 1.0, 0.72) if is_hunter else Color(0.92, 0.96, 1.0, 0.78)
	
	# Realistic human anatomical proportions (8.0 heads tall, ~90px standing)
	var thigh_len := 24.5 * s
	var shin_len := 24.0 * s
	var foot_len := 10.5 * s
	var torso_len := 29.0 * s
	var upper_arm_len := 16.0 * s
	var forearm_len := 15.0 * s
	var head_radius := 7.6 * s
	
	# Subtle ground contact shadow when near rooftop surface
	if state in ["run", "slide", "roll"]:
		_draw_ground_shadow(canvas, foot_pos + Vector2(0, 1.0), 22.0 * s, 4.0 * s, Color(0, 0, 0, 0.22))
	
	if state == "trick":
		var rot := state_t * TAU
		var center := foot_pos + Vector2(0, -38.0 * s)
		_draw_human_flip(canvas, center, rot, s, body_col, far_limb_col, rim_col)
		return
	elif state == "roll":
		var rot := state_t * TAU
		var center := foot_pos + Vector2(0, -24.0 * s)
		_draw_human_roll(canvas, center, rot, s, body_col, rim_col)
		return
	
	var hip := foot_pos + Vector2(0, -47.0 * s)
	var spine_lean := 0.24
	var head_pitch := -0.12
	
	var f_ankle := foot_pos
	var b_ankle := foot_pos
	var f_foot_ang := 0.0
	var b_foot_ang := 0.0
	
	var f_wrist := hip
	var b_wrist := hip
	
	if state == "run":
		# Authentic Human Sprint Gait Cycle using Foot Trajectory + 2-Bone IK!
		# Stance phase (0..PI): foot stays planted on ground moving backward relative to hip!
		# Swing phase (PI..TAU): knee drives up, heel folds under glutes, then extends forward for heel-strike!
		var p_f := fmod(phase, TAU)
		var p_b := fmod(phase + PI, TAU)
		
		# Natural vertical Center-of-Mass oscillation (lowest at mid-stance, highest during flight phase)
		var com_drop := sin(p_f) if p_f < PI else sin(p_b)
		hip = foot_pos + Vector2(0, (-45.5 + com_drop * 4.2) * s)
		spine_lean = 0.34 + cos(phase * 2.0) * 0.035
		head_pitch = -0.08
		
		var f_res := _compute_sprint_foot(foot_pos, p_f, s)
		f_ankle = f_res[0]
		f_foot_ang = f_res[1]
		
		var b_res := _compute_sprint_foot(foot_pos, p_b, s)
		b_ankle = b_res[0]
		b_foot_ang = b_res[1]
		
		# Natural human arm swing (opposite to legs, hands swing from hip to chin height)
		var shoulder_est := hip + Vector2(sin(spine_lean), -cos(spine_lean)) * torso_len
		var swing_f := -cos(p_f) # Opposite to front leg
		var swing_b := -cos(p_b)
		
		f_wrist = shoulder_est + Vector2(swing_f * 22.0 * s + 5.0 * s, (15.0 - absf(swing_f) * 7.0 - maxf(0.0, swing_f) * 8.0) * s)
		b_wrist = shoulder_est + Vector2(swing_b * 22.0 * s + 5.0 * s, (15.0 - absf(swing_b) * 7.0 - maxf(0.0, swing_b) * 8.0) * s)
		
	elif state == "jump":
		var rise := clampf(-vel_y / 800.0, 0.0, 1.0)
		hip = foot_pos + Vector2(0, -45.0 * s)
		if is_hunter:
			# Hunter aggressive mid-air lunge with taser arm cocked back
			spine_lean = 0.44
			head_pitch = -0.22
			f_ankle = hip + Vector2(24.0 * s, 14.0 * s)
			f_foot_ang = 0.35
			b_ankle = hip + Vector2(-28.0 * s, 26.0 * s)
			b_foot_ang = 0.65
			var sh := hip + Vector2(sin(spine_lean), -cos(spine_lean)) * torso_len
			f_wrist = sh + Vector2(26.0 * s, -4.0 * s)
			b_wrist = sh + Vector2(-22.0 * s, -14.0 * s)
		else:
			# Natural Parkour Jump: lead knee drives up, trailing leg trails gracefully
			spine_lean = lerpf(0.18, 0.36, rise)
			head_pitch = -0.20
			f_ankle = hip + Vector2(lerpf(12.0, 22.0, rise) * s, lerpf(24.0, 10.0, rise) * s)
			f_foot_ang = 0.38
			b_ankle = hip + Vector2(lerpf(-10.0, -20.0, rise) * s, lerpf(32.0, 22.0, rise) * s)
			b_foot_ang = 0.55
			var sh := hip + Vector2(sin(spine_lean), -cos(spine_lean)) * torso_len
			f_wrist = sh + Vector2(16.0 * s, lerpf(12.0, -8.0, rise) * s)
			b_wrist = sh + Vector2(-18.0 * s, lerpf(14.0, 4.0, rise) * s)
			
	elif state == "fall":
		# Natural landing preparation: legs reach down toward rooftop, arms balance forward
		hip = foot_pos + Vector2(0, -46.0 * s)
		spine_lean = 0.16
		head_pitch = 0.14
		f_ankle = hip + Vector2(14.0 * s, 38.0 * s)
		f_foot_ang = 0.22
		b_ankle = hip + Vector2(-12.0 * s, 34.0 * s)
		b_foot_ang = 0.32
		var sh := hip + Vector2(sin(spine_lean), -cos(spine_lean)) * torso_len
		f_wrist = sh + Vector2(20.0 * s, 8.0 * s)
		b_wrist = sh + Vector2(-14.0 * s, 10.0 * s)
		
	elif state == "vault":
		# Authentic Parkour Speed Vault: one hand plants firmly on the obstacle top while legs sweep over!
		var arc := sin(state_t * PI)
		hip = foot_pos + Vector2(4.0 * s, (-46.0 - arc * 16.0) * s)
		spine_lean = lerpf(0.32, 1.12, arc)
		head_pitch = -0.45 * arc
		
		f_ankle = hip + Vector2(lerpf(14.0, 26.0, arc) * s, lerpf(22.0, -4.0, arc) * s)
		f_foot_ang = 0.3
		b_ankle = hip + Vector2(lerpf(-12.0, 14.0, arc) * s, lerpf(28.0, 2.0, arc) * s)
		b_foot_ang = 0.4
		
		var sh := hip + Vector2(sin(spine_lean), -cos(spine_lean)) * torso_len
		# Vaulting hand plants down onto the obstacle surface
		b_wrist = foot_pos + Vector2(2.0 * s, -42.0 * s)
		f_wrist = sh + Vector2(18.0 * s, -12.0 * s)
		
	elif state == "slide":
		# Blend into and out of the slide instead of snapping between two unrelated poses.
		var blend := clampf(state_t, 0.0, 1.0)
		var target_hip := foot_pos + Vector2(-8.0 * s, -12.0 * s)
		var target_spine := -0.82
		var target_head := 0.65
		var target_f_ankle := foot_pos + Vector2(36.0 * s, -5.0 * s)
		var target_b_ankle := foot_pos + Vector2(-16.0 * s, -6.0 * s)
		hip = (foot_pos + Vector2(0.0, -45.5 * s)).lerp(target_hip, blend)
		spine_lean = lerpf(0.26, target_spine, blend)
		head_pitch = lerpf(-0.18, target_head, blend)
		f_ankle = (foot_pos + Vector2(18.0 * s, -11.0 * s)).lerp(target_f_ankle, blend)
		f_foot_ang = lerpf(0.12, -0.15, blend)
		b_ankle = (foot_pos + Vector2(-18.0 * s, -9.0 * s)).lerp(target_b_ankle, blend)
		b_foot_ang = lerpf(0.18, 0.45, blend)
		var sh := hip + Vector2(sin(spine_lean), -cos(spine_lean)) * torso_len
		b_wrist = (sh + Vector2(-12.0 * s, 13.0 * s)).lerp(foot_pos + Vector2(-28.0 * s, -4.0 * s), blend)
		f_wrist = (sh + Vector2(12.0 * s, 15.0 * s)).lerp(sh + Vector2(18.0 * s, 10.0 * s), blend)
	
	# Compute Upper Body Skeleton
	var spine_dir := Vector2(sin(spine_lean), -cos(spine_lean))
	var shoulder := hip + spine_dir * torso_len
	var neck := shoulder + spine_dir * (4.6 * s)
	var head_dir := Vector2(sin(spine_lean + head_pitch), -cos(spine_lean + head_pitch))
	var head_center := neck + head_dir * (head_radius * 1.15)
	
	# Solve 2-Bone IK for Knees & Elbows
	var f_knee := _solve_leg_ik(hip, f_ankle, thigh_len, shin_len, -1.0)
	var b_knee := _solve_leg_ik(hip, b_ankle, thigh_len, shin_len, -1.0)
	# The elbow bends behind a forward-reaching hand and forward when the hand swings back.
	# Deriving the bend side from each wrist keeps the arms from looking mirrored or reversed.
	var f_bend := 1.0 if f_wrist.x >= shoulder.x else -1.0
	var b_bend := 1.0 if b_wrist.x >= shoulder.x else -1.0
	var f_elbow := _solve_arm_ik(shoulder, f_wrist, upper_arm_len, forearm_len, f_bend)
	var b_elbow := _solve_arm_ik(shoulder, b_wrist, upper_arm_len, forearm_len, b_bend)
	
	# 1. Far Arm & Far Leg (depth-shaded)
	_draw_ik_arm(canvas, shoulder, b_elbow, b_wrist, s, far_limb_col, Color.TRANSPARENT, is_hunter)
	_draw_ik_leg(canvas, hip, b_knee, b_ankle, b_foot_ang, foot_len, s, far_limb_col, Color.TRANSPARENT, is_hunter)
	
	# 2. Anatomically Tapered Human Torso (ribcage + waist + pelvis)
	_draw_anatomical_torso(canvas, hip, shoulder, spine_dir, s, body_col, rim_col, is_hunter)
	
	# 3. Head, Jawline & Hair/Visor
	_draw_human_head(canvas, neck, head_center, head_radius, spine_lean + head_pitch, s, body_col, rim_col, is_hunter)
	
	# 4. Near Leg & Near Arm (crisp foreground silhouette + subtle sky rim light)
	_draw_ik_leg(canvas, hip, f_knee, f_ankle, f_foot_ang, foot_len, s, body_col, rim_col, is_hunter)
	_draw_ik_arm(canvas, shoulder, f_elbow, f_wrist, s, body_col, rim_col, is_hunter)
	
	# 5. Hunter's Electric Taser Gauntlet
	if is_hunter:
		var taser_hand := b_wrist if state == "jump" else f_wrist
		_draw_taser_electricity(canvas, taser_hand, phase, s)

func _compute_sprint_foot(foot_pos: Vector2, p: float, s: float) -> Array:
	# p in [0, PI]: Stance phase (foot planted at ground_y, moving from +24px to -24px)
	# p in [PI, TAU]: Swing phase (foot lifts in an arc back to +24px)
	var stride_half := 29.0 * s
	if p < PI:
		var t := p / PI # 0 = heel strike (+X), 1 = toe push-off (-X)
		var fx := lerpf(stride_half, -stride_half, t)
		# Natural heel-to-toe roll: heel hits first (-0.28 rad), flat at mid-stance, heel lifts at push-off (+0.55 rad)
		var foot_ang := lerpf(-0.28, 0.55, pow(t, 1.6))
		var heel_lift := maxf(0.0, (t - 0.65) / 0.35) * 6.0 * s
		return [foot_pos + Vector2(fx, -3.5 * s - heel_lift), foot_ang]
	else:
		var t := (p - PI) / PI # 0 = toe-off (-X), 1 = heel strike (+X)
		var fx := lerpf(-stride_half, stride_half, 0.5 - 0.5 * cos(t * PI))
		# Smooth parabolic swing lift (highest at mid-swing when knee drives forward)
		var lift := sin(t * PI) * 25.0 * s
		var foot_ang := lerpf(0.55, -0.28, t)
		return [foot_pos + Vector2(fx, -3.5 * s - lift), foot_ang]

func _draw_anatomical_torso(canvas: CanvasItem, hip: Vector2, shoulder: Vector2, spine_dir: Vector2, s: float, col: Color, rim: Color, is_hunter: bool):
	var perp := Vector2(-spine_dir.y, spine_dir.x)
	var mid_waist := hip.lerp(shoulder, 0.42)
	var chest := hip.lerp(shoulder, 0.82)
	
	var hip_w := (6.4 if is_hunter else 5.5) * s
	var waist_w := (5.6 if is_hunter else 4.6) * s
	var chest_w := (9.4 if is_hunter else 8.0) * s
	var sh_w := (7.8 if is_hunter else 6.6) * s
	
	var pts := PackedVector2Array([
		hip - perp * hip_w,
		mid_waist - perp * waist_w,
		chest - perp * (chest_w * 0.85),
		shoulder - perp * sh_w,
		shoulder + perp * sh_w,
		chest + perp * chest_w,
		mid_waist + perp * waist_w,
		hip + perp * hip_w
	])
	canvas.draw_colored_polygon(pts, col)
	canvas.draw_circle(hip, hip_w, col)
	canvas.draw_circle(shoulder, sh_w, col)
	if is_hunter:
		canvas.draw_circle(shoulder - perp * (2.5 * s), 8.2 * s, col)
		canvas.draw_arc(shoulder - perp * (2.5 * s), 8.2 * s, PI * 0.8, PI * 1.65, 10, rim, 1.6 * s)
	canvas.draw_line(mid_waist + perp * waist_w, chest + perp * chest_w, rim, 1.4 * s)

func _draw_human_head(canvas: CanvasItem, neck: Vector2, head_center: Vector2, r: float, ang: float, s: float, col: Color, rim: Color, is_hunter: bool):
	# Side-profile head deliberately faces the direction of travel (+X).
	canvas.draw_line(neck, head_center, col, 6.2 * s)
	canvas.draw_circle(head_center, r, col)
	var fwd := Vector2(cos(ang), sin(ang))
	var down := Vector2(-fwd.y, fwd.x)
	var up := -down
	var chin := head_center + fwd * (r * 0.72) + down * (r * 0.58)
	canvas.draw_circle(chin, r * 0.48, col)
	# A small forward nose bridge and eye make the facing direction readable at game scale.
	var nose_base := head_center + fwd * (r * 0.78) + down * (r * 0.02)
	canvas.draw_line(nose_base, nose_base + fwd * (r * 0.34) + down * (r * 0.12), col, 2.2 * s)
	var eye := head_center + fwd * (r * 0.52) - up * (r * 0.12)
	canvas.draw_circle(eye, 1.35 * s, Color(0.98, 1.0, 1.0, 1.0))
	# Forward-facing brow/visor accent makes the side profile unmistakable at gameplay scale.
	if not is_hunter:
		var visor_start := eye + up * (1.8 * s) - fwd * (1.6 * s)
		var visor_end := eye + fwd * (r * 0.68) + down * (1.0 * s)
		canvas.draw_line(visor_start, visor_end, Color(0.27, 0.88, 0.82, 0.96), 1.8 * s)	
	canvas.draw_arc(head_center, r, -PI * 0.45, PI * 0.12, 12, rim, 1.5 * s)
	
	if is_hunter:
		var v_p1 := head_center + fwd * (2.5 * s) - down * (1.8 * s)
		var v_p2 := head_center + fwd * (8.0 * s) - down * (0.6 * s)
		canvas.draw_line(v_p1, v_p2, Color(1.0, 0.24, 0.30, 0.98), 3.0 * s)
	else:
		# Hair tail sweeps behind the runner, never over the face.
		var back := -fwd
		var hair_pts := PackedVector2Array([
			head_center + up * (r * 0.72) + back * (r * 0.55),
			head_center + up * (r * 1.15) - fwd * (r * 0.20),
			head_center + up * (r * 0.45) + fwd * (r * 0.82),
			head_center + up * (r * 0.18) + back * (r * 1.02)
		])
		canvas.draw_colored_polygon(hair_pts, col)

func _draw_ik_leg(canvas: CanvasItem, hip: Vector2, knee: Vector2, ankle: Vector2, foot_ang: float, foot_len: float, s: float, col: Color, rim: Color, is_hunter: bool):
	var bulk := 1.16 if is_hunter else 1.0
	# Anatomical thigh (wider at hip, tapered to knee)
	_draw_muscle_segment(canvas, hip, knee, 6.2 * s * bulk, 4.1 * s * bulk, col, rim)
	# Anatomical calf (gastrocnemius muscle bulge below knee, tapered to ankle)
	var calf_mid := knee.lerp(ankle, 0.34)
	_draw_muscle_segment(canvas, knee, calf_mid, 4.0 * s * bulk, 4.5 * s * bulk, col, Color.TRANSPARENT)
	_draw_muscle_segment(canvas, calf_mid, ankle, 4.5 * s * bulk, 2.5 * s * bulk, col, rim)
	
	if is_hunter:
		canvas.draw_circle(knee, 4.6 * s, col)
	
	# Articulated shoe with heel & toe
	var foot_dir := Vector2(cos(foot_ang), sin(foot_ang))
	var heel := ankle - foot_dir * (3.0 * s)
	var toe := ankle + foot_dir * foot_len
	canvas.draw_line(heel, toe, col, 4.4 * s)
	canvas.draw_circle(heel, 2.2 * s, col)
	canvas.draw_circle(toe, 2.2 * s, col)

func _draw_ik_arm(canvas: CanvasItem, shoulder: Vector2, elbow: Vector2, wrist: Vector2, s: float, col: Color, rim: Color, is_hunter: bool):
	var bulk := 1.20 if is_hunter else 1.0
	_draw_muscle_segment(canvas, shoulder, elbow, 4.5 * s * bulk, 3.3 * s * bulk, col, rim)
	_draw_muscle_segment(canvas, elbow, wrist, 3.3 * s * bulk, 2.2 * s * bulk, col, rim)
	var hand_dir := (wrist - elbow).normalized()
	var hand_tip := wrist + hand_dir * (4.4 * s)
	canvas.draw_line(wrist, hand_tip, col, 3.6 * s)
	canvas.draw_circle(hand_tip, 2.0 * s, col)

func _draw_muscle_segment(canvas: CanvasItem, p1: Vector2, p2: Vector2, r1: float, r2: float, col: Color, rim: Color):
	var diff := p2 - p1
	if diff.length() < 0.01:
		return
	var dir := diff.normalized()
	var perp := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([
		p1 - perp * r1,
		p1 + perp * r1,
		p2 + perp * r2,
		p2 - perp * r2
	])
	canvas.draw_colored_polygon(pts, col)
	canvas.draw_circle(p1, r1 * 0.95, col)
	canvas.draw_circle(p2, r2 * 0.95, col)
	if rim.a > 0.01:
		canvas.draw_line(p1 + perp * r1, p2 + perp * r2, rim, 1.3)

func _draw_taser_electricity(canvas: CanvasItem, center: Vector2, phase: float, s: float):
	canvas.draw_circle(center, 22.0 * s, Color(0.75, 0.90, 1.0, 0.16))
	canvas.draw_circle(center, 13.0 * s, Color(0.88, 0.96, 1.0, 0.28))
	canvas.draw_arc(center, 24.0 * s, 0.0, TAU, 24, Color(0.85, 0.95, 1.0, 0.35), 1.4 * s)
	
	var bolts := 5
	for b in range(bolts):
		var base_ang := phase * 2.2 + float(b) * (TAU / float(bolts))
		var p_curr := center
		var pts := PackedVector2Array([p_curr])
		for seg in range(1, 5):
			var r := float(seg) * 6.5 * s
			var jitter := sin(phase * 9.0 + float(b * 3 + seg) * 2.7) * 0.42
			var ang := base_ang + jitter
			p_curr = center + Vector2(cos(ang), sin(ang)) * r
			pts.append(p_curr)
		canvas.draw_polyline(pts, Color(0.85, 0.95, 1.0, 0.92), 1.6 * s)
		canvas.draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.98), 0.9 * s)

func _draw_ground_shadow(canvas: CanvasItem, center: Vector2, rx: float, ry: float, col: Color):
	var pts := PackedVector2Array()
	var steps := 18
	for i in range(steps):
		var a := float(i) * TAU / float(steps)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(pts, col)

func _draw_human_flip(canvas: CanvasItem, center: Vector2, rot: float, s: float, col: Color, far_col: Color, rim: Color):
	var spine_dir := Vector2(sin(rot), -cos(rot))
	var hip := center - spine_dir * (12.0 * s)
	var shoulder := center + spine_dir * (15.0 * s)
	var head := shoulder + spine_dir * (10.0 * s)
	
	_draw_anatomical_torso(canvas, hip, shoulder, spine_dir, s, col, rim, false)
	canvas.draw_circle(head, 7.5 * s, col)
	
	var fwd := Vector2(cos(rot), sin(rot))
	var f_ankle := hip + fwd * (14.0 * s) - spine_dir * (6.0 * s)
	var b_ankle := hip + fwd * (10.0 * s) - spine_dir * (10.0 * s)
	var f_knee := _solve_leg_ik(hip, f_ankle, 24.0 * s, 24.0 * s, -1.0)
	var b_knee := _solve_leg_ik(hip, b_ankle, 24.0 * s, 24.0 * s, -1.0)
	_draw_ik_leg(canvas, hip, b_knee, b_ankle, rot, 10.0 * s, s, far_col, Color.TRANSPARENT, false)
	_draw_ik_leg(canvas, hip, f_knee, f_ankle, rot, 10.0 * s, s, col, rim, false)

func _draw_human_roll(canvas: CanvasItem, center: Vector2, rot: float, s: float, col: Color, rim: Color):
	var r := 18.5 * s
	canvas.draw_circle(center, r * 0.84, col)
	var head_off := Vector2(cos(rot), sin(rot)) * (r * 0.78)
	var knee_off := Vector2(cos(rot + PI * 0.85), sin(rot + PI * 0.85)) * (r * 0.85)
	canvas.draw_circle(center + head_off, 7.2 * s, col)
	canvas.draw_circle(center + knee_off, 6.8 * s, col)
	canvas.draw_arc(center, r * 0.94, rot - 1.2, rot + 1.2, 14, rim, 2.0 * s)
