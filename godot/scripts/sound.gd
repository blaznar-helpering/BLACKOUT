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

# One footfall: the heel lands, then the toe rolls down a moment later.
# Returns several takes so no two steps in a row sound the same.
static func steps(surface: String) -> Array[AudioStreamWAV]:
	# [body pitch, body level, grit level, grit brightness, crackle chance, ring pitch, ring level, length]
	var styles := {
		"concrete": [92.0, 0.75, 0.5, 0.5, 0.0, 0.0, 0.0, 0.16],
		"metal": [110.0, 0.55, 0.35, 0.6, 0.0, 410.0, 0.22, 0.26],
		"grass": [70.0, 0.4, 0.75, 0.16, 0.012, 0.0, 0.0, 0.22],
		"gravel": [80.0, 0.5, 0.65, 0.65, 0.03, 0.0, 0.0, 0.22],
		"water": [120.0, 0.25, 0.9, 0.3, 0.004, 0.0, 0.0, 0.34]}
	var style: Array = styles.get(surface, styles["concrete"])
	var rate := 22050
	var takes: Array[AudioStreamWAV] = []
	for take in range(5):
		var rng := RandomNumberGenerator.new()
		rng.seed = surface.hash() + take * 97
		var total := int(rate * float(style[7]))
		var data := PackedByteArray()
		data.resize(total * 2)
		var soft := 0.0
		var rumble := 0.0
		var crackle := 0.0
		var gap := rng.randf_range(0.045, 0.07)
		var tune := rng.randf_range(0.9, 1.1)
		for i in range(total):
			var t := float(i) / rate
			var noise := rng.randf_range(-1.0, 1.0)
			soft = lerpf(soft, noise, float(style[3]))
			rumble = lerpf(rumble, noise, 0.05)
			if rng.randf() < float(style[4]):
				crackle = 1.0
			crackle *= 0.97
			var value := 0.0
			for hit in [[0.0, 1.0], [gap, 0.55]]:
				var since: float = t - float(hit[0])
				if since < 0.0:
					continue
				var attack := minf(1.0, since * 400.0)
				var thump := sin(TAU * float(style[0]) * tune * since) * exp(-since * 48.0) + rumble * 3.0 * exp(-since * 38.0)
				var grit := soft * exp(-since * (11.0 if surface == "water" else 34.0))
				value += (thump * float(style[1]) + grit * float(style[2])) * float(hit[1]) * attack
			value += soft * crackle * 0.5 * exp(-t * 14.0)
			value += sin(TAU * float(style[5]) * tune * t) * exp(-t * 20.0) * float(style[6])
			if surface == "water":
				value += sin(TAU * (500.0 + 900.0 * t) * t) * exp(-t * 16.0) * 0.18
			data.encode_s16(i * 2, int(clampf(value * minf(1.0, (total - i) / 200.0), -1.0, 1.0) * 15000.0))
		takes.append(_wav(data, rate, false))
	return takes

# A fist or blade on a tree trunk.
static func knock() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(int(rate * 0.22) * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in range(data.size() / 2):
		var t := float(i) / rate
		var value := sin(TAU * 190.0 * t) * exp(-t * 34.0) + sin(TAU * 420.0 * t) * exp(-t * 55.0) * 0.5 + rng.randf_range(-1.0, 1.0) * exp(-t * 120.0) * 0.6
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 16000.0))
	return _wav(data, rate, false)

static func _wav(data: PackedByteArray, rate: int, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = int(data.size() / 2.0)
	return wav
