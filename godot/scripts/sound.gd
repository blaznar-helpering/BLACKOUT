extends RefCounted
# Sounds made in code: a low ambient bed and footsteps.

static func ambient(outdoors: bool) -> AudioStreamPlayer:
	var rate := 22050
	var length := rate * 8
	var data := PackedByteArray()
	data.resize(length * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var wind := 0.0
	for i in range(length):
		var t := float(i) / rate
		wind = lerpf(wind, rng.randf_range(-1.0, 1.0), 0.06 if outdoors else 0.015)
		# Whole numbers of cycles in 8 seconds keep the loop seamless.
		var swell := 0.6 + 0.4 * sin(t * TAU * 0.25)
		var value := wind * swell * (0.5 if outdoors else 0.35)
		if not outdoors:
			value += sin(t * TAU * 55.0) * 0.12 + sin(t * TAU * 55.5) * 0.12
		elif fmod(t, 2.0) > 1.6:
			value += sin(t * TAU * 4200.0) * maxf(0.0, sin(t * TAU * 25.0)) * 0.025
		var fade := minf(1.0, minf(t, 8.0 - t) * 20.0)
		data.encode_s16(i * 2, int(clampf(value * fade, -1.0, 1.0) * 12000.0))
	var player := AudioStreamPlayer.new()
	player.stream = _wav(data, rate, true)
	player.autoplay = true
	return player

static func step() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(3000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var soft := 0.0
	for i in range(1500):
		soft = lerpf(soft, rng.randf_range(-1.0, 1.0), 0.25)
		data.encode_s16(i * 2, int(soft * exp(-i / 260.0) * 11000.0))
	return _wav(data, 22050, false)

static func _wav(data: PackedByteArray, rate: int, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = int(data.size() / 2.0)
	return wav
