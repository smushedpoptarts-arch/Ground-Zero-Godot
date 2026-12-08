extends RefCounted

## Procedural one-shot sounds — no audio files needed.


static func create_gunshot() -> AudioStreamWAV:
	return _rifle_crack()


## A rifle crack with a real transient: sharp snap on top, weight underneath,
## and a longer tail so it carries. Highs are tamed but not removed.
static func _rifle_crack() -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := 0.16
	var count := maxi(int(sample_rate * duration), 1)
	var data := PackedByteArray()
	data.resize(count * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1337

	# Two low-pass stages: the first keeps the snap bright, the second
	# smooths the tail so it fades out instead of cutting off.
	var lp_fast := 0.0
	var lp_slow := 0.0

	# Body tone falling from a low thump to a deeper one.
	var body_phase := 0.0

	for i in count:
		var t := float(i) / float(count)

		# Crack envelope: very sharp, then a slower tail that carries.
		var crack_env := exp(-t * 20.0)
		var tail_env := exp(-t * 4.5)

		var noise := rng.randf_range(-1.0, 1.0)
		lp_fast += (noise - lp_fast) * 0.45
		lp_slow += (lp_fast - lp_slow) * 0.22

		# The bright snap only lives at the very start.
		var snap := (lp_fast - lp_slow) * crack_env * 0.5
		# The smoothed noise gives the body and the carry.
		var body_noise := lp_slow * tail_env * 0.75

		var body_freq := lerpf(165.0, 62.0, t)
		body_phase += body_freq / float(sample_rate)
		var thump := sin(TAU * body_phase) * tail_env * 0.5

		var sample := (snap + body_noise + thump) * 0.62
		_write_sample(data, i, sample)

	return _make_stream(data, sample_rate)


static func create_hit() -> AudioStreamWAV:
	return _impact_tick()


## A short, dry impact tick. Sits above the gunshot in pitch so the two read
## as separate events, with no high-end hiss of its own.
static func _impact_tick() -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := 0.05
	var count := maxi(int(sample_rate * duration), 1)
	var data := PackedByteArray()
	data.resize(count * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = 909

	var lp := 0.0
	var tick_phase := 0.0

	for i in count:
		var t := float(i) / float(count)

		# Very fast decay — it's a tick, not a tone.
		var env := exp(-t * 38.0)

		# Low-passed noise gives the "thwack" of contact.
		var noise := rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.32

		# A short mid tone at 520 Hz so it cuts through the rifle without
		# competing with it in the low end.
		tick_phase += 520.0 / float(sample_rate)
		var tick := sin(TAU * tick_phase)

		var sample := (lp * 0.7 + tick * 0.3) * env * 0.45
		_write_sample(data, i, sample)

	return _make_stream(data, sample_rate)


static func create_enemy_death() -> AudioStreamWAV:
	return _noise_burst(0.18, 0.5, 600.0, 120.0)


static func create_xp_pickup() -> AudioStreamWAV:
	return _tone_burst(660.0, 0.14, 0.4, false, 1320.0)


static func create_player_hurt() -> AudioStreamWAV:
	return _tone_burst(220.0, 0.09, 0.22, true, 440.0)


## Level cleared: a rising three-note chime that resolves upward.
static func create_level_cleared() -> AudioStreamWAV:
	return _chord([523.25, 659.25, 783.99], 0.9, 0.34, 3.2)


## New level starting: a low, wide swell under the next stage.
static func create_level_start() -> AudioStreamWAV:
	return _chord([130.81, 196.00, 261.63], 1.3, 0.26, 1.6)


## The run is over for good.
static func create_run_over() -> AudioStreamWAV:
	return _chord([196.00, 146.83, 110.00], 1.6, 0.30, 1.2)


## A slow swell of stacked notes, each entering a beat apart so it blooms
## instead of hitting all at once.
static func _chord(freqs: Array, duration: float, volume: float, decay: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var count := maxi(int(sample_rate * duration), 1)
	var data := PackedByteArray()
	data.resize(count * 2)
	var voices := freqs.size()

	for i in count:
		var t := float(i) / float(count)
		var sample := 0.0
		for v in voices:
			# Each voice fades in a little later, giving a bloom.
			var start := float(v) * 0.06
			if t < start:
				continue
			var local := (t - start) / maxf(1.0 - start, 0.001)
			var attack := minf(local * 12.0, 1.0)
			var envelope := attack * exp(-local * decay)
			sample += sin(TAU * float(freqs[v]) * t) * envelope
		sample = sample / float(voices) * volume
		_write_sample(data, i, sample)

	return _make_stream(data, sample_rate)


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
