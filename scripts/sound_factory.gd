extends RefCounted

## Procedural one-shot sounds — no audio files needed.


static func create_gunshot() -> AudioStreamWAV:
	return _noise_burst(0.12, 0.85, 1800.0, 400.0)


static func create_hit() -> AudioStreamWAV:
	return _tone_burst(880.0, 0.06, 0.35, true)


static func create_enemy_death() -> AudioStreamWAV:
	return _noise_burst(0.18, 0.5, 600.0, 120.0)


static func create_xp_pickup() -> AudioStreamWAV:
	return _tone_burst(660.0, 0.14, 0.4, false, 1320.0)


static func create_player_hurt() -> AudioStreamWAV:
	return _tone_burst(220.0, 0.09, 0.22, true, 440.0)


static func _noise_burst(
	duration: float,
	volume: float,
	start_freq: float,
	end_freq: float
) -> AudioStreamWAV:
	var sample_rate := 22050
	var count := maxi(int(sample_rate * duration), 1)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var phase := 0.0

	for i in count:
		var t := float(i) / float(count)
		var envelope := (1.0 - t) * (1.0 - t)
		var freq := lerpf(start_freq, end_freq, t)
		phase += freq / float(sample_rate)
		var noise := rng.randf_range(-1.0, 1.0)
		var tone := sin(TAU * phase)
		var sample := (noise * 0.65 + tone * 0.35) * envelope * volume
		_write_sample(data, i, sample)

	return _make_stream(data, sample_rate)


static func _tone_burst(
	freq: float,
	duration: float,
	volume: float,
	sharp: bool,
	harmonic_freq: float = 0.0
) -> AudioStreamWAV:
	var sample_rate := 22050
	var count := maxi(int(sample_rate * duration), 1)
	var data := PackedByteArray()
	data.resize(count * 2)

	for i in count:
		var t := float(i) / float(count)
		var envelope := exp(-t * (12.0 if sharp else 6.0))
		var sample := sin(TAU * freq * t) * envelope * volume
		if harmonic_freq > 0.0:
			sample += sin(TAU * harmonic_freq * t) * envelope * volume * 0.35
		_write_sample(data, i, sample)

	return _make_stream(data, sample_rate)


static func _write_sample(data: PackedByteArray, index: int, sample: float) -> void:
	var s16 := int(clampf(sample, -1.0, 1.0) * 32767.0)
	data[index * 2] = s16 & 0xFF
	data[index * 2 + 1] = (s16 >> 8) & 0xFF


static func _make_stream(data: PackedByteArray, sample_rate: int) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream
