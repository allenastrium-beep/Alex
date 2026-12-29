extends Node
## 程序化奇幻音效与宫崎骏风格五声音阶氛围引擎（无需外部音频文件）。

const SAMPLE_RATE := 22050
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _amb_timer := 0.0

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_build_sounds()

func _build_sounds() -> void:
	_streams["slash_1"] = _make_whoosh(0.16, 420.0, 140.0, 0.45)
	_streams["slash_2"] = _make_whoosh(0.17, 520.0, 180.0, 0.48)
	_streams["slash_3"] = _make_whoosh(0.24, 620.0, 95.0, 0.65)
	_streams["hit"] = _make_impact(0.15, 160.0, 0.7)
	_streams["crit"] = _make_chord([523.25, 659.25, 783.99, 1046.5], 0.28, 0.55)
	_streams["spear"] = _make_whoosh(0.20, 920.0, 260.0, 0.5)
	_streams["roll"] = _make_whoosh(0.22, 240.0, 90.0, 0.38)
	_streams["hurt"] = _make_impact(0.22, 110.0, 0.8)
	_streams["roar"] = _make_roar(0.55, 92.0, 0.75)
	_streams["tame"] = _make_arpeggio([392.0, 440.0, 523.25, 659.25, 783.99], 0.09, 0.45)
	_streams["heal"] = _make_arpeggio([523.25, 659.25, 783.99], 0.08, 0.42)
	_streams["portal"] = _make_arpeggio([261.63, 329.63, 392.0, 523.25, 659.25, 783.99], 0.11, 0.5)
	_streams["whistle"] = _make_whistle(0.32, 880.0, 1320.0, 0.4)
	_streams["chime_1"] = _make_chord([392.0, 587.33], 0.9, 0.18)
	_streams["chime_2"] = _make_chord([440.0, 659.25], 0.9, 0.18)
	_streams["chime_3"] = _make_chord([523.25, 783.99], 0.9, 0.18)

func play(sound_name: String, volume_db := -5.0, pitch := 1.0) -> void:
	if not _streams.has(sound_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[sound_name]
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return
	_players[0].stream = _streams[sound_name]
	_players[0].volume_db = volume_db
	_players[0].pitch_scale = pitch
	_players[0].play()

func _process(delta: float) -> void:
	if not Game.started:
		return
	_amb_timer -= delta
	if _amb_timer <= 0.0:
		_amb_timer = randf_range(4.5, 9.0)
		var keys := ["chime_1", "chime_2", "chime_3"]
		play(keys[randi() % keys.size()], -18.0, randf_range(0.95, 1.05))

func _samples_to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav

func _make_whoosh(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		var env := sin(t * PI) * pow(1.0 - t, 0.5)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var noise := randf_range(-1.0, 1.0) * 0.55
		buf[i] = (sin(phase) * 0.45 + noise) * env * amp
	return _samples_to_wav(buf)

func _make_impact(dur: float, freq: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		var env := exp(-t * 14.0)
		var f := lerpf(freq, 38.0, t)
		phase += TAU * f / float(SAMPLE_RATE)
		var punch := sin(phase) * 0.7 + randf_range(-1.0, 1.0) * 0.3 * exp(-t * 25.0)
		buf[i] = punch * env * amp
	return _samples_to_wav(buf)

func _make_roar(dur: float, base_f: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		var env := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.55, 1.0, t))
		var f := base_f * (1.15 - 0.35 * t + 0.08 * sin(t * 28.0))
		phase += TAU * f / float(SAMPLE_RATE)
		var growl := sin(phase) * 0.5 + sin(phase * 2.01) * 0.25 + randf_range(-1.0, 1.0) * 0.25
		buf[i] = growl * env * amp
	return _samples_to_wav(buf)

func _make_whistle(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		var env := sin(t * PI)
		var f := lerpf(f0, f1, smoothstep(0.0, 0.7, t)) + sin(t * 32.0) * 25.0
		phase += TAU * f / float(SAMPLE_RATE)
		buf[i] = sin(phase) * env * amp
	return _samples_to_wav(buf)

func _make_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / float(n)
		var env := smoothstep(0.0, 0.02, t) * exp(-t * 5.0)
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * float(i) / float(SAMPLE_RATE))
		buf[i] = (s / float(freqs.size())) * env * amp
	return _samples_to_wav(buf)

func _make_arpeggio(freqs: Array, step_dur: float, amp: float) -> AudioStreamWAV:
	var total := step_dur * float(freqs.size()) + 0.35
	var n := int(SAMPLE_RATE * total)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for idx in freqs.size():
		var start_i := int(float(idx) * step_dur * float(SAMPLE_RATE))
		var note_n := int(0.42 * float(SAMPLE_RATE))
		var f := float(freqs[idx])
		for j in note_n:
			var k := start_i + j
			if k >= n:
				break
			var t := float(j) / float(note_n)
			var env := smoothstep(0.0, 0.03, t) * exp(-t * 6.5)
			buf[k] += (sin(TAU * f * float(j) / float(SAMPLE_RATE)) * 0.75
				+ sin(TAU * f * 2.0 * float(j) / float(SAMPLE_RATE)) * 0.25) * env * amp
	return _samples_to_wav(buf)
