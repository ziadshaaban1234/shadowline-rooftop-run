extends Node

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _bgm_player: AudioStreamPlayer

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(10):
		var p = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	
	_streams["hover"] = _make_tone(620.0, 720.0, 0.035, 0.10)
	_streams["click"] = _make_tone(480.0, 840.0, 0.075, 0.22)
	_streams["step"] = _make_footstep(0.055, 0.16)
	_streams["jump"] = _make_tone(200.0, 540.0, 0.18, 0.25)
	_streams["vault"] = _make_tone(310.0, 690.0, 0.16, 0.24)
	_streams["trick"] = _make_chord([587.33, 880.0, 1174.66], 0.24, 0.25)
	_streams["slide"] = _make_noise_sweep(0.28, 0.22)
	_streams["land"] = _make_footstep(0.095, 0.28)
	_streams["collect"] = _make_chord([880.0, 1174.66, 1318.5], 0.18, 0.24)
	_streams["taser"] = _make_electric_hum(0.20, 0.16)
	_streams["hit"] = _make_tone(180.0, 54.0, 0.32, 0.36)
	_streams["win"] = _make_chord([523.25, 659.25, 783.99, 1046.5], 0.48, 0.28)
	_streams["gameover"] = _make_tone(290.0, 78.0, 0.52, 0.30)
	
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.stream = _make_ambient_pulse_loop()
	_bgm_player.volume_db = -15.0
	add_child(_bgm_player)
	if GameState.sound_enabled:
		_bgm_player.play()

func update_music_state():
	if not _bgm_player:
		return
	if GameState.sound_enabled:
		if not _bgm_player.playing:
			_bgm_player.play()
	else:
		_bgm_player.stop()

func play(sound_name: String):
	if not GameState.sound_enabled or not _streams.has(sound_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[sound_name]
			p.play()
			return
	_players[0].stream = _streams[sound_name]
	_players[0].play()

func _make_tone(freq_start: float, freq_end: float, duration: float, volume: float) -> AudioStreamWAV:
	var mix_rate := 22050
	var samples := int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var freq := lerpf(freq_start, freq_end, t)
		var env := (1.0 - t) * minf(t * 28.0, 1.0)
		phase += TAU * freq / float(mix_rate)
		var val := int(clampf(sin(phase) * env * volume, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.data = data
	return wav

func _make_chord(freqs: Array, duration: float, volume: float) -> AudioStreamWAV:
	var mix_rate := 22050
	var samples := int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / float(samples)
		var env := (1.0 - t) * minf(t * 30.0, 1.0)
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * float(i) / float(mix_rate))
		s /= float(freqs.size())
		var val := int(clampf(s * env * volume, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.data = data
	return wav

func _make_footstep(duration: float, volume: float) -> AudioStreamWAV:
	var mix_rate := 22050
	var samples := int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var prev := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var env := pow(1.0 - t, 2.4)
		var thud := sin(TAU * lerpf(130.0, 46.0, t) * t) * 0.72
		prev = lerpf(prev, randf_range(-1.0, 1.0), 0.35)
		var val := int(clampf((thud + prev * 0.45) * env * volume, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.data = data
	return wav

func _make_noise_sweep(duration: float, volume: float) -> AudioStreamWAV:
	var mix_rate := 22050
	var samples := int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var prev := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var env := sin(t * PI)
		prev = lerpf(prev, randf_range(-1.0, 1.0), 0.22)
		var val := int(clampf(prev * env * volume, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.data = data
	return wav

func _make_electric_hum(duration: float, volume: float) -> AudioStreamWAV:
	var mix_rate := 22050
	var samples := int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / float(samples)
		var env := sin(t * PI)
		var buzz := sin(TAU * 120.0 * t) * 0.5 + randf_range(-0.5, 0.5)
		var val := int(clampf(buzz * env * volume, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.data = data
	return wav

func _make_ambient_pulse_loop() -> AudioStreamWAV:
	var mix_rate := 22050
	var duration := 4.0
	var samples := int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var notes := [110.0, 110.0, 130.81, 146.83, 110.0, 110.0, 164.81, 146.83]
	for i in range(samples):
		var t := float(i) / float(mix_rate)
		var step_idx := int(floor(t * 2.0)) % notes.size()
		var local_t := fmod(t * 2.0, 1.0)
		var freq: float = notes[step_idx]
		var env := exp(-local_t * 3.8)
		var bass := sin(TAU * freq * t) * 0.55 + sin(TAU * freq * 2.0 * t) * 0.22
		var val := int(clampf(bass * env * 0.24, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = samples
	wav.data = data
	return wav
