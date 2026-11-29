class_name JourneyEnding
extends Node2D
## The ending of an island (playtest decision, 29 November 2026): the first time
## the player beats an island's last opponent, that opponent hands over its
## headwear, which becomes the player's portrait in the duel medallion
## (Journey.headwear). It replaces the usual victory screen, grows from island
## to island, and ends on a living image with the map medallion.
## - Forest, the short bow: the archdruid steps out of his medallion, bows and
##   sends his druid hat onto the player's medallion, in place.
## - Town, the full bow: the king does the same with a build-up, a held breath
##   and confetti; the druid hat flies off as the crown lands.
## - School, the guard of honour: the medallion rises to the centre, the
##   fourteen beaten opponents rise from the ground around it, a march, a pillar
##   of light; the archmage throws his hat high, it falls into the light;
##   fireworks and cheering.
## Each plays its own music (duel/ending_<island>, tools/make_ending_music.gd)
## timed to the instant the headwear lands.

const VictoryFx := preload("res://scripts/ui/victory_fx.gd")
const GOLD := Color(1.0, 0.82, 0.25)
const MAGIC := Color(0.72, 0.42, 1.0)
const BOSS := {"forest": "archdruid", "town": "king", "school": "archmage"}
const OLD := {"forest": "wizard", "town": "druid", "school": "crown"}
const NEW := {"forest": "druid", "town": "crown", "school": "archmage"}
const IMPACT := {"forest": 3.1, "town": 6.8, "school": 7.0}
const MAP_AT := {"forest": 4.6, "town": 9.0, "school": 9.5}
const MAP_POS := {"forest": Hud.RESTART_POS, "town": Hud.RESTART_POS, "school": Vector2(640, 630)}
## The bow's beats, in seconds: stepping out, bowing, lifting the headwear,
## raising it, the build-up (sparks, the medallion's call), the flight.
const BOW := {
	"forest": {"out": 0.9, "bow0": 0.9, "bow1": 1.7, "lift0": 1.7, "lift1": 2.05, "rise1": 2.5, "build1": 2.6,
		"fly0": 2.6, "nod0": 3.9, "nod1": 4.7, "shake": 1.5, "grow": 1.25},
	"town": {"out": 1.3, "bow0": 1.3, "bow1": 2.5, "lift0": 2.8, "lift1": 3.4, "rise1": 5.4, "build1": 5.8,
		"fly0": 6.2, "nod0": 7.8, "nod1": 8.8, "shake": 3.0, "grow": 1.45},
}
const SPARKS := {"forest": Color("c6ff8a"), "town": Color(1.0, 0.88, 0.5), "school": GOLD}
const BOW_STAGE := Vector2(640, 250)
const BOW_SIZE := 88.0
const BOW_SKY := Vector2(640, 130)

var game: Node2D
var island := ""
var t := -1.0
var victory_fx := VictoryFx.new()
var parts: Array = []
var fired := {}
var rng := RandomNumberGenerator.new()
var _clock := 0.0


func active() -> bool:
	return island != ""


## Starts island `kind`'s ending ("forest", "town" or "school") on the game-over screen.
func play(kind: String) -> void:
	stop()
	island = kind
	t = 0.0
	rng.seed = 7
	game.hud.ending_active = true
	Sfx.play("duel/ending_%s" % kind)


func stop() -> void:
	if island != "":
		Sfx.stop("duel/ending_%s" % island)
	island = ""
	t = -1.0
	parts.clear()
	fired.clear()
	victory_fx.clear()
	if game != null:
		game.position = Vector2.ZERO
		game.hud.ending_active = false
		game.hud.map_button_at = Vector2(-1000, -1000)
	queue_redraw()


func _process(dt: float) -> void:
	_clock += dt
	if not active():
		return
	var before := t
	t += dt
	_events(before)
	_advance_parts(dt)
	victory_fx.advance(dt)
	game.position = Vector2(sin(_clock * 61.0), cos(_clock * 47.0)) * _shake_amount()
	queue_redraw()


func _draw() -> void:
	if not active():
		return
	if island == "school":
		_draw_guard()
	else:
		_draw_bow()
	_draw_map_button()


# --- Timeline ----------------------------------------------------------------------------

func _at(when: float, before: float) -> bool:
	return before < when and t >= when


func _ramp(a: float, b: float) -> float:
	if b <= a:
		return 1.0 if t >= b else 0.0
	return clampf((t - a) / (b - a), 0.0, 1.0)


func _b(key: String) -> float:
	return BOW[island][key]


func _events(before: float) -> void:
	var impact: float = IMPACT[island]
	if _at(impact, before):
		_impact_fx()
	if _at(MAP_AT[island], before):
		game.hud.map_button_at = MAP_POS[island]
	if island == "school":
		if _at(6.6, before):
			_throw_old(_guard_medallion()[0], _guard_medallion()[1])
		if t > 3.6 and t < 6.0:
			_spiral_in(_guard_hat_pos(), lerpf(0.5, 4.0, (t - 3.6) / 2.4), GOLD)
		if t > 6.0 and t < 7.0:
			_trail(_guard_hat_pos())
		for i in 14:
			if _at(1.4 + i * 0.09, before):
				_burst(_guard_place(i) + Vector2(0, 0.9 * GUARD_FIGURE), 8, GOLD, 120.0, "dot")
		if _at(2.7, before):
			_burst(GUARD_TOP + Vector2(0, 0.9 * GUARD_ARCHMAGE), 14, GOLD, 160.0, "dot")
		for i in FIREWORKS.size():
			var f: Array = FIREWORKS[i]
			if _at(f[0], before):
				_firework(f[1], VictoryFx.COLORS[i % VictoryFx.COLORS.size()])
		return
	if t > _b("lift1") and t < _b("build1"):
		var k := _ramp(_b("lift1"), _b("build1"))
		_spiral_in(_bow_hat_pos(), lerpf(1.0, 6.0, k) * (0.5 if island == "forest" else 1.0), SPARKS[island])
	if t > _b("fly0") and t < impact:
		_trail(_bow_hat_pos())
	if _at(impact - 0.25, before):
		_throw_old(_medallion_center(), Hud.MEDALLION_RADIUS)


## The board trembles during the build-up, jolts at the impact, then settles
## smoothly to rest within SHAKE_SETTLE seconds and stays still.
const SHAKE_SETTLE := 1.2


func _shake_amount() -> float:
	var impact: float = IMPACT[island]
	if t >= impact:
		var settle := 1.0 - _ramp(impact, impact + SHAKE_SETTLE)
		return (6.0 if island == "forest" else 9.0) * exp(-(t - impact) * 4.0) * settle * settle
	return 2.5 * _ramp(4.0, 6.0) if island == "school" else _b("shake") * _ramp(_b("lift1"), _b("build1"))


# --- Particles ---------------------------------------------------------------------------

func _impact_fx() -> void:
	var at: Vector2 = _guard_medallion()[0] if island == "school" else _medallion_center()
	fired["flash"] = t
	for k in 3:
		parts.append({"kind": "ring", "p": at, "age": -k * 0.08, "life": 0.8, "size": 300.0 if island == "forest" else 460.0,
			"col": [GOLD, SPARKS[island], Color.WHITE][k]})
	_burst(at, 28 if island == "forest" else 44, GOLD, 420.0, "spark")
	_burst(at, 22, Color(1, 0.95, 0.7), 220.0, "star")
	if island != "forest":
		victory_fx.start(at)


func _burst(at: Vector2, n: int, col: Color, speed: float, kind: String) -> void:
	for i in n:
		var dir := Vector2.from_angle(TAU * i / n + rng.randf_range(-0.1, 0.1))
		parts.append({"kind": kind, "p": at + dir * 20.0, "v": dir * speed * rng.randf_range(0.4, 1.0), "age": 0.0,
			"life": rng.randf_range(0.5, 1.1), "size": rng.randf_range(4.0, 10.0), "col": col, "drag": 2.0, "grav": 60.0})


## Sparks that spiral into `c`, `rate` per frame on average.
func _spiral_in(c: Vector2, rate: float, col: Color) -> void:
	var n := int(rate) + (1 if rng.randf() < fmod(rate, 1.0) else 0)
	for i in n:
		parts.append({"kind": "spiral", "c": c, "ang": rng.randf() * TAU, "rad": rng.randf_range(220, 330), "age": 0.0,
			"life": 2.0, "size": rng.randf_range(3.0, 7.0), "col": col})


func _trail(p: Vector2) -> void:
	for i in 3:
		parts.append({"kind": "star", "p": p + Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 10)),
			"v": Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30)), "age": 0.0, "life": 0.6,
			"size": rng.randf_range(4.0, 9.0), "col": GOLD})


## The player's previous headwear pops off the medallion and tumbles away.
func _throw_old(c: Vector2, r: float) -> void:
	var place := Icons.headwear_in_medallion(OLD[island], c, r)
	parts.append({"kind": "old", "p": place[0], "v": Vector2(190, -460), "age": 0.0, "life": 2.0, "size": place[1],
		"col": Color.WHITE, "grav": 1100.0})
	_burst(place[0], 10, Color(0.55, 0.7, 1.0), 180.0, "dot")


func _firework(at: Vector2, col: Color) -> void:
	for i in 48:
		var dir := Vector2.from_angle(TAU * i / 48.0 + rng.randf_range(-0.05, 0.05))
		parts.append({"kind": "spark", "p": at, "v": dir * rng.randf_range(160, 300), "age": 0.0,
			"life": rng.randf_range(1.0, 1.6), "size": rng.randf_range(6.0, 12.0), "col": col, "drag": 1.6, "grav": 90.0})
	for i in 14:
		parts.append({"kind": "star", "p": at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(40, 120),
			"v": Vector2(0, 30), "age": -rng.randf_range(0.3, 0.9), "life": 0.5, "size": rng.randf_range(3.0, 6.0),
			"col": col.lightened(0.5)})


func _advance_parts(dt: float) -> void:
	for p in parts:
		p.age += dt
		if p.age < 0.0:
			continue
		if p.kind == "spiral":
			p.rad -= dt * (120.0 + 500.0 * p.age)
			p.ang += dt * (2.5 + 900.0 / maxf(p.rad, 20.0))
			if p.rad < 10.0:
				p.age = p.life
		elif p.has("v"):
			p.v *= exp(-p.get("drag", 0.0) * dt)
			p.v.y += p.get("grav", 0.0) * dt
			p.p += p.v * dt
	parts = parts.filter(func(p): return p.age < p.life)


func _draw_parts() -> void:
	for p in parts:
		if p.age < 0.0:
			continue
		var k: float = p.age / p.life
		var fade := 1.0 - smoothstep(0.55, 1.0, k)
		var col: Color = p.col
		match p.kind:
			"spark":
				var tail: Vector2 = p.v.normalized() * p.size * fade * 1.6
				Shapes.line(self, p.p - tail, p.p, Color(col, fade * 0.9), 2.4, true)
				Shapes.circle(self, p.p, 2.2 * fade, Color(1, 1, 0.9, fade))
			"star":
				var tw := sin(PI * k)
				Icons.star(self, p.p, p.size * tw, Color(col, tw))
			"dot":
				Shapes.circle(self, p.p, p.size * 0.6 * (1.0 - k), Color(col, fade))
			"spiral":
				var q: Vector2 = p.c + Vector2.from_angle(p.ang) * p.rad
				var back: Vector2 = p.c + Vector2.from_angle(p.ang - 0.07) * (p.rad + 5.0)
				Shapes.line(self, back, q, Color(col, 0.7), 2.0, true)
				Icons.star(self, q, p.size, Color(col.lightened(0.4), 0.9))
			"ring":
				var r: float = lerpf(30.0, p.size, 1.0 - pow(1.0 - k, 3.0))
				Shapes.arc(self, p.p, r, 0, TAU, 64, Color(col, (1.0 - k) * 0.8), 10.0 * (1.0 - k) + 1.0, true)
			"old":
				_headwear(OLD[island], p.p, p.size, p.age * 9.0)


# --- Drawing helpers ------------------------------------------------------------------------

static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


static func _back(x: float) -> float:
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


## An elastic pop that settles on 1: 1 + amount at the start.
static func _pop(since: float, amount := 0.45) -> float:
	if since < 0.0:
		return 1.0
	return 1.0 + amount * exp(-6.0 * since) * cos(14.0 * since)


func _medallion_center() -> Vector2:
	return Hud.medallion_centers[0]


func _enemy_center() -> Vector2:
	return Hud.medallion_centers[1]


func _veil(alpha: float, col := Color(0.03, 0.02, 0.06)) -> void:
	if alpha > 0.0:
		draw_rect(Hud.TABLE_RECT, Color(col, alpha))


func _headwear(kind: String, p: Vector2, scale: float, rot := 0.0) -> void:
	Shapes.set_transform(self, p, rot)
	Icons.headwear(self, kind, Vector2.ZERO, scale, Time.get_ticks_msec() / 1000.0)
	Shapes.set_transform(self, Vector2.ZERO)


## The player's medallion drawn above the veil, lit, wearing `kind` ("" for
## nothing), with a gold halo of strength `glow`.
func _medallion(c: Vector2, r: float, kind: String, glow := 0.0) -> void:
	for k in 5:
		Shapes.circle(self, c, r * (1.12 + k * 0.14), Color(GOLD, 0.07 * glow))
	Shapes.circle(self, c, r, Color(0.1, 0.075, 0.07))
	Shapes.circle(self, c, r - 3, Color(Icons.team_color(0), 0.16))
	Shapes.arc(self, c, r, 0, TAU, 48, Icons.team_color(0), 3.0 * r / Hud.MEDALLION_RADIUS, true)
	Shapes.arc(self, c, r + 4, 0, TAU, 48, GOLD, 1.5 * r / Hud.MEDALLION_RADIUS, true)
	if kind != "":
		var place := Icons.headwear_in_medallion(kind, c, r)
		_headwear(kind, place[0], place[1])


## The boss's medallion, emptied once it has stepped out of it.
func _empty_enemy_medallion() -> void:
	var c := _enemy_center()
	Shapes.circle(self, c, Hud.MEDALLION_RADIUS - 1, Color(0.1, 0.075, 0.07))
	Shapes.circle(self, c, Hud.MEDALLION_RADIUS - 3, Color(Icons.team_color(1), 0.16))


## Sun rays round c, turning slowly.
func _rays(c: Vector2, r_in: float, r_out: float, alpha: float, n := 14) -> void:
	if alpha <= 0.0:
		return
	var rot := _clock * 0.15
	for i in n:
		var a := rot + TAU * i / n
		var w := PI / n * 0.32
		Shapes.polygon(self, PackedVector2Array([c + Vector2.from_angle(a - w * 0.4) * r_in, c + Vector2.from_angle(a + w * 0.4) * r_in,
			c + Vector2.from_angle(a + w) * r_out, c + Vector2.from_angle(a - w) * r_out]), Color(GOLD, alpha))


func _flash() -> void:
	if fired.has("flash"):
		var a := (0.6 if island == "forest" else 0.85) * exp(-(t - float(fired.flash)) * 6.0)
		if a > 0.01:
			draw_rect(Hud.TABLE_RECT, Color(1, 0.97, 0.88, a))


## A figure drawn full length at p (feet at p + 0.9 s down), leaning by `lean`
## round its feet, with or without the headwear it hands over.
func _figure(id: String, p: Vector2, s: float, lean := 0.0, bare := false, grow := 1.0) -> void:
	var feet := p + Vector2(0, 0.9 * s)
	Shapes.set_transform(self, feet, lean, Vector2(1.0 + (1.0 - minf(grow, 1.0)) * 0.3, grow))
	if bare:
		OpponentArt.draw_bare(self, id, Vector2(0, -0.9 * s), s, _clock)
	else:
		OpponentArt.draw(self, id, Vector2(0, -0.9 * s), s, _clock)
	Shapes.set_transform(self, Vector2.ZERO)


func _draw_map_button() -> void:
	var at: Vector2 = game.hud.map_button_at
	if at.x < 0.0:
		return
	var since := t - float(MAP_AT[island])
	var r := Hud.END_BUTTON_RADIUS * (1.0 - exp(-9.0 * since) * cos(13.0 * since))
	var hot := at.distance_to(get_global_mouse_position()) < Hud.END_BUTTON_RADIUS
	if r > 1.0:
		Icons.island_medallion(self, at, r * (Hud.ABANDON_HOVER_SCALE if hot else 1.0), _clock, hot)


# --- Forest and town: the bow ------------------------------------------------------------------

func _bow_boss() -> Array:
	var k := _ease(_ramp(0.0, _b("out")))
	var a := _enemy_center()
	var ctrl := Vector2(360, 110)
	var pos := a.lerp(ctrl, k).lerp(ctrl.lerp(BOW_STAGE, k), k)
	var s := lerpf(14.0, BOW_SIZE, k)
	var impact: float = IMPACT[island]
	if t > impact:
		pos.y -= absf(sin((t - impact) * 7.0)) * 10.0 * exp(-(t - impact) * 1.2) + sin(_clock * 2.4) * 2.0
	return [pos, s]


func _bow_lean() -> float:
	return -0.32 * sin(PI * _ramp(_b("bow0"), _b("bow1"))) - 0.12 * sin(PI * _ramp(_b("nod0"), _b("nod1")))


func _bow_landing() -> Array:
	return Icons.headwear_in_medallion(NEW[island], _medallion_center(), Hud.MEDALLION_RADIUS)


func _bow_hat_pos() -> Vector2:
	var boss := _bow_boss()
	var head: Array = OpponentArt.headwear_place(BOSS[island], boss[0], boss[1])
	var lifted: Vector2 = head[0] + Vector2(0, -55) * _ease(_ramp(_b("lift0"), _b("lift1")))
	var up := lifted.lerp(BOW_SKY, _ease(_ramp(_b("lift1"), _b("rise1"))))
	if t < _b("fly0"):
		var wobble := _ramp(_b("lift1"), _b("lift1") + 0.6) * (1.0 - _ramp(_b("build1"), _b("build1") + 0.1))
		return up + Vector2(sin(_clock * 3.0) * 6.0, cos(_clock * 2.3) * 4.0) * wobble
	var k := pow(_ramp(_b("fly0"), IMPACT[island]), 1.6)
	var land: Vector2 = _bow_landing()[0]
	var ctrl := Vector2(380, 40)
	return BOW_SKY.lerp(ctrl, k).lerp(ctrl.lerp(land, k), k)


func _draw_bow() -> void:
	var impact: float = IMPACT[island]
	var kind: String = NEW[island]
	_empty_enemy_medallion()
	_veil(0.84 * _ease(_ramp(0.0, 0.6)))
	var med := _medallion_center()
	# The medallion answers the call: a gold ring beating faster and faster.
	var call := _ramp(_b("lift1"), _b("build1")) * (1.0 - _ramp(_b("build1"), _b("build1") + 0.1))
	if call > 0.0:
		var beat := fmod(_clock * lerpf(1.2, 4.0, call), 1.0)
		Shapes.arc(self, med, 44 + beat * 30, 0, TAU, 48, Color(GOLD, (1.0 - beat) * 0.8 * call), 3.0, true)
	_rays(med, 50, 190, 0.05 * _ramp(impact, impact + 1.0))
	var worn: String = OLD[island]
	if t >= impact - 0.25:
		worn = ""
	if t >= impact:
		worn = kind
	var glow := _ramp(_b("lift1"), _b("build1")) * 0.6 + (0.6 + 0.2 * sin(_clock * 2.0)) * _ramp(impact, impact + 0.4)
	_medallion(med, Hud.MEDALLION_RADIUS * _pop(t - impact), worn, glow)
	var boss := _bow_boss()
	var attached := t < _b("lift0")
	_figure(BOSS[island], boss[0], boss[1], _bow_lean(), not attached)
	if not attached and t < impact:
		var head: Array = OpponentArt.headwear_place(BOSS[island], boss[0], boss[1])
		var big: float = head[1] * _b("grow")
		var scale: float = lerpf(head[1], big, _ease(_ramp(_b("lift1"), _b("rise1"))))
		var rot := sin(_clock * 3.0) * 0.12 * _ramp(_b("lift1"), _b("lift1") + 0.6)
		if t >= _b("fly0"):
			var k := _ramp(_b("fly0"), impact)
			scale = lerpf(big, _bow_landing()[1], k)
			rot = -TAU * 2.0 * (1.0 - pow(k, 0.6))
		var hp := _bow_hat_pos()
		var aura := _ramp(_b("lift1"), _b("build1")) * (1.0 - _ramp(_b("fly0"), _b("fly0") + 0.2))
		for k in 4:
			Shapes.circle(self, hp, scale * (1.4 + k * 0.35 + sin(_clock * lerpf(2.0, 9.0, aura)) * 0.06), Color(SPARKS[island], 0.08 * aura))
		_headwear(kind, hp, scale, rot)
		if t > _b("build1") and t < _b("fly0"):
			var tw := sin(PI * _ramp(_b("build1"), _b("fly0")))
			Icons.star(self, hp + Vector2(scale * 0.5, -scale * 0.9), 34 * tw, Color(1, 1, 0.9, tw))
	_draw_parts()
	victory_fx.draw(self)
	_flash()


# --- School: the guard of honour ----------------------------------------------------------------

const GUARD_STAGE := Vector2(640, 470)
const GUARD_ARC := Vector2(640, 560)
const GUARD_RADII := Vector2(500, 375)
const GUARD_FIGURE := 29.0
const GUARD_TOP := Vector2(640, 175)
const GUARD_ARCHMAGE := 40.0
const FIREWORKS := [[7.0, Vector2(400, 160)], [7.5, Vector2(880, 120)], [8.0, Vector2(300, 250)],
	[8.6, Vector2(1000, 230)], [9.3, Vector2(640, 90)], [10.1, Vector2(480, 140)], [10.9, Vector2(820, 170)]]


func _guard_medallion() -> Array:
	var k := _ease(_ramp(0.3, 1.4))
	var pos := _medallion_center().lerp(GUARD_STAGE, k) + Vector2(0, -sin(PI * k) * 70.0)
	return [pos, lerpf(Hud.MEDALLION_RADIUS, 66.0, k) * _pop(t - 7.0, 0.4)]


func _guard_place(i: int) -> Vector2:
	var deg := 196.0 + i * 9.5 if i < 7 else 284.0 + (i - 7) * 9.5
	var a := deg_to_rad(deg)
	return GUARD_ARC + Vector2(cos(a) * GUARD_RADII.x, sin(a) * GUARD_RADII.y)


func _guard_hop(i: int) -> float:
	if t > 3.0 and t < 6.0:
		return absf(sin((t - 3.0) * PI * 2.0)) * lerpf(2.0, 8.0, _ramp(3.0, 6.0))
	if t > 7.0:
		return absf(sin((t - 7.0) * 9.0 + i * 0.6)) * lerpf(20.0, 4.0, _ramp(7.0, 9.5))
	return 0.0


func _guard_landing() -> Array:
	return Icons.headwear_in_medallion("archmage", GUARD_STAGE, 66.0)


func _guard_hat_pos() -> Vector2:
	var head: Array = OpponentArt.headwear_place("archmage", GUARD_TOP, GUARD_ARCHMAGE)
	if t < 6.0:
		var up: Vector2 = head[0] + Vector2(0, -40) * _ease(_ramp(3.0, 3.6))
		return up.lerp(Vector2(640, 70), _ease(_ramp(3.6, 6.0)))
	if t < 6.4:
		return Vector2(640, 70).lerp(Vector2(640, -140), _ease(_ramp(6.0, 6.4)))
	return Vector2(640, -140).lerp(_guard_landing()[0], pow(_ramp(6.4, 7.0), 2.0))


func _draw_guard() -> void:
	_empty_enemy_medallion()
	_veil(0.9 * _ease(_ramp(0.0, 0.6)), Color(0.06, 0.03, 0.02))
	# Spotlights sweeping, then a pillar of light on the player.
	var sweep := _ramp(3.0, 3.6)
	if sweep > 0.0:
		for side in [-1.0, 1.0]:
			var src := Vector2(640 + side * 700, -40)
			var aim := GUARD_STAGE + Vector2(sin(_clock * 1.3 * side) * 220.0 * (1.0 - _ramp(5.5, 6.5)), 0)
			var dir := (aim - src).normalized()
			var n := dir.orthogonal()
			var far := src + dir * 900.0
			Shapes.polygon(self, PackedVector2Array([src, far + n * 90.0, far - n * 90.0]), Color(1, 0.92, 0.7, 0.06 * sweep))
	var pillar := _ramp(4.5, 6.0) * (1.0 - _ramp(8.0, 9.5) * 0.6)
	if pillar > 0.0:
		for k in 3:
			var w_top := 60.0 + k * 30.0
			var w_bottom := 80.0 + k * 40.0
			Shapes.polygon(self, PackedVector2Array([Vector2(640 - w_top, -40), Vector2(640 + w_top, -40),
				Vector2(640 + w_bottom, GUARD_STAGE.y + 70), Vector2(640 - w_bottom, GUARD_STAGE.y + 70)]), Color(1, 0.9, 0.6, 0.06 * pillar))
	# The guard of honour, rising from the ground in journey order.
	for i in 14:
		var grow := _back(_ramp(1.4 + i * 0.09, 1.65 + i * 0.09))
		if grow > 0.0:
			var p := _guard_place(i)
			Shapes.ellipse(self, p + Vector2(0, 0.9 * GUARD_FIGURE), GUARD_FIGURE * 0.55, GUARD_FIGURE * 0.12, Color(0, 0, 0, 0.35))
			_figure(OpponentDB.get_opponent(i).id, p + Vector2(0, -_guard_hop(i)), GUARD_FIGURE, 0.0, false, grow)
	var arch := _back(_ramp(2.7, 3.0))
	if arch > 0.0:
		Shapes.ellipse(self, GUARD_TOP + Vector2(0, 0.9 * GUARD_ARCHMAGE), GUARD_ARCHMAGE * 0.55, GUARD_ARCHMAGE * 0.12, Color(0, 0, 0, 0.35))
		_figure("archmage", GUARD_TOP + Vector2(0, -_guard_hop(15) * 0.5), GUARD_ARCHMAGE, 0.0, t >= 3.0, arch)
	# The medallion at the centre of the stage.
	var m := _guard_medallion()
	_rays(m[0], 76, 260, 0.05 * _ramp(7.0, 8.0))
	var worn := "crown" if t < 6.6 else ("" if t < 7.0 else "archmage")
	_medallion(m[0], m[1], worn, 0.3 * _ramp(0.3, 1.4) + 0.4 * pillar + 0.3 * _ramp(7.0, 7.4))
	# The hat: lifted, raised high, thrown, falling into the light.
	if t >= 3.0 and t < 7.0:
		var head: Array = OpponentArt.headwear_place("archmage", GUARD_TOP, GUARD_ARCHMAGE)
		var scale := lerpf(head[1], 40.0, _ease(_ramp(3.0, 4.0)))
		var rot := 0.0
		if t >= 6.4:
			scale = lerpf(40.0, _guard_landing()[1], _ramp(6.4, 7.0))
			rot = TAU * 2.0 * (1.0 - _ramp(6.4, 7.0))
		elif t >= 6.0:
			rot = TAU * _ramp(6.0, 6.4)
		var aura := _ramp(3.6, 6.0)
		for k in 3:
			Shapes.circle(self, _guard_hat_pos(), scale * (1.5 + k * 0.4), Color(GOLD, 0.07 * aura))
		_headwear("archmage", _guard_hat_pos(), scale, rot)
	_draw_parts()
	victory_fx.draw(self)
	_flash()
