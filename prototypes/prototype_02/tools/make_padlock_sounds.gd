extends SceneTree
## Synthesises the shop padlock's sounds (events ui/lock and ui/unlock) as a
## dry, short snap, timed to its animation (Padlock):
##   lock.ogg: the latch snaps shut at 0.07 s, when the body squashes and the
##     sparks fly.
##   unlock.ogg: a lighter, higher snap at 0.11 s, when the shackle hits its
##     stop.
## Each snap is a tight burst of band-passed noise over a very short steel
## ring (any longer, it sounds like glass) and a small low thump for body.
## Chosen on 29 November 2026 after three rounds of proposals. Seeded, so a new
## run rewrites identical files, into default/sfx/ui/ and custom/sfx/ui/. Needs
## oggenc (see tools/make_map_ambience.gd).
##   godot --path . --headless --script res://tools/make_padlock_sounds.gd
##   godot --path . --headless --import

const RATE := 44100
const SECONDS := 0.3
## Ratios of a small steel part's partials (inharmonic, like a struck bar).
const STEEL := [1.0, 1.53, 2.31, 2.94, 4.12]

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 2912
	_save("lock", _lock())
	_save("unlock", _unlock())
	print("Padlock sounds written to default/sfx/ui/ and custom/sfx/ui/")
	quit()


func _lock() -> PackedFloat32Array:
	var out := _silence()
	_snap(out, 0.070, 1.0, 3500.0, 0.00085)
	_click(out, 0.070, 0.4, 2800.0, 0.006)
	_thud(out, 0.070, 0.45, 220.0, 0.016)
	return out


func _unlock() -> PackedFloat32Array:
	var out := _silence()
	_snap(out, 0.110, 0.8, 4600.0, 0.00065)
	_click(out, 0.110, 0.3, 3700.0, 0.005)
	_thud(out, 0.110, 0.22, 270.0, 0.01)
	return out


func _silence() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(SECONDS * RATE))
	return out


## A tight burst of band-passed noise around `centre` Hz.
func _snap(out: PackedFloat32Array, at: float, amp: float, centre: float, decay: float) -> void:
	var start := int(at * RATE)
	var band := 0.0
	var low := 0.0
	var f := 2.0 * sin(PI * centre / RATE)
	for i in range(start, mini(out.size(), start + int(decay * 10.0 * RATE))):
		var t := float(i - start) / RATE
		var high := _rng.randf() * 2.0 - 1.0 - low - 0.5 * band
		band += f * high
		low += f * band
		out[i] += amp * 2.5 * band * minf(t / 0.0002, 1.0) * exp(-t / decay)


## A struck steel part: a sharp noise tick that rings STEEL partials of `base` Hz.
func _click(out: PackedFloat32Array, at: float, amp: float, base: float, decay: float) -> void:
	var start := int(at * RATE)
	var partials := []
	for k in STEEL.size():
		var f: float = base * STEEL[k] * _rng.randf_range(0.98, 1.02)
		if f < RATE * 0.45:
			partials.append([f, _rng.randf() * TAU, amp / (1.0 + k * 0.6), decay / (1.0 + k * 0.45)])
	var last := 0.0
	for i in range(start, mini(out.size(), start + int(maxf(decay * 8.0, 0.01) * RATE))):
		var t := float(i - start) / RATE
		var attack := minf(t / 0.0003, 1.0)
		var noise := _rng.randf() * 2.0 - 1.0
		var tick := (noise - last) * 0.5 * exp(-t / 0.0012)
		last = noise
		var ring := 0.0
		for p in partials:
			ring += p[2] * exp(-t / p[3]) * sin(TAU * p[0] * t + p[1])
		out[i] += attack * (ring * 0.6 + tick * amp * 0.9)


## A low body thump whose pitch drops as it dies, for weight.
func _thud(out: PackedFloat32Array, at: float, amp: float, base: float, decay: float) -> void:
	var start := int(at * RATE)
	var phase := 0.0
	for i in range(start, mini(out.size(), start + int(decay * 6.0 * RATE))):
		var t := float(i - start) / RATE
		phase += TAU * base * (1.0 + 0.8 * exp(-t / 0.006)) / RATE
		out[i] += amp * minf(t / 0.001, 1.0) * exp(-t / decay) * sin(phase)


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
