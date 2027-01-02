extends RefCounted
# The boss's sounds and battle drums, all made in code.

const SOUND := preload("res://scripts/sound.gd")
const RATE := 22050

static func _make(seconds: float, kind: String, loop := false) -> AudioStreamWAV:
	var total := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(total * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var low := 0.0
	var phase := 0.0
	for i in range(total):
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		var value := 0.0
		match kind:
			"roar":
				low = lerpf(low, noise, 0.08)
				phase += (52.0 + sin(t * 5.0) * 9.0 + 40.0 * sin(PI * t / seconds)) / RATE
				var throat := fmod(phase, 1.0) * 2.0 - 1.0
				value = (throat * 0.55 + low * 1.8) * (0.75 + 0.25 * sin(t * TAU * 23.0)) * minf(t * 3.0, 1.0) * minf((seconds - t) * 1.6, 1.0)
			"boom":
				low = lerpf(low, noise, 0.05)
				value = (sin(t * TAU * (44.0 - t * 14.0)) + low * 2.5) * exp(-t * 3.2)
			"shatter":
				value = noise * exp(-t * 9.0) * 0.7
				for k in range(5):
					var start := k * 0.09
					if t > start:
						value += sin((t - start) * TAU * (2100.0 + k * 530.0)) * exp(-(t - start) * 14.0) * 0.28
			"strike":
				value = noise * exp(-t * 45.0) + sin(t * TAU * 140.0) * exp(-t * 18.0)
			"drums":
				# Four slow beats with a low drone underneath; loops cleanly over 4 seconds.
				var beat := fmod(t, 1.0)
				low = lerpf(low, noise, 0.03)
				value = sin(beat * TAU * (58.0 - beat * 40.0)) * exp(-beat * 7.0) * 0.8
				var off := fmod(t + 0.34, 2.0)
				value += sin(off * TAU * 70.0) * exp(-off * 11.0) * 0.45
				value += (sin(t * TAU * 36.5) + sin(t * TAU * 55.0) * 0.6) * 0.13 + low * 0.25
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 22000.0))
	return SOUND._wav(data, RATE, loop)

static func players(parent: Node) -> Dictionary:
	var result := {}
	for entry in [["roar", 3.2], ["boom", 1.4], ["shatter", 1.0], ["strike", 0.35], ["drums", 4.0]]:
		var player := AudioStreamPlayer.new()
		player.stream = _make(float(entry[1]), str(entry[0]), entry[0] == "drums")
		player.volume_db = -7.0 if entry[0] == "drums" else 0.0
		parent.add_child(player)
		result[entry[0]] = player
	return result
