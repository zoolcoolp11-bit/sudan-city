extends RefCounted
# Generates every sound in the game at runtime (no external audio assets).


func _pack(samples: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var n := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var v: float = clampf(samples[i], -1.0, 1.0)
		bytes.encode_s16(i * 2, int(round(v * 30000.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func engine_loop() -> AudioStreamWAV:
	# 0.4 s seamless engine idle (45 Hz fundamental + harmonics + saw buzz)
	var rate := 11025
	var n := 4410
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in n:
		var t := float(i) / float(rate)
		var ph := fmod(t * 45.0, 1.0)
		var saw := (ph * 2.0 - 1.0) * 0.35
		var tone := sin(TAU * 45.0 * t) * 0.5 + sin(TAU * 90.0 * t) * 0.28 + sin(TAU * 135.0 * t) * 0.12
		samples[i] = (tone + saw) * 0.55
	return _pack(samples, rate, true)


func footstep() -> AudioStreamWAV:
	# short sandy crunch
	var rate := 16000
	var n := 1600
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var lp := 0.0
	for i in n:
		var x := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.72 + x * 0.28
		var env := pow(1.0 - float(i) / float(n), 2.5)
		samples[i] = lp * env * 1.6
	return _pack(samples, rate, false)


func ambient_wind() -> AudioStreamWAV:
	# 2 s seamless desert wind rumble (sum of integer-cycle partials)
	var rate := 8000
	var dur := 2.0
	var n := int(float(rate) * dur)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var comps: Array = []
	for k in range(16, 52):
		comps.append([float(k) / dur, rng.randf_range(0.0, TAU), 1.0 / float(k)])
	for i in n:
		var t := float(i) / float(rate)
		var v := 0.0
		for c in comps:
			v += sin(TAU * float(c[0]) * t + float(c[1])) * float(c[2])
		samples[i] = v * 0.35
	return _pack(samples, rate, true)
