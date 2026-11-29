extends RefCounted
## The island endings' music (JourneyEnding, baked by tools/make_ending_music.gd
## into the sound events duel/ending_forest, duel/ending_town and
## duel/ending_school), written for their timelines: each builds up to the
## instant the headwear lands, then plays a short fanfare and rings out.

const Synth := preload("res://tools/ending_synth.gd")
const MAJOR := [0, 2, 4, 5, 7, 9, 11]
## Seconds rendered per cue (the reverb's tail included).
const LENGTHS := {"forest": 8.0, "town": 12.5, "school": 13.0}


## Renders the cue of an island's ending ("forest", "town", "school") into a
## stream. Safe on a worker thread once warm_up() has run on the main thread.
static func render(kind: String) -> AudioStreamWAV:
	var s := Synth.new(LENGTHS[kind], {"forest": 21, "town": 11, "school": 14}[kind])
	match kind:
		"forest": _short_bow(s)
		"town": _bow(s)
		_: _guard_of_honour(s)
	s.reverb(0.22)
	return s.to_stream()


static func warm_up() -> void:
	for table in ["sine", "harp", "pad", "brass", "reed"]:
		Synth._table(table)


## Forest — the short bow: G major, harp and flute, the hat lands at 3.1 s.
static func _short_bow(s: Synth) -> void:
	s.bell(0.05, 79, 0.08)
	s.pad(0.0, 1.8, [43, 50, 55, 59], 0.05, 0.5)
	var rise := [67, 71, 74, 79]
	for i in rise.size():
		s.harp(0.1 + i * 0.18, rise[i], 0.12)
	s.harp(0.9, 55, 0.14, 1.4)
	s.harp(0.9, 43, 0.12, 1.4)
	s.tone(0.9, 0.7, 74, 0.06, "reed", 0.08, 0.0, 0.3, 2500.0, 0.15)
	s.celesta(1.7, 79)
	s.celesta(1.82, 83)
	s.celesta(1.94, 86)
	s.pad(2.1, 0.5, [50, 57, 62, 66], 0.06, 0.2)
	s.roll(2.1, 2.6, 8.0, 16.0, 0.03, 0.15, "timpani", 38)
	s.swell(2.1, 2.6, 0.12)
	s.whoosh(2.55, 0.6, 0.5, 400.0, 2200.0)
	s.glissando(2.6, 3.05, 0, 12, MAJOR, 67, 0.1)
	s.timpani(3.1, 43, 0.5, 0.8)
	s.crash(3.1, 0.15, 2.0)
	s.pad(3.1, 1.2, [43, 50, 55, 59, 62], 0.06, 0.02)
	s.choir(3.1, 1.2, [55, 59, 62, 67], 0.04, 0.05)
	s.bell(3.1, 79, 0.15)
	s.bell(3.12, 86, 0.09)
	var tune := [[3.5, 74, 0.2], [3.7, 76, 0.2], [3.9, 79, 0.45], [4.4, 78, 0.2], [4.6, 79, 1.3]]
	for n in tune:
		s.tone(n[0], n[2], n[1], 0.09, "reed", 0.03, 0.0, 0.25, 2800.0, 0.12)
	_final_chord(s, 4.6, 43, [43, 50, 55, 59], [79, 83, 86], true)
## Town — the full bow: C major, the hat lands at 6.8 s.
static func _bow(s: Synth) -> void:
	s.bell(0.05, 84, 0.1)
	s.pad(0.0, 2.6, [48, 55, 60, 64], 0.05, 0.9)
	var rise := [60, 64, 67, 72, 76]
	for i in rise.size():
		s.harp(0.2 + i * 0.2, rise[i], 0.12)
	s.harp(1.4, 55, 0.14, 1.5)
	s.harp(1.4, 48, 0.12, 1.5)
	s.strings(1.4, 1.2, 64, 0.05)
	s.celesta(2.8, 79)
	s.celesta(2.95, 84)
	s.celesta(3.1, 88)
	s.pad(2.8, 1.3, [45, 52, 57, 60], 0.06, 0.4)
	s.pad(4.1, 0.9, [41, 48, 53, 57], 0.07, 0.3)
	s.pad(5.0, 0.8, [43, 50, 55, 60], 0.08, 0.2)
	s.roll(3.4, 5.8, 5.0, 20.0, 0.04, 0.36, "timpani", 43)
	var climb := [67, 69, 71, 72, 74, 76, 77, 79]
	for i in climb.size():
		s.strings(3.4 + i * 0.3, 0.34, climb[i], lerpf(0.03, 0.09, i / 7.0), 0.05)
	s.swell(4.6, 5.8, 0.25)
	# Held breath before the flight.
	s.strings(5.8, 0.45, 86, 0.05, 0.05)
	s.celesta(5.85, 98, 0.1)
	s.whoosh(6.15, 0.7, 0.6, 400.0, 2500.0)
	s.glissando(6.2, 6.75, 0, 16, MAJOR, 60, 0.11)
	_landing(s, 6.8, 36, [48, 55, 60, 64, 67], 84)
	var tag := [[7.3, 67, 0.14], [7.45, 72, 0.14], [7.6, 76, 0.3], [7.95, 77, 0.14], [8.1, 76, 0.14], [8.25, 74, 0.3], [8.6, 72, 1.8]]
	for n in tag:
		s.brass(n[0], n[2], n[1], 0.1)
	s.brass_chord(7.9, 0.35, [53, 57, 60], 0.05)
	s.brass_chord(8.25, 0.35, [55, 59, 62], 0.05)
	_final_chord(s, 8.6, 36, [48, 55, 60, 64], [84, 88, 91, 96])


## School — the guard of honour: a C major march, fireworks as the hat lands at 7.0 s.
static func _guard_of_honour(s: Synth) -> void:
	s.whoosh(0.3, 1.1, 0.5, 300.0, 1500.0)
	s.pad(0.3, 2.6, [48, 55, 60, 64], 0.05, 0.7)
	s.roll(1.4, 2.9, 10.0, 14.0, 0.015, 0.05, "snare")
	for i in 14:
		var step := i % 7
		s.pluck(1.4 + i * 0.09, 55 + MAJOR[step] + (12 if i >= 7 else 0), 0.12)
	s.bell(2.7, 79, 0.14)
	for i in 6:
		var beat := 3.0 + i * 0.5
		s.timpani(beat, 36 if i % 2 == 0 else 43, 0.3, 0.35)
	s.roll(3.0, 6.0, 8.0, 24.0, 0.03, 0.22, "snare")
	var motif := [[3.0, 67], [3.17, 67], [3.33, 67], [3.5, 72], [4.0, 69], [4.17, 69], [4.33, 69], [4.5, 74],
		[5.0, 71], [5.17, 71], [5.33, 71], [5.5, 76], [5.65, 77], [5.82, 79]]
	for n in motif:
		var long: bool = n[1] in [72, 74, 76]
		s.brass(n[0], 0.42 if long else 0.12, n[1], 0.09)
	s.pad(3.0, 1.0, [48, 55, 60, 64], 0.05, 0.1)
	s.pad(4.0, 1.0, [41, 48, 53, 57], 0.05, 0.1)
	s.pad(5.0, 1.0, [43, 50, 55, 59], 0.06, 0.1)
	s.swell(5.0, 6.0, 0.22)
	s.whoosh(6.0, 0.45, 0.6, 500.0, 3000.0)
	s.glissando(6.0, 6.35, 0, 12, MAJOR, 60, 0.11)
	s.snare(6.4, 0.12)
	for i in 10:
		s.celesta(6.45 + i * 0.055, 98 - i * 2, 0.07)
	_landing(s, 7.0, 36, [48, 55, 60, 64, 67, 72], 84)
	for at in [7.0, 7.5, 8.0, 8.6, 9.3, 10.1, 10.9]:
		s.firework(at, 0.2)
	var tune := [[7.4, 72, 0.12], [7.53, 76, 0.12], [7.66, 79, 0.12], [7.8, 84, 0.7], [8.7, 81, 0.14], [8.85, 83, 0.14]]
	for n in tune:
		s.brass(n[0], n[2], n[1], 0.1)
	s.brass_chord(8.7, 0.3, [53, 57, 60], 0.05)
	s.brass(9.0, 1.8, 84, 0.1)
	_final_chord(s, 9.0, 36, [48, 55, 60, 64, 67], [84, 88, 91])


## The instant the hat lands: timpani, crash, a brass chord over the pad and a bell.
static func _landing(s: Synth, at: float, drum: int, chord: Array, bell: int) -> void:
	s.timpani(at, drum, 0.7, 0.9)
	s.crash(at, 0.33)
	s.brass_chord(at, 1.0, chord, 0.07)
	s.pad(at, 1.1, chord + [chord[2] + 12], 0.06, 0.02)
	s.bell(at, bell, 0.16)
	s.bell(at + 0.02, bell + 7, 0.1)


static func _final_chord(s: Synth, at: float, drum: int, chord: Array, bells: Array, soft := false) -> void:
	s.timpani(at, drum, 0.35 if soft else 0.55, 0.8)
	s.pad(at, 2.4, chord, 0.06, 0.05, 1.6)
	if not soft:
		s.brass_chord(at, 1.6, chord, 0.05)
	var arp := chord.duplicate()
	arp.append(chord[-1] + 5)
	for i in arp.size():
		s.harp(at + i * 0.05, arp[i] + 12, 0.08, 1.5)
	for i in bells.size():
		s.bell(at + 0.05 + i * 0.4, bells[i], 0.09, 3.0)
