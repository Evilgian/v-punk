extends Node

var shoot_sound: AudioStreamWAV
var weapon_sounds: Dictionary = {}
var hit_sound: AudioStreamWAV
var pickup_sound: AudioStreamWAV
var click_sound: AudioStreamWAV
var explosion_sound: AudioStreamWAV
var levelup_sound: AudioStreamWAV
var bgm_player: AudioStreamPlayer = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_generate_sounds()
	_setup_cyber_bgm()

func _setup_cyber_bgm() -> void:
	var sample_rate := 22050
	var duration := 3.2
	var total_samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(total_samples)
	var notes := [110.0, 110.0, 130.81, 146.83, 110.0, 164.81, 146.83, 130.81]
	var step_samples := int(total_samples / notes.size())

	for i in range(total_samples):
		var t := float(i) / float(sample_rate)
		var note_idx: int = mini(int(i / step_samples), notes.size() - 1)
		var freq: float = notes[note_idx]
		var local_env := 1.0 - (float(i % step_samples) / float(step_samples)) * 0.65
		var wave := (sin(TAU * freq * t) * 0.6 + sin(TAU * freq * 0.5 * t) * 0.4) * local_env * 0.16
		data[i] = int(clamp((wave + 1.0) * 0.5 * 255.0, 0.0, 255.0))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = sample_rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	wav.data = data

	bgm_player = AudioStreamPlayer.new()
	bgm_player.stream = wav
	bgm_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(bgm_player)
	apply_volume_settings()
	bgm_player.play()

func apply_volume_settings() -> void:
	if bgm_player:
		if Global.music_volume <= 0.01:
			bgm_player.volume_db = -80.0
		else:
			bgm_player.volume_db = linear_to_db(Global.music_volume * 0.45)

func _create_synth_sample(freq: float, duration: float, type: String = "sine") -> AudioStreamWAV:
	var sample_rate := 44100
	var total_samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(total_samples)

	for i in range(total_samples):
		var t := float(i) / sample_rate
		var progress := float(i) / float(maxi(1, total_samples))
		var val := 0.0
		var envelope := 1.0 - progress

		match type:
			"sine":
				val = sin(TAU * freq * t) * envelope
			"square":
				val = (1.0 if sin(TAU * freq * t) > 0.0 else -1.0) * envelope
			"noise":
				val = (randf() * 2.0 - 1.0) * envelope
			"sweep":
				var f := freq * (1.0 - progress * 0.78)
				val = sin(TAU * f * t) * envelope
			"laser":
				var f := freq * (1.0 - progress * 0.65)
				val = (sin(TAU * f * t) * 0.65 + (1.0 if sin(TAU * f * 2.0 * t) > 0.0 else -1.0) * 0.35) * envelope
			"punch":
				var f := freq * (1.0 - progress * 0.85)
				val = (sin(TAU * f * t) * 0.55 + (randf() * 2.0 - 1.0) * 0.45) * pow(envelope, 1.4)
			"slash":
				var f := freq * (0.6 + progress * 1.1)
				val = ((randf() * 2.0 - 1.0) * 0.55 + sin(TAU * f * t) * 0.45) * sin(progress * PI)
			"chime":
				var f := freq * (1.0 + progress * 0.5)
				val = (sin(TAU * f * t) * 0.7 + sin(TAU * f * 1.5 * t) * 0.3) * envelope

		var byte_val := int(clamp((val + 1.0) * 0.5 * 255.0, 0.0, 255.0))
		data[i] = byte_val

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = sample_rate
	wav.data = data
	return wav

func _generate_sounds() -> void:
	shoot_sound = _create_synth_sample(460.0, 0.08, "sweep")
	weapon_sounds["pistol_base"] = shoot_sound
	weapon_sounds["smg"] = _create_synth_sample(620.0, 0.048, "laser")
	weapon_sounds["shotgun"] = _create_synth_sample(165.0, 0.14, "punch")
	weapon_sounds["laser_rifle"] = _create_synth_sample(980.0, 0.09, "laser")
	weapon_sounds["plasma_cannon"] = _create_synth_sample(220.0, 0.18, "punch")
	weapon_sounds["katana"] = _create_synth_sample(740.0, 0.11, "slash")
	weapon_sounds["scythe"] = _create_synth_sample(520.0, 0.13, "slash")
	weapon_sounds["homing_wand"] = _create_synth_sample(780.0, 0.10, "chime")

	hit_sound = _create_synth_sample(165.0, 0.055, "punch")
	pickup_sound = _create_synth_sample(860.0, 0.12, "chime")
	levelup_sound = _create_synth_sample(660.0, 0.24, "chime")
	click_sound = _create_synth_sample(640.0, 0.03, "sine")
	explosion_sound = _create_synth_sample(85.0, 0.26, "punch")

func _play(stream: AudioStream, pitch_jitter: float = 0.0) -> void:
	if not stream or Global.sfx_volume <= 0.01:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = linear_to_db(Global.sfx_volume)
	if pitch_jitter > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)

func play_shoot() -> void:
	_play(shoot_sound, 0.07)

func play_weapon_shoot(weapon_id: String) -> void:
	var s: AudioStream = weapon_sounds.get(weapon_id, shoot_sound) as AudioStream
	_play(s, 0.08)

func play_hit() -> void:
	_play(hit_sound, 0.10)

func play_pickup() -> void:
	_play(pickup_sound, 0.06)

func play_click() -> void:
	_play(click_sound, 0.03)

func play_explosion() -> void:
	_play(explosion_sound, 0.09)

func play_levelup() -> void:
	_play(levelup_sound, 0.0)

func play_win() -> void:
	_play(levelup_sound, 0.0)

func play_gameover() -> void:
	_play(explosion_sound, 0.0)
