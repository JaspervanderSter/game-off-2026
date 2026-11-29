class_name Padlock
## The shop's lock button padlock (chosen 29 November 2026), drawn like a real
## padlock seen from the front: a U shackle whose long leg (right) never leaves
## the body and whose short leg (left) springs out of it, leaving a clear gap.
## Unlocking: a thumb press squashes the body, then the shackle springs
## straight up with a small bounce and the lock fades to a dull, pale brass.
## Locking: the shackle is pushed in, the body squashes with a click of sparks
## and the lock is gold again.
##
## Both animations are baked, frame by frame, into ui/padlock_frames.png
## (tools/make_padlock_frames.gd), so the HUD only switches a sprite's frame:
## nothing is redrawn while they play (Web builds).

const FRAMES_FILE := "res://ui/padlock_frames.png"
const FPS := 60.0
const STEPS := 19 # frames per animation: 0 to 0.3 s
const COLUMNS := 10
const PX := 3.0 # atlas pixels per padlock unit
const SIZE := Vector2i(114, 96) # one frame, in atlas pixels
const ORIGIN := Vector2(57, 66) # the padlock's centre in a frame
## Padlock units to the duel's pixels in the lock button.
const BUTTON_SCALE := 1.2

const LIFT := 7.0 # how far the open shackle stands out of the body
const LEG := 5.5 # half the shackle's width (leg axes)
const BODY := Rect2(-8, -4, 16, 13)
const OPEN_TINT := Color(0.80, 0.72, 0.52)
const SPARK := Color(1, 0.95, 0.7)

static var _texture: CanvasTexture


## The frames, imported with mipmaps and filtered with them at any window size.
static func texture() -> Texture2D:
	if _texture == null:
		_texture = CanvasTexture.new()
		_texture.diffuse_texture = load(FRAMES_FILE)
		_texture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return _texture


## The atlas frame of a padlock `age` seconds after it was locked (`locked`)
## or unlocked; any later age shows the resting pose.
static func frame(locked: bool, age: float) -> int:
	return (STEPS if locked else 0) + clampi(roundi(maxf(age, 0.0) * FPS), 0, STEPS - 1)


static func region(index: int) -> Rect2:
	return Rect2(Vector2(index % COLUMNS * SIZE.x, index / COLUMNS * SIZE.y), Vector2(SIZE))


## Draws every frame: the unlock animation, then the lock animation.
static func build_image() -> Image:
	var width := COLUMNS * SIZE.x
	var height := ceili(STEPS * 2.0 / COLUMNS) * SIZE.y
	var data := PackedByteArray()
	data.resize(width * height * 4)
	data.fill(0)
	for index in STEPS * 2:
		var locked := index >= STEPS
		_draw_frame(data, width, region(index).position, _pose(locked, (index % STEPS) / FPS))
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, data)


static func _pose(locked: bool, age: float) -> Dictionary:
	var lift := 0.0
	var squash := 0.0 # > 0: the body squashes from an impact
	var spark := -1.0 # 0..1: the click's sparks at the seam
	var closed := 1.0 # 1 gold, 0 the open tint
	var flash := 0.0
	if locked:
		var press := clampf(age / 0.07, 0.0, 1.0)
		lift = LIFT * (1.0 - press * press)
		var hit := age - 0.07
		closed = 0.0 if hit < 0.0 else 1.0
		if hit >= 0.0 and hit < 0.22:
			var k := hit / 0.22
			squash = sin(k * TAU) * (1.0 - k) * (1.0 - k)
			spark = k
			flash = 1.0 - k
	else:
		squash = 0.5 * sin(PI * clampf(age / 0.06, 0.0, 1.0)) # thumb press before the spring
		if age >= 0.05:
			var m := clampf((age - 0.05) / 0.2, 0.0, 1.0) - 1.0
			lift = LIFT * (1.0 + 3.2 * m * m * m + 2.2 * m * m) # spring with a bounce
		closed = 1.0 - smoothstep(0.05, 0.2, age)
	var tint := OPEN_TINT.lerp(Icons.GOLD, closed).lerp(Color(1, 0.97, 0.8), flash * 0.6)
	return {"lift": lift, "squash": squash, "spark": spark, "tint": tint}


static func _draw_frame(data: PackedByteArray, width: int, at: Vector2, pose: Dictionary) -> void:
	var lift: float = pose.lift
	var squash: float = pose.squash
	var spark: float = pose.spark
	var tint: Color = pose.tint
	var body_half := Vector2(BODY.size.x * 0.5 * (1.0 + squash * 0.22), BODY.size.y * 0.5 * (1.0 - squash * 0.2))
	var bottom := BODY.end.y
	var top := bottom - body_half.y * 2.0
	var drop := top - BODY.position.y # the shackle rides the squashed body
	var arc := Vector2(0, -6.0 - lift + drop)
	# The short leg ends just under the body's top: the whole lift shows as a gap.
	# The legs reach a unit into the half ring so no seam shows where they meet.
	var short_leg := _span(Vector2(-LEG, arc.y - 1.0), Vector2(-LEG, -3.5 - lift + drop))
	var long_leg := _span(Vector2(LEG, arc.y - 1.0), Vector2(LEG, 3.0 + drop))
	var body_centre := Vector2(0, (top + bottom) * 0.5)
	var band_centre := Vector2(0, top + 2.1)
	var band_half := Vector2(body_half.x, 0.6)
	var hole := Vector2(0, lerpf(top, bottom, 0.42))
	var slot := PackedVector2Array([hole + Vector2(-0.9, 0), hole + Vector2(0.9, 0), hole + Vector2(1.4, 4.2), hole + Vector2(-1.4, 4.2)])
	var sparks := []
	if spark >= 0.0:
		var fade := 1.0 - spark
		for side in [-1.0, 1.0]:
			for k in 2:
				var a: float = (-0.35 - 0.5 * k) if side > 0.0 else (PI + 0.35 + 0.5 * k)
				var dir := Vector2.from_angle(a)
				var o: Vector2 = Vector2(side * LEG, top - 0.5) + dir * (3.0 + spark * 6.0)
				sparks.append([o, o + dir * 3.5 * fade])
	var shackle_col := tint.darkened(0.08)
	var band_col := tint.darkened(0.18)
	var spark_col := Color(SPARK, 1.0 - maxf(spark, 0.0))
	var texel := 1.0 / PX
	for y in SIZE.y:
		for x in SIZE.x:
			var u := (Vector2(x + 0.5, y + 0.5) - ORIGIN) / PX
			var col := Color(0, 0, 0, 0)
			# Shackle: a half ring over two legs, 3 units thick.
			var ring := absf(u.distance_to(arc) - LEG) - 1.5
			if u.y > arc.y:
				ring = maxf(ring, u.y - arc.y)
			var d := minf(ring, minf(_box(u, short_leg[0], short_leg[1]), _box(u, long_leg[0], long_leg[1])))
			col = _over(col, shackle_col, d, texel)
			col = _over(col, tint, _box(u, body_centre, body_half), texel)
			col = _over(col, band_col, _box(u, band_centre, band_half), texel)
			col = _over(col, Icons.DARK, minf(u.distance_to(hole) - 2.0, _convex(u, slot)), texel)
			for line in sparks:
				col = _over(col, spark_col, _segment(u, line[0], line[1]) - 0.8, texel)
			if col.a > 0.0:
				var i := ((int(at.y) + y) * width + int(at.x) + x) * 4
				data[i] = int(col.r / col.a * 255.0 + 0.5)
				data[i + 1] = int(col.g / col.a * 255.0 + 0.5)
				data[i + 2] = int(col.b / col.a * 255.0 + 0.5)
				data[i + 3] = int(col.a * 255.0 + 0.5)


## A leg from `a` to `b` (vertical, 3 units thick) as [centre, half size].
static func _span(a: Vector2, b: Vector2) -> Array:
	return [(a + b) * 0.5, Vector2(1.5, absf(b.y - a.y) * 0.5)]


## Premultiplied "over" of `src` with the coverage of signed distance d.
static func _over(dst: Color, src: Color, d: float, texel: float) -> Color:
	var a := clampf(0.5 - d / texel, 0.0, 1.0) * src.a
	if a <= 0.0:
		return dst
	return Color(src.r * a + dst.r * (1.0 - a), src.g * a + dst.g * (1.0 - a), src.b * a + dst.b * (1.0 - a), a + dst.a * (1.0 - a))


static func _box(u: Vector2, centre: Vector2, half: Vector2) -> float:
	var q := (u - centre).abs() - half
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)


static func _segment(u: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((u - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return u.distance_to(a + ab * t)


## Distance to a clockwise convex polygon (edge half-planes; close enough for edges).
static func _convex(u: Vector2, pts: PackedVector2Array) -> float:
	var d := -INF
	for i in pts.size():
		var a := pts[i]
		var e := pts[(i + 1) % pts.size()] - a
		var n := Vector2(e.y, -e.x).normalized()
		d = maxf(d, (u - a).dot(n))
	return d
