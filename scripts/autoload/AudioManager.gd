extends Node
## Procedural arcade sound effects and looping chiptune music manager.

const SAMPLE_RATE := 22050

var _sfx_streams: Dictionary = {}
var _bgm_streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
var _current_bgm: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(8):
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer_%d" % i
		add_child(player)
		_sfx_players.append(player)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	add_child(_bgm_player)

	_generate_all_sfx()
	_generate_all_bgm()
	apply_volumes()


func apply_volumes() -> void:
	if _bgm_player:
		_bgm_player.volume_db = linear_to_db(maxf(0.0001, GameManager.bgm_volume * 0.45))
		_bgm_player.stream_paused = GameManager.bgm_volume <= 0.01


func play_sfx(sfx_name: String, pitch_jitter: float = 0.0) -> void:
	if GameManager.sfx_volume <= 0.01:
		return
	if not _sfx_streams.has(sfx_name):
		return
	var player := _get_free_sfx_player()
	player.stream = _sfx_streams[sfx_name]
	player.volume_db = linear_to_db(maxf(0.0001, GameManager.sfx_volume * 0.75))
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()


func play_bgm(track_name: String) -> void:
	if _current_bgm == track_name and _bgm_player.playing:
		return
	if not _bgm_streams.has(track_name):
		return
	_current_bgm = track_name
	_bgm_player.stream = _bgm_streams[track_name]
	apply_volumes()
	_bgm_player.play()


func stop_bgm() -> void:
	_current_bgm = ""
	if _bgm_player:
		_bgm_player.stop()


func _get_free_sfx_player() -> AudioStreamPlayer:
	for p in _sfx_players:
		if not p.playing:
			return p
	return _sfx_players[0]


func _generate_all_sfx() -> void:
	_sfx_streams["click"] = _synth_tone(660.0, 880.0, 0.06, "square", 0.35)
	_sfx_streams["coin"] = _synth_arpeggio([987.77, 1318.51], 0.08, "square", 0.4)
	_sfx_streams["buy"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.07, "square", 0.4)
	_sfx_streams["error"] = _synth_tone(220.0, 130.0, 0.16, "saw", 0.45)
	_sfx_streams["jump"] = _synth_tone(240.0, 580.0, 0.14, "triangle", 0.45)
	_sfx_streams["whoosh"] = _synth_noise_sweep(0.11, 0.30, true)
	_sfx_streams["hit_light"] = _synth_hit(190.0, 75.0, 0.12, 0.6)
	_sfx_streams["hit_heavy"] = _synth_hit(140.0, 42.0, 0.22, 0.85)
	_sfx_streams["special"] = _synth_special()
	_sfx_streams["block"] = _synth_tone(780.0, 460.0, 0.10, "triangle", 0.55)
	_sfx_streams["heal"] = _synth_arpeggio([440.0, 554.37, 659.25, 880.0], 0.08, "triangle", 0.45)
	_sfx_streams["ko"] = _synth_ko()
	_sfx_streams["round_start"] = _synth_arpeggio([392.0, 523.25, 659.25], 0.11, "square", 0.45)
	_sfx_streams["victory"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.51], 0.12, "square", 0.45)
	_sfx_streams["defeat"] = _synth_arpeggio([392.0, 349.23, 311.13, 261.63], 0.16, "saw", 0.4)


func _generate_all_bgm() -> void:
	# 16-beat arcade loops
	var menu_notes := [261.63, 329.63, 392.0, 523.25, 392.0, 329.63, 293.66, 392.0, 261.63, 329.63, 440.0, 523.25, 440.0, 392.0, 329.63, 293.66]
	var menu_bass := [130.81, 130.81, 130.81, 130.81, 146.83, 146.83, 146.83, 146.83, 110.0, 110.0, 110.0, 110.0, 98.0, 98.0, 123.47, 123.47]
	_bgm_streams["menu"] = _synth_bgm_loop(menu_notes, menu_bass, 0.20, 0.25)

	var battle_notes := [329.63, 0.0, 392.0, 440.0, 329.63, 493.88, 440.0, 392.0, 293.66, 0.0, 349.23, 440.0, 392.0, 349.23, 329.63, 293.66]
	var battle_bass := [164.81, 164.81, 164.81, 164.81, 130.81, 130.81, 130.81, 130.81, 146.83, 146.83, 146.83, 146.83, 123.47, 123.47, 146.83, 164.81]
	_bgm_streams["battle"] = _synth_bgm_loop(battle_notes, battle_bass, 0.16, 0.26)

	var boss_notes := [220.0, 261.63, 311.13, 220.0, 329.63, 311.13, 261.63, 246.94, 220.0, 293.66, 349.23, 440.0, 415.30, 349.23, 311.13, 246.94]
	var boss_bass := [110.0, 110.0, 110.0, 110.0, 98.0, 98.0, 98.0, 98.0, 87.31, 87.31, 87.31, 87.31, 82.41, 82.41, 98.0, 103.83]
	_bgm_streams["boss"] = _synth_bgm_loop(boss_notes, boss_bass, 0.14, 0.28)


func _samples_to_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampf(samples[i], -1.0, 1.0)
		var pcm := int(round(v * 32767.0))
		bytes.encode_s16(i * 2, pcm)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream


func _wave_sample(phase: float, wave_type: String) -> float:
	var p: float = phase - floorf(phase)
	match wave_type:
		"square":
			return 1.0 if p < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(p - 0.5) - 1.0
		"saw":
			return 2.0 * p - 1.0
		_:
			return sin(TAU * p)


func _synth_tone(freq_start: float, freq_end: float, duration: float, wave_type: String, amp: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count))
		var freq := lerpf(freq_start, freq_end, t)
		phase += freq / float(SAMPLE_RATE)
		var env := (1.0 - t) * minf(1.0, t * 25.0)
		samples[i] = _wave_sample(phase, wave_type) * env * amp
	return _samples_to_wav(samples)


func _synth_arpeggio(freqs: Array, step_dur: float, wave_type: String, amp: float) -> AudioStreamWAV:
	var step_samples := int(step_dur * SAMPLE_RATE)
	var total := step_samples * freqs.size()
	var samples := PackedFloat32Array()
	samples.resize(total)
	var phase := 0.0
	for idx in range(freqs.size()):
		var freq := float(freqs[idx])
		for j in range(step_samples):
			var t := float(j) / float(maxi(1, step_samples))
			phase += freq / float(SAMPLE_RATE)
			var env := (1.0 - t * 0.65) * minf(1.0, t * 20.0)
			samples[idx * step_samples + j] = _wave_sample(phase, wave_type) * env * amp
	return _samples_to_wav(samples)


func _synth_noise_sweep(duration: float, amp: float, fade_out: bool) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var prev := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count))
		var n := randf_range(-1.0, 1.0)
		prev = lerpf(prev, n, 0.35)
		var env := (1.0 - t) if fade_out else 1.0
		samples[i] = prev * env * amp
	return _samples_to_wav(samples)


func _synth_hit(freq_start: float, freq_end: float, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count))
		var freq := lerpf(freq_start, freq_end, t)
		phase += freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.6)
		var punch := _wave_sample(phase, "square") * 0.6 + randf_range(-1.0, 1.0) * 0.55 * maxf(0.0, 1.0 - t * 2.5)
		samples[i] = punch * env * amp
	return _samples_to_wav(samples)


func _synth_special() -> AudioStreamWAV:
	var duration := 0.32
	var count := int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	var phase2 := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count))
		var freq := lerpf(280.0, 960.0, t * 0.7) + sin(t * 45.0) * 60.0
		phase += freq / float(SAMPLE_RATE)
		phase2 += (freq * 0.5) / float(SAMPLE_RATE)
		var env := (1.0 - t * 0.75) * minf(1.0, t * 20.0)
		samples[i] = (_wave_sample(phase, "saw") * 0.4 + _wave_sample(phase2, "square") * 0.35) * env * 0.65
	return _samples_to_wav(samples)


func _synth_ko() -> AudioStreamWAV:
	var duration := 0.55
	var count := int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count))
		var freq := lerpf(160.0, 32.0, t)
		phase += freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.3)
		var boom := _wave_sample(phase, "saw") * 0.65 + randf_range(-1.0, 1.0) * 0.45 * (1.0 - t)
		samples[i] = boom * env * 0.8
	return _samples_to_wav(samples)


func _synth_bgm_loop(lead_notes: Array, bass_notes: Array, step_dur: float, amp: float) -> AudioStreamWAV:
	var step_samples := int(step_dur * SAMPLE_RATE)
	var steps := lead_notes.size()
	var total := step_samples * steps
	var samples := PackedFloat32Array()
	samples.resize(total)
	var p_lead := 0.0
	var p_bass := 0.0

	for s in range(steps):
		var f_lead := float(lead_notes[s])
		var f_bass := float(bass_notes[s % bass_notes.size()])
		for j in range(step_samples):
			var t := float(j) / float(maxi(1, step_samples))
			var sample_val := 0.0
			if f_lead > 1.0:
				p_lead += f_lead / float(SAMPLE_RATE)
				var env_l := (1.0 - t * 0.55) * minf(1.0, t * 18.0)
				sample_val += _wave_sample(p_lead, "square") * 0.35 * env_l
			if f_bass > 1.0:
				p_bass += f_bass / float(SAMPLE_RATE)
				var env_b := (1.0 - t * 0.4) * minf(1.0, t * 22.0)
				sample_val += _wave_sample(p_bass, "triangle") * 0.45 * env_b
			# Soft hi-hat tick on odd steps
			if s % 2 == 1 and j < step_samples / 5:
				sample_val += randf_range(-1.0, 1.0) * 0.12 * (1.0 - float(j) / float(step_samples / 5))
			samples[s * step_samples + j] = sample_val * amp

	return _samples_to_wav(samples, true)
