class_name SfxSynth
extends RefCounted

## Original procedural PCM sound synthesizer — zero copyrighted audio assets.
## Generates crisp, minimalist 16-bit mono WAV streams at runtime.

const SAMPLE_RATE := 22050

static func create_tone(freq_start: float, freq_end: float, duration: float, volume: float = 0.25, wave: String = "sine", decay: float = 4.0) -> AudioStreamWAV:
	var sample_count := maxi(64, int(duration * SAMPLE_RATE))
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase := 0.0
	for i in sample_count:
		var t := float(i) / float(sample_count)
		var freq := lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var s := 0.0
		match wave:
			"square":
				s = 1.0 if sin(phase) >= 0.0 else -1.0
			"triangle":
				s = asin(sin(phase)) * (2.0 / PI)
			"noise":
				s = randf_range(-1.0, 1.0)
			_:
				s = sin(phase)
		var env := pow(maxf(0.0, 1.0 - t), decay)
		var attack := minf(1.0, float(i) / 48.0)
		var val := clampi(int(s * env * attack * volume * 32767.0), -32768, 32767)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream

static func create_chime(freqs: Array, step_dur: float = 0.085, volume: float = 0.22) -> AudioStreamWAV:
	var total_dur := float(freqs.size()) * step_dur + 0.18
	var sample_count := int(total_dur * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in sample_count:
		var sec := float(i) / float(SAMPLE_RATE)
		var mix := 0.0
		for n in freqs.size():
			var start := float(n) * step_dur
			if sec >= start:
				var dt := sec - start
				var env := exp(-dt * 7.5) * minf(1.0, dt / 0.008)
				mix += sin(TAU * float(freqs[n]) * dt) * env
		var val := clampi(int(mix * volume * 0.55 * 32767.0), -32768, 32767)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream

static func build_bank() -> Dictionary:
	return {
		"jump": create_tone(240.0, 520.0, 0.12, 0.20, "triangle", 1.8),
		"land": create_tone(120.0, 55.0, 0.075, 0.18, "triangle", 3.5),
		"step": create_tone(180.0, 95.0, 0.035, 0.07, "noise", 5.0),
		"switch": create_tone(620.0, 880.0, 0.06, 0.18, "square", 3.0),
		"telegraph": create_tone(540.0, 620.0, 0.07, 0.10, "sine", 2.0),
		"slam": create_tone(110.0, 38.0, 0.18, 0.28, "noise", 2.6),
		"death": create_tone(280.0, 62.0, 0.28, 0.26, "triangle", 1.8),
		"exit": create_chime([523.25, 659.25, 783.99, 1046.5], 0.065, 0.24),
		"ability": create_tone(380.0, 760.0, 0.16, 0.19, "sine", 1.8),
		"revive": create_chime([392.0, 523.25, 659.25], 0.07, 0.20),
		"ui_click": create_tone(720.0, 540.0, 0.04, 0.10, "sine", 4.0),
		"decoy": create_tone(220.0, 140.0, 0.20, 0.20, "square", 2.5),
	}
