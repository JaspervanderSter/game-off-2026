extends RefCounted
## A small offline synthesiser for the island endings' music
## (tools/ending_music.gd): wavetable voices (harp, bell, celesta, pad,
## strings, brass, choir), drums (timpani, snare, crash, rolls), noise swells,
## whooshes and firework bursts, then a light Schroeder reverb. Times are in
## seconds, pitches in MIDI notes (60 = middle C). Seeded, so a cue renders the
## same every time. Pure computation, safe on a worker thread.

const RATE := 22050
const TABLE := 2048

var buf := PackedFloat32Array()
var rng := RandomNumberGenerator.new()
static var _tables := {}


func _init(seconds: float, seed_value := 1) -> void:
	buf.resize(int(seconds * RATE))
	rng.seed = seed_value


static func hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


static func _table(name: String) -> PackedFloat32Array:
	if _tables.has(name):
		return _tables[name]
	var harmonics: Array = {
		"sine": [1.0],
		"harp": [1.0, 0.42, 0.2, 0.1, 0.05],
		"pad": [1.0, 0.5, 0.33, 0.25, 0.2, 0.16, 0.13, 0.11],
		"brass": [1.0, 0.85, 0.7, 0.55, 0.42, 0.32, 0.24, 0.17, 0.12, 0.08],
		"reed": [1.0, 0.05, 0.4, 0.03, 0.22, 0.02, 0.12],
	}[name]
	var out := PackedFloat32Array()
	out.resize(TABLE + 1)
	var peak := 0.0
	for i in TABLE:
		var x := 0.0
		for h in harmonics.size():
			x += harmonics[h] * sin(TAU * (h + 1) * i / TABLE)
		out[i] = x
		peak = maxf(peak, absf(x))
	for i in TABLE:
		out[i] /= peak
	out[TABLE] = out[0]
	_tables[name] = out
	return out


## One oscillator note added to the buffer: attack, then a sustain that decays
## with `tau` seconds (0 keeps it level), then a release after `dur`.
## `cutoff` > 0 runs it through a one-pole low-pass; `vibrato` is a depth in
## semitones at 5.5 Hz; `bend` starts that many semitones off and glides in.
func tone(t0: float, dur: float, midi: float, amp: float, table := "sine", attack := 0.01, tau := 0.0,
		release := 0.2, cutoff := 0.0, vibrato := 0.0, bend := 0.0, detune := 0.0) -> void:
	var tab := _table(table)
	var start := int(t0 * RATE)
	var hold := int(dur * RATE)
	var total := hold + int(release * RATE)
	var base := hz(midi + detune / 100.0)
	var phase := rng.randf() * TABLE
	var decay := exp(-1.0 / (tau * RATE)) if tau > 0.0 else 1.0
	var level := 1.0
	var a := 1.0 - exp(-TAU * cutoff / RATE) if cutoff > 0.0 else 1.0
	var y := 0.0
	var att := maxf(1.0, attack * RATE)
	var rel := maxf(1.0, release * RATE)
	for i in total:
		var n := start + i
		if n >= buf.size():
			break
		if n < 0:
			continue
		var f := base
		if vibrato > 0.0:
			f *= pow(2.0, vibrato / 12.0 * sin(TAU * 5.5 * i / RATE) * minf(1.0, i / (0.3 * RATE)))
		if bend != 0.0:
			f *= pow(2.0, bend / 12.0 * exp(-i / (0.06 * RATE)))
		phase += f * TABLE / RATE
		if phase >= TABLE:
			phase -= TABLE * floorf(phase / TABLE)
		var k := int(phase)
		var x := lerpf(tab[k], tab[k + 1], phase - k)
		var env := minf(1.0, i / att) * level
		level *= decay
		if i > hold:
			env *= maxf(0.0, 1.0 - (i - hold) / rel)
		if cutoff > 0.0:
			y += a * (x - y)
			x = y
		buf[n] += x * env * amp


# --- Instruments --------------------------------------------------------------

func harp(t: float, midi: float, amp := 0.25, ring := 1.2) -> void:
	tone(t, ring, midi, amp, "harp", 0.003, ring * 0.4, 0.3, 4200.0)


func pluck(t: float, midi: float, amp := 0.2) -> void:
	tone(t, 0.25, midi, amp, "harp", 0.002, 0.09, 0.08, 2600.0)


## Inharmonic partials with faster-decaying highs: a struck bell.
func bell(t: float, midi: float, amp := 0.2, ring := 2.5) -> void:
	tone(t, ring, midi, amp, "sine", 0.002, ring * 0.45, 0.5)
	tone(t, ring, midi + 12.0 * log(2.76) / log(2.0), amp * 0.45, "sine", 0.002, ring * 0.18, 0.3)
	tone(t, ring, midi + 12.0 * log(5.4) / log(2.0), amp * 0.25, "sine", 0.001, ring * 0.08, 0.2)
	tone(t, ring, midi + 12.0, amp * 0.3, "sine", 0.002, ring * 0.3, 0.3)


func celesta(t: float, midi: float, amp := 0.16) -> void:
	tone(t, 1.0, midi, amp, "sine", 0.002, 0.35, 0.3)
	tone(t, 1.0, midi + 12.0, amp * 0.35, "sine", 0.002, 0.12, 0.2)
	tone(t, 1.0, midi + 24.0 + 0.3, amp * 0.12, "sine", 0.001, 0.05, 0.1)


func pad(t: float, dur: float, chord: Array, amp := 0.07, attack := 0.6, release := 0.9, cutoff := 1400.0) -> void:
	for m in chord:
		tone(t, dur, m, amp, "pad", attack, 0.0, release, cutoff, 0.0, 0.0, -6.0)
		tone(t, dur, m, amp, "pad", attack, 0.0, release, cutoff, 0.0, 0.0, 6.0)


func strings(t: float, dur: float, midi: float, amp := 0.08, attack := 0.15) -> void:
	tone(t, dur, midi, amp, "pad", attack, 0.0, 0.35, 2600.0, 0.12, 0.0, -4.0)
	tone(t, dur, midi, amp, "pad", attack, 0.0, 0.35, 2600.0, 0.1, 0.0, 5.0)


func choir(t: float, dur: float, chord: Array, amp := 0.06, attack := 0.8) -> void:
	for m in chord:
		tone(t, dur, m, amp, "reed", attack, 0.0, 1.0, 1100.0, 0.18, 0.0, -8.0)
		tone(t, dur, m, amp, "reed", attack, 0.0, 1.0, 1100.0, 0.15, 0.0, 7.0)


func brass(t: float, dur: float, midi: float, amp := 0.12) -> void:
	tone(t, dur, midi, amp, "brass", 0.04, 0.0, 0.18, 2200.0, 0.06, -0.6, -3.0)
	tone(t, dur, midi, amp * 0.7, "brass", 0.05, 0.0, 0.2, 1500.0, 0.05, -0.5, 4.0)


func brass_chord(t: float, dur: float, chord: Array, amp := 0.09) -> void:
	for m in chord:
		brass(t, dur, m, amp)


func bass(t: float, dur: float, midi: float, amp := 0.2) -> void:
	tone(t, dur, midi, amp, "harp", 0.01, 0.0, 0.4, 500.0)


# --- Drums and noise ------------------------------------------------------------

func timpani(t: float, midi: float, amp := 0.4, tau := 0.6) -> void:
	tone(t, tau * 3.0, midi, amp, "sine", 0.002, tau, 0.1, 0.0, 0.0, 1.2)
	tone(t, tau * 2.0, midi + 7.0, amp * 0.25, "sine", 0.002, tau * 0.5, 0.1)
	noise(t, 0.08, amp * 0.5, 0.025, 900.0)


## Noise burst: `tau` decay, low-passed at `cutoff`, or high-passed when `high`.
func noise(t: float, dur: float, amp: float, tau: float, cutoff := 0.0, high := false) -> void:
	var start := int(t * RATE)
	var total := int(dur * RATE)
	var decay := exp(-1.0 / (tau * RATE)) if tau > 0.0 else 1.0
	var level := 1.0
	var a := 1.0 - exp(-TAU * cutoff / RATE) if cutoff > 0.0 else 1.0
	var y := 0.0
	for i in total:
		var n := start + i
		if n < 0:
			continue
		if n >= buf.size():
			break
		var x := rng.randf() * 2.0 - 1.0
		y += a * (x - y)
		var out := (x - y) if high else y
		buf[n] += out * level * amp * minf(1.0, i / 40.0)
		level *= decay


func snare(t: float, amp := 0.22) -> void:
	noise(t, 0.25, amp, 0.07, 1800.0, true)
	tone(t, 0.08, 52.0, amp * 0.6, "sine", 0.001, 0.04, 0.05)


func crash(t: float, amp := 0.3, ring := 3.0) -> void:
	noise(t, ring, amp, ring * 0.3, 3500.0, true)
	noise(t, ring * 0.6, amp * 0.4, ring * 0.15, 6000.0)


## Hits between t0 and t1 whose rate and loudness ramp from the first values
## to the second ones (a drum roll).
func roll(t0: float, t1: float, rate0: float, rate1: float, amp0: float, amp1: float, kind := "timpani", midi := 43.0) -> void:
	var t := t0
	while t < t1:
		var k := (t - t0) / (t1 - t0)
		var a := lerpf(amp0, amp1, k * k)
		match kind:
			"timpani":
				timpani(t, midi, a, 0.22)
			"snare":
				snare(t, a)
		t += 1.0 / lerpf(rate0, rate1, k)


## A reversed cymbal: high noise that swells from nothing and stops at t1.
func swell(t0: float, t1: float, amp := 0.2) -> void:
	var start := int(t0 * RATE)
	var total := int((t1 - t0) * RATE)
	var y := 0.0
	var a := 1.0 - exp(-TAU * 2500.0 / RATE)
	for i in total:
		var n := start + i
		if n >= buf.size():
			break
		var x := rng.randf() * 2.0 - 1.0
		y += a * (x - y)
		var k := float(i) / total
		buf[n] += (x - y * 0.7) * amp * k * k * k


## Band-passed noise sweeping from f0 to f1 Hz, swelling in and fading out.
func whoosh(t: float, dur: float, amp: float, f0: float, f1: float) -> void:
	var start := int(t * RATE)
	var total := int(dur * RATE)
	var low := 0.0
	var band := 0.0
	for i in total:
		var n := start + i
		if n >= buf.size():
			break
		var k := float(i) / total
		var f := 2.0 * sin(PI * lerpf(f0, f1, k) / RATE)
		var x := rng.randf() * 2.0 - 1.0
		var high := x - low - 0.5 * band
		band += f * high
		low += f * band
		buf[n] += band * amp * smoothstep(0.0, 0.4, k) * (1.0 - smoothstep(0.6, 1.0, k)) * 0.5


## A firework: a soft thump, a noisy bang, then sparse crackles.
func firework(t: float, amp := 0.3) -> void:
	tone(t, 0.4, 33.0, amp * 0.8, "sine", 0.002, 0.15, 0.1, 0.0, 0.0, 5.0)
	noise(t, 0.6, amp, 0.12, 1200.0)
	for i in 26:
		var c := t + 0.15 + rng.randf() * 0.9
		noise(c, 0.015, amp * rng.randf_range(0.15, 0.4), 0.004, 5000.0, true)


## Diatonic glissando of `count` harp notes from `from_midi` in `scale`.
func glissando(t0: float, t1: float, from_index: int, count: int, scale: Array, root: int, amp := 0.14, down := false) -> void:
	for i in count:
		var step := from_index + (-i if down else i)
		var octave := floori(float(step) / scale.size())
		var m: int = root + octave * 12 + scale[posmod(step, scale.size())]
		harp(lerpf(t0, t1, float(i) / count), m, amp, 0.6)


# --- Output ---------------------------------------------------------------------------

func reverb(wet := 0.22, room := 0.82) -> void:
	var combs := [1116, 1188, 1277, 1356]
	var dry := buf.duplicate()
	var out := PackedFloat32Array()
	out.resize(buf.size())
	for d0 in combs:
		var d: int = d0 / 2
		var line := PackedFloat32Array()
		line.resize(d)
		var idx := 0
		var damp := 0.0
		for n in buf.size():
			var y := line[idx]
			damp = y * 0.65 + damp * 0.35
			line[idx] = dry[n] + damp * room
			out[n] += y
			idx = (idx + 1) % d
	for d0 in [556, 225]:
		var d: int = d0 / 2
		var line := PackedFloat32Array()
		line.resize(d)
		var idx := 0
		for n in out.size():
			var b := line[idx]
			var x := out[n]
			line[idx] = x + b * 0.5
			out[n] = b - x * 0.5
			idx = (idx + 1) % d
	for n in buf.size():
		buf[n] = dry[n] + out[n] * wet * 0.25


func to_stream(peak := 0.85) -> AudioStreamWAV:
	var top := 0.0001
	for x in buf:
		top = maxf(top, absf(x))
	var gain := peak / top
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for n in buf.size():
		var x := buf[n] * gain
		x = x / (1.0 + absf(x) * 0.15) # gentle limiter
		data.encode_s16(n * 2, clampi(int(x * 32767.0), -32768, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream
