class_name Sfx
extends Node
## Procedural sound effects (no audio assets locally). Short synthesized
## blips/noise bursts through a small player pool; volume kept low and
## per-sound rate-limited so a full screen does not turn into noise soup.

const SAMPLE_RATE := 22050
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _last_played: Dictionary = {}
var muted := false

func _ready() -> void:
	for i in range(16):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_streams["hit"] = _tone(190.0, 70.0, 0.07, 0.5, true)
	_streams["swing"] = _noise_sweep(0.11, 0.28)
	_streams["shoot"] = _tone(880.0, 420.0, 0.09, 0.32, false)
	_streams["boom"] = _tone(120.0, 38.0, 0.32, 0.85, true)
	_streams["hurt"] = _tone(300.0, 140.0, 0.14, 0.55, false)
	_streams["pickup"] = _tone(990.0, 1560.0, 0.07, 0.26, false)
	_streams["levelup"] = _arpeggio([660.0, 880.0, 1320.0], 0.09, 0.4)
	_streams["zap"] = _tone(1900.0, 260.0, 0.12, 0.3, true)
	_streams["crit"] = _tone(1500.0, 700.0, 0.08, 0.45, true)
	_streams["die"] = _tone(520.0, 60.0, 0.7, 0.6, false)

func play(name: String, min_interval: float = 0.045, pitch_jitter: float = 0.08) -> void:
	if muted or not _streams.has(name):
		return
	var now := Time.get_ticks_msec() * 0.001
	if now - float(_last_played.get(name, -10.0)) < min_interval:
		return
	_last_played[name] = now
	for p in _players:
		if not p.playing:
			p.stream = _streams[name]
			p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
			p.play()
			return

func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

func _tone(freq_from: float, freq_to: float, seconds: float, volume: float, add_noise: bool) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * seconds)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in range(count):
		var frac := float(i) / float(count)
		var freq := lerpf(freq_from, freq_to, frac)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := pow(1.0 - frac, 1.6)
		var v := sin(phase) * env * volume
		if add_noise:
			v += randf_range(-1.0, 1.0) * env * volume * 0.45
		samples[i] = v
	return _make_wav(samples)

func _noise_sweep(seconds: float, volume: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * seconds)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var lp := 0.0
	for i in range(count):
		var frac := float(i) / float(count)
		var env := sin(PI * frac)
		# crude lowpass whose cutoff follows the sweep
		var alpha := lerpf(0.05, 0.6, frac)
		lp += alpha * (randf_range(-1.0, 1.0) - lp)
		samples[i] = lp * env * volume
	return _make_wav(samples)

func _arpeggio(freqs: Array, note_seconds: float, volume: float) -> AudioStreamWAV:
	var per := int(SAMPLE_RATE * note_seconds)
	var samples := PackedFloat32Array()
	samples.resize(per * freqs.size())
	for n in range(freqs.size()):
		var phase := 0.0
		for i in range(per):
			var frac := float(i) / float(per)
			phase += TAU * float(freqs[n]) / float(SAMPLE_RATE)
			samples[n * per + i] = sin(phase) * (1.0 - frac * 0.6) * volume
	return _make_wav(samples)
