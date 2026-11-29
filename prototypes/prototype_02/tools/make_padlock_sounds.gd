extends SceneTree
## Synthesises the shop padlock's sounds (events ui/lock and ui/unlock) as a
## small brass padlock with a steel shackle, timed to its animation (Padlock):
##   lock.ogg: the shackle slides into the body, then the latch snaps shut at
##     0.07 s, when the body squashes and the sparks fly: two steel clicks a
##     few milliseconds apart over the brass body's knock.
##   unlock.ogg: a faint tick as the thumb presses, the latch lets go at
##     0.05 s, and the shackle clacks against its stop at 0.11 s with a short
##     ring of its spring.
## Each click is a burst of noise ringing a few inharmonic metal partials, as
## a struck piece of metal does. Seeded, so a new run rewrites identical files,
## into default/sfx/ui/ and custom/sfx/ui/. Needs oggenc (see
## tools/make_map_ambience.gd).
##   godot --path . --headless --script res://tools/make_padlock_sounds.gd
##   godot --path . --headless --import

const RATE := 44100
const SECONDS := 0.4
## Ratios of a small steel part's partials (inharmonic, like a struck bar).
const STEEL := [1.0, 1.53, 2.31, 2.94, 4.12]
## The hollow brass body's lower, duller modes.
const BRASS := [1.0, 2.17, 3.62]

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 2911
	_save("lock", _lock())
	_save("unlock", _unlock())
	print("Padlock sounds written to default/sfx/ui/ and custom/sfx/ui/")
	quit()


func _lock() -> PackedFloat32Array:
	var out := _silence()
	_scrape(out, 0.012, 0.068, 0.10)
	_click(out, 0.070, 1.0, 2350.0, 0.035)
	_click(out, 0.0745, 0.55, 3150.0, 0.025)
	_knock(out, 0.070, 0.55, 410.0, 0.045)
	_reflect(out)
	return out


func _unlock() -> PackedFloat32Array:
	var out := _silence()
	_click(out, 0.002, 0.16, 3800.0, 0.012)
	_click(out, 0.050, 0.38, 2900.0, 0.018)
	_click(out, 0.110, 0.85, 2050.0, 0.04)
	_knock(out, 0.110, 0.32, 470.0, 0.035)
	_spring(out, 0.052, 0.09, 1720.0, 0.16)
	_reflect(out)
	return out


func _silence() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(SECONDS * RATE))
	return out


## A struck steel part: a sharp noise tick that rings STEEL partials of `base` Hz.
func _click(out: PackedFloat32Array, at: float, amp: float, base: float, decay: float) -> void:
	var start := int(at * RATE)
	var partials := []
	for k in STEEL.size():
		var f: float = base * STEEL[k] * _rng.randf_range(0.98, 1.02)
		if f < RATE * 0.45:
			partials.append([f, _rng.randf() * TAU, amp / (1.0 + k * 0.6), decay / (1.0 + k * 0.45)])
	var last := 0.0
	for i in range(start, mini(out.size(), start + int(decay * 8.0 * RATE))):
		var t := float(i - start) / RATE
		var attack := minf(t / 0.0003, 1.0)
		# The tick: high-passed noise of a millisecond or two.
		var noise := _rng.randf() * 2.0 - 1.0
		var tick := (noise - last) * 0.5 * exp(-t / 0.0012)
		last = noise
		var ring := 0.0
		for p in partials:
			ring += p[2] * exp(-t / p[3]) * sin(TAU * p[0] * t + p[1])
		out[i] += attack * (ring * 0.6 + tick * amp * 0.9)


## The brass body's short, dull knock.
func _knock(out: PackedFloat32Array, at: float, amp: float, base: float, decay: float) -> void:
	var start := int(at * RATE)
	for i in range(start, mini(out.size(), start + int(decay * 6.0 * RATE))):
		var t := float(i - start) / RATE
		var attack := minf(t / 0.0008, 1.0)
		var v := 0.0
		for k in BRASS.size():
			v += sin(TAU * base * BRASS[k] * t) * exp(-t / (decay / (1.0 + k))) / (1.0 + k)
		out[i] += attack * amp * v


## The shackle sliding into its holes: faint grainy metal friction, rising.
func _scrape(out: PackedFloat32Array, from: float, to: float, amp: float) -> void:
	var band := 0.0
	var low := 0.0
	var f := 2.0 * sin(PI * 3600.0 / RATE)
	var grain := 0.0
	for i in range(int(from * RATE), int(to * RATE)):
		var k := (float(i) / RATE - from) / (to - from)
		if _rng.randf() < 0.004:
			grain = 1.0 # a burr catching
		grain *= 0.996
		var x := _rng.randf() * 2.0 - 1.0
		var high := x - low - 0.35 * band
		band += f * high
		low += f * band
		out[i] += band * amp * smoothstep(0.0, 1.0, k) * (0.45 + grain)


## The shackle's spring: a faint, slightly wavering metallic ring.
func _spring(out: PackedFloat32Array, at: float, amp: float, base: float, decay: float) -> void:
	var start := int(at * RATE)
	var phase := 0.0
	for i in range(start, mini(out.size(), start + int(decay * 5.0 * RATE))):
		var t := float(i - start) / RATE
		phase += TAU * base * (1.0 + 0.012 * sin(TAU * 23.0 * t) * exp(-t / 0.05)) / RATE
		var env := minf(t / 0.004, 1.0) * exp(-t / decay)
		out[i] += amp * env * (sin(phase) + 0.4 * sin(phase * 2.71))


## One faint early reflection, as off a nearby table, so the clicks are not dry.
func _reflect(out: PackedFloat32Array) -> void:
	var delay := int(0.009 * RATE)
	for i in range(out.size() - 1, delay - 1, -1):
		out[i] += out[i - delay] * 0.16


func _save(name: String, samples: PackedFloat32Array) -> void:
	var peak := 0.0001
	for v in samples:
		peak = maxf(peak, absf(v))
	var count := samples.size()
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var fade := minf(float(count - i) / (0.02 * RATE), 1.0) # no click at the cut
		data.encode_s16(i * 2, clampi(roundi(samples[i] / peak * 0.9 * fade * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	var wav_path := OS.get_user_data_dir().path_join("padlock_%s.wav" % name)
	wav.save_to_wav(wav_path)
	for folder in ["default", "custom"]:
		var target := ProjectSettings.globalize_path("res://%s/sfx/ui/%s.ogg" % [folder, name])
		var output := []
		var code := OS.execute(_oggenc(), ["-Q", "-q", "6", "-o", target, wav_path], output, true)
		if code != 0:
			push_error("oggenc failed for %s: %s" % [name, "".join(output)])
	DirAccess.remove_absolute(wav_path)


func _oggenc() -> String:
	var candidates: Array[String] = []
	if OS.get_environment("OGGENC") != "":
		candidates.append(OS.get_environment("OGGENC"))
	if OS.get_environment("USERPROFILE") != "":
		candidates.append(OS.get_environment("USERPROFILE").path_join("Tools/oggenc/oggenc2.exe"))
	candidates.append(ProjectSettings.globalize_path("res://../../tools/tuning_fork/vendor/oggenc/oggenc.exe"))
	for candidate in candidates:
		if FileAccess.file_exists(candidate):
			return candidate
	return "oggenc2"
