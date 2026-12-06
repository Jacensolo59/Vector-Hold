extends Node
## Synthesized weapon voices. No audio files. Unlocks with the first button press.

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _unlocked: bool = false
var _next_play: Dictionary = {}
var _music: AudioStreamPlayer
const HIT_SOUND = preload("res://audio/hit.wav")
const RATE := 22050


func _ready() -> void:
	_streams = {
		"ui": _ui(),
		"rail": _rail(),
		"missile": _missile(),
		"laser": _laser(),
		"tesla": _tesla(),
		"flame": _flame(),
		"drone": _drone(),
		"hit": HIT_SOUND,
		"hull": _hull(),
		"level": _arpeggio(),
		"dead": _dead(),
	}
	for _i in 16:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_apply_bus()
	call_deferred("_build_music")


func _process(_dt: float) -> void:
	if not _unlocked or _music == null or _music.stream == null:
		return
	if Profile.music_volume <= 0.01:
		if _music.playing:
			_music.stop()
		return
	if not _music.playing:
		_music.volume_db = _music_db()
		_music.play()


func _build_music() -> void:
	_music.stream = _music_loop()
	if _unlocked:
		_start_music()


func unlock() -> void:
	_unlocked = true
	_start_music()


func play(kind: String) -> void:
	if not _unlocked:
		return
	if Profile.sfx_volume <= 0.01:
		return
	if not _streams.has(kind):
		return
	var now := Time.get_ticks_msec() * 0.001
	if now < float(_next_play.get(kind, 0.0)):
		return
	var gap := 0.0
	match kind:
		"laser":
			gap = 0.12
		"flame":
			gap = 0.16
		"drone":
			gap = 0.07
		"hit":
			gap = 0.18
	_next_play[kind] = now + gap
	for player in _players:
		if not player.playing:
			player.stream = _streams[kind]
			player.volume_db = linear_to_db(clampf(Profile.sfx_volume, 0.001, 1.0))
			player.play()
			return


func apply_volume() -> void:
	_apply_bus()
	if _music != null:
		_music.volume_db = _music_db()
		if Profile.music_volume <= 0.01 and _music.playing:
			_music.stop()
		elif _unlocked:
			_start_music()


func _start_music() -> void:
	if _music == null or Profile.music_volume <= 0.01:
		return
	_music.volume_db = _music_db()
	if not _music.playing:
		_music.play()


func _music_db() -> float:
	return linear_to_db(clampf(Profile.music_volume, 0.001, 1.0))


func _apply_bus() -> void:
	var bus := AudioServer.get_bus_index("Master")
	var silent := Profile.sfx_volume <= 0.001 and Profile.music_volume <= 0.001
	AudioServer.set_bus_mute(bus, silent)
	if not silent:
		AudioServer.set_bus_volume_db(bus, 0.0)


func _ui() -> AudioStreamWAV:
	return _sweep(0.045, 740.0, 990.0, 0.2, 0.0, 1.4)


func _music_loop() -> AudioStreamWAV:
	# Four seconds at a low rate. Restarted from _process. A native loop of a
	# long script-built clip crashes the audio mixer on Android and Windows.
	var rate := 11025
	var dur := 4.0
	var count := rate * 4
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	var fifth := 0.0
	var step := 1.0 / float(rate)
	for i in count:
		var t := float(i) * step
		low += TAU * 55.0 * step
		fifth += TAU * 82.5 * step
		var breath := 0.72 + 0.28 * sin(TAU * t / dur)
		var pad := (sin(low) * 0.55 + sin(fifth) * 0.28) * breath
		var pulse := 0.0
		var slot := fposmod(t, 2.0)
		if slot < 0.2:
			pulse = sin(TAU * 70.0 * slot) * exp(-slot * 18.0)
		var note := _music_note(t, 0.35, 220.0, 0.5) + _music_note(t, 1.3, 165.0, 0.55) + _music_note(t, 2.25, 247.5, 0.45) + _music_note(t, 3.15, 330.0, 0.4)
		var sample := (pad * 0.34 + pulse * 0.12 + note) * 0.55
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := _wav(data)
	stream.mix_rate = rate
	return stream


func _music_note(t: float, at: float, freq: float, hold: float) -> float:
	var u := t - at
	if u < 0.0 or u > hold:
		return 0.0
	return sin(TAU * freq * u) * exp(-u * 3.2) * 0.22


func _rail() -> AudioStreamWAV:
	# Low cannon boom. No high chirp, so it does not read as a laser.
	var dur := 0.7
	var count := _count(dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var brown := 0.0
	for i in count:
		var t := float(i) / float(RATE)
		var u := float(i) / float(count)
		var freq := lerpf(62.0, 28.0, u)
		phase += TAU * freq / float(RATE)
		brown = clampf(brown * 0.985 + (randf() * 2.0 - 1.0) * 0.09, -1.0, 1.0)
		var attack := clampf(t / 0.01, 0.0, 1.0)
		var env := attack * exp(-t * 2.4)
		var body := sin(phase) * 0.72 + sin(phase * 0.49) * 0.28
		var blast := brown * (1.0 if t < 0.06 else 0.35)
		_write(data, i, (body * 0.9 + blast * 0.42) * env, dur, t)
	return _wav(data)


func _missile() -> AudioStreamWAV:
	# Rocket whoosh: low rising body under brown noise.
	var dur := 0.28
	var count := _count(dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var brown := 0.0
	for i in count:
		var t := float(i) / float(RATE)
		var u := float(i) / float(count)
		var freq := lerpf(70.0, 150.0, u)
		phase += TAU * freq / float(RATE)
		brown = clampf(brown + (randf() * 2.0 - 1.0) * 0.12, -1.0, 1.0)
		var attack := clampf(t / 0.03, 0.0, 1.0)
		var env := attack * pow(1.0 - u, 0.65)
		var sample := (sin(phase) * 0.45 + brown * 0.7) * env
		_write(data, i, sample * 0.4, dur, t)
	return _wav(data)


func _laser() -> AudioStreamWAV:
	# Clean beam pulse. Short, so the damage ticks read as a pulsed laser.
	var dur := 0.09
	var count := _count(dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var u := float(i) / float(count)
		var freq := lerpf(620.0, 980.0, u)
		phase += TAU * freq / float(RATE)
		var env := sin(u * PI)
		var body := sin(phase) * 0.75 + sin(phase * 2.0) * 0.18
		_write(data, i, body * env * 0.28, dur, float(i) / float(RATE))
	return _wav(data)


func _tesla() -> AudioStreamWAV:
	# Buzz plus random arc pops.
	var dur := 0.13
	var count := _count(dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var u := float(i) / float(count)
		phase += TAU * 95.0 / float(RATE)
		var buzz := sin(phase) * 0.35 + sin(phase * 3.0) * 0.2
		var pop := 0.0
		if randf() < 0.08:
			pop = (randf() * 2.0 - 1.0) * randf_range(0.4, 1.0)
		var zap := sin(phase * lerpf(14.0, 28.0, randf())) * (1.0 if randf() < 0.25 else 0.15)
		var env := pow(1.0 - u, 0.45)
		_write(data, i, (buzz + pop * 0.8 + zap * 0.25) * env * 0.38, dur, float(i) / float(RATE))
	return _wav(data)


func _flame() -> AudioStreamWAV:
	# A burst of fire. Ticks sit close enough to read as a roar.
	var dur := 0.16
	var count := _count(dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var brown := 0.0
	var phase := 0.0
	for i in count:
		var u := float(i) / float(count)
		phase += TAU * 58.0 / float(RATE)
		brown = clampf(brown * 0.96 + (randf() * 2.0 - 1.0) * 0.18, -1.0, 1.0)
		var crack := 0.0
		if randf() < 0.04:
			crack = randf()
		var env := sin(clampf(u, 0.0, 1.0) * PI)
		var sample := (brown * 0.75 + sin(phase) * 0.2 + crack * 0.35) * env
		_write(data, i, sample * 0.36, dur, float(i) / float(RATE))
	return _wav(data)


func _drone() -> AudioStreamWAV:
	return _sweep(0.04, 980.0, 1560.0, 0.16, 0.05, 1.8)


func _hull() -> AudioStreamWAV:
	var dur := 0.2
	var count := _count(dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var u := float(i) / float(count)
		phase += TAU * lerpf(110.0, 55.0, u) / float(RATE)
		var env := pow(1.0 - u, 0.7)
		var thump := sin(phase) * 0.7 + (randf() * 2.0 - 1.0) * 0.35 * (1.0 - u)
		_write(data, i, thump * env * 0.46, dur, float(i) / float(RATE))
	return _wav(data)


func _dead() -> AudioStreamWAV:
	return _sweep(0.42, 160.0, 48.0, 0.4, 0.12, 0.55)


func _arpeggio() -> AudioStreamWAV:
	var dur := 0.28
	var count := _count(dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var freqs: Array[float] = [523.0, 659.0, 784.0]
	var phase := 0.0
	var slice := maxi(int(count / 3), 1)
	for i in count:
		var which := mini(int(float(i) / float(count) * 3.0), 2)
		phase += TAU * freqs[which] / float(RATE)
		var env := 1.0 - float(i % slice) / float(slice)
		_write(data, i, sin(phase) * env * 0.28, dur, float(i) / float(RATE))
	return _wav(data)


func _sweep(dur: float, from_hz: float, to_hz: float, volume: float, noise: float, decay: float) -> AudioStreamWAV:
	var count := _count(dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var u := float(i) / float(count)
		phase += TAU * lerpf(from_hz, to_hz, u) / float(RATE)
		var env := pow(1.0 - u, decay)
		var sample := sin(phase) * (1.0 - noise) + (randf() * 2.0 - 1.0) * noise
		_write(data, i, sample * env * volume, dur, float(i) / float(RATE))
	return _wav(data)


func _count(dur: float) -> int:
	return maxi(int(RATE * dur), 8)


func _write(data: PackedByteArray, i: int, sample_f: float, dur: float, t: float) -> void:
	var edge := clampf(minf(t / 0.003, (dur - t) / 0.004), 0.0, 1.0)
	data.encode_s16(i * 2, int(clampf(sample_f * edge, -1.0, 1.0) * 32767.0))


func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream
