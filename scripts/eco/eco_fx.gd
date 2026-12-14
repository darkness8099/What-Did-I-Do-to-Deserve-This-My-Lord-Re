extends Node2D
## Feedback for the ecology test: nutrient motes flying between soil and moss, short
## rings, and soil chips when a block is dug. Advanced by the scene so it follows the
## simulation speed. Positions are pixels in the world node's space.
##
## ECO-035 (a trial): what shows when a tier-three creature breaks through the face of a soil
## block - clods thrown out that fall to the floor, dust at the breach, the breach itself with
## cracks running into the block (it closes again), and a spark where its blow lands.

const C_MARK := Color("f8e68c")
const C_LINE := Color("17100f")
const C_DUST := Color("cdb89a")
const C_HEAP := Color("7a5a40")          ## turned soil: the colour of the soil's lip
const C_HEAP_LIT := Color("9a7650")
const C_HEAP_DARK := Color("46322a")
const C_CLOD_EDGE := Color("3b2a22")     ## round a flying clod: dark soil, not black
const CLOD_GRAVITY := 520.0          ## pixels / s^2
const SPARK_SECONDS := 0.2

var _motes: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _chips: Array[Dictionary] = []
var _drifts: Array[Dictionary] = []
var _clods: Array[Dictionary] = []   ## {p, v, t, life, r, col, ground}
var _puffs: Array[Dictionary] = []   ## {p, v, t, life, r0, r1}
var _scars: Array[Dictionary] = []   ## {at, out, k, t, life, seed}
var _sparks: Array[Dictionary] = []  ## {at, t, col, seed}


func clear() -> void:
	_motes.clear()
	_rings.clear()
	_chips.clear()
	_drifts.clear()
	_clods.clear()
	_puffs.clear()
	_scars.clear()
	_sparks.clear()
	queue_redraw()


## A point of nutrient travelling from `from` to wherever `target` says it is right now.
func mote(from: Vector2, target: Callable, duration: float, on_arrive: Callable, delay := 0.0) -> void:
	_motes.append({"from": from, "target": target, "dur": duration, "t": -delay, "done": on_arrive,
		"bend": (randf() - 0.5) * 22.0})


func ring(at: Vector2, color: Color, r0: float, r1: float, duration := 0.3) -> void:
	_rings.append({"at": at, "col": color, "r0": r0, "r1": r1, "dur": duration, "t": 0.0})


## Nutrient leaving the loop for the floating pool: pale motes that rise and fade out.
func drift(at: Vector2, count: int) -> void:
	for i in count:
		_drifts.append({"p": at + Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0)), "t": -0.12 * i,
			"phase": randf() * TAU})


func chips(at: Vector2, color: Color, count := 7) -> void:
	for i in count:
		var a := randf() * TAU
		_chips.append({"p": at, "v": Vector2(cos(a), sin(a)) * randf_range(40.0, 110.0), "t": 0.0,
			"r": randf_range(2.0, 4.0), "col": color.lightened(randf() * 0.15)})


## ECO-035. Soil thrown out of the face of a block at `at`, towards `out` (a unit vector):
## clods that fly, fall and lie on the floor at `floor_y` until they fade, and dust at the
## breach. `size` 1 is the creature bursting right out; smaller for its head coming out, for it
## walking out and for it going in.
func burst(at: Vector2, out: Vector2, size: float, floor_y: float, color: Color) -> void:
	var side := Vector2(-out.y, out.x)
	for i in int(round(4.0 + 10.0 * size)):
		var v := out * randf_range(60.0, 230.0) * (0.5 + 0.5 * size) + side * randf_range(-110.0, 110.0) * (0.4 + 0.6 * size) \
			+ Vector2(0.0, -randf_range(20.0, 110.0) * size)
		_clods.append({"p": at + side * randf_range(-14.0, 14.0), "v": v, "t": 0.0, "life": randf_range(0.7, 1.2),
			"r": randf_range(1.6, 2.2 + 2.6 * size), "col": color.lightened(randf() * 0.25) if randf() < 0.6 else color.darkened(0.2),
			"ground": maxf(floor_y, at.y)})
	for i in int(round(2.0 + 3.0 * size)):
		_puffs.append({"p": at + side * randf_range(-12.0, 12.0) + out * randf_range(0.0, 8.0),
			"v": out * randf_range(12.0, 40.0) + Vector2(0.0, -randf_range(4.0, 14.0)), "t": -0.03 * i,
			"life": randf_range(0.45, 0.8), "r0": 5.0 + 4.0 * size, "r1": 10.0 + 12.0 * size})


## ART-013. Dust shaken off the face of a block at `at` into the open cell that lies `out` of it
## (a unit vector): puffs that drift out and up along the face, and a few crumbs that fall to
## the floor at `floor_y`. Much less than `burst`: nothing breaks through.
func dust(at: Vector2, out: Vector2, floor_y: float, color: Color) -> void:
	var side := Vector2(-out.y, out.x)
	var rise := 0.0 if out.y > 0.0 else 1.0      # out of a ceiling it does not drift back up into the soil
	for i in 5:
		_puffs.append({"p": at + side * randf_range(-24.0, 24.0) + out * randf_range(1.0, 5.0),
			"v": out * randf_range(6.0, 22.0) + side * randf_range(-10.0, 10.0) + Vector2(0.0, -randf_range(3.0, 12.0) * rise), "t": -0.05 * i,
			"life": randf_range(0.5, 0.9), "r0": 3.0, "r1": randf_range(7.0, 12.0)})
	for i in 3:
		_clods.append({"p": at + side * randf_range(-22.0, 22.0), "v": out * randf_range(10.0, 45.0) + Vector2(0.0, -randf_range(0.0, 30.0)),
			"t": 0.0, "life": randf_range(0.6, 0.9), "r": randf_range(1.2, 2.0), "col": color.lightened(randf() * 0.25),
			"ground": maxf(floor_y, at.y)})


## ECO-035. What it leaves on the face of the block at `at` where it broke through (the open
## side is `out`): a heap of turned soil along the face, which settles and fades. (Until
## 2026-12-14 a black gap with black cracks running into the block; the user saw them as black
## lines left over, ART-013.)
func scar(at: Vector2, out: Vector2, size: float) -> void:
	_scars.append({"at": at, "out": out, "k": 0.6 + 0.4 * size, "t": 0.0, "life": 1.2 + 0.8 * size, "seed": randf() * TAU})


## ECO-035. Its blow lands.
func spark(at: Vector2, color := Color("fff3a8")) -> void:
	_sparks.append({"at": at, "t": 0.0, "col": color, "seed": randf() * TAU})


func advance(delta: float) -> void:
	if _motes.is_empty() and _rings.is_empty() and _chips.is_empty() and _drifts.is_empty() \
			and _clods.is_empty() and _puffs.is_empty() and _scars.is_empty() and _sparks.is_empty():
		return
	for c in _clods:
		c.t += delta
		var p: Vector2 = c.p
		var v: Vector2 = c.v
		if p.y >= c.ground and v.y > 0.0:
			c.p = Vector2(p.x, c.ground)   # it lies where it fell
			c.v = Vector2.ZERO
		else:
			v.y += CLOD_GRAVITY * delta
			v.x *= pow(0.25, delta)
			c.v = v
			c.p = p + v * delta
	_clods = _clods.filter(func(c: Dictionary) -> bool: return c.t < c.life)
	for q in _puffs:
		q.t += delta
		if q.t > 0.0:
			q.p += q.v * delta
	_puffs = _puffs.filter(func(q: Dictionary) -> bool: return q.t < q.life)
	for sc in _scars:
		sc.t += delta
	_scars = _scars.filter(func(sc: Dictionary) -> bool: return sc.t < sc.life)
	for sp in _sparks:
		sp.t += delta
	_sparks = _sparks.filter(func(sp: Dictionary) -> bool: return sp.t < SPARK_SECONDS)
	for m in _motes:
		m.t += delta
		if m.t >= m.dur:
			var cb: Callable = m.done
			if cb.is_valid():
				cb.call()
	_motes = _motes.filter(func(m: Dictionary) -> bool: return m.t < m.dur)
	for r in _rings:
		r.t += delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.t < r.dur)
	for c in _chips:
		c.t += delta
		c.v *= pow(0.02, delta)
		c.p += c.v * delta
	_chips = _chips.filter(func(c: Dictionary) -> bool: return c.t < 0.4)
	for d in _drifts:
		d.t += delta
	_drifts = _drifts.filter(func(d: Dictionary) -> bool: return d.t < 1.2)
	queue_redraw()


func _mote_pos(m: Dictionary, t: float) -> Vector2:
	var target: Callable = m.target
	var to: Vector2 = target.call() if target.is_valid() else m.from
	var f := smoothstep(0.0, 1.0, clampf(t / m.dur, 0.0, 1.0))
	var from: Vector2 = m.from
	var dir := (to - from).normalized()
	return from.lerp(to, f) + Vector2(-dir.y, dir.x) * m.bend * sin(PI * f)


func _draw() -> void:
	for sc in _scars:
		var f: float = sc.t / sc.life
		var a := 1.0 - smoothstep(0.4, 1.0, f)
		var grow := minf(sc.t / 0.08, 1.0)
		var out: Vector2 = sc.out
		var k: float = sc.k
		var side := Vector2(-out.y, out.x)
		var flat := 1.0 - 0.55 * smoothstep(0.15, 1.0, f)      # it settles
		for pass_i in 3:
			# all the dark feet first, then the lumps, then their lit tops
			for i in 5:
				var r: float = (4.2 + 2.6 * absf(sin(sc.seed * 2.0 + i * 2.3))) * k * grow
				var u: float = lerpf(-13.0, 13.0, i / 4.0) * k + 1.5 * sin(sc.seed + i * 1.7)
				draw_set_transform(sc.at + side * u + out * (0.5 + r * 0.45 * flat), out.angle(), Vector2(flat, 1.0))
				match pass_i:
					0: draw_circle(Vector2.ZERO, r + 1.2, Color(C_HEAP_DARK, a))
					1: draw_circle(Vector2.ZERO, r, Color(C_HEAP, a))
					2: draw_circle(Vector2(r * 0.35, -r * 0.2), r * 0.45, Color(C_HEAP_LIT, 0.8 * a))
		draw_set_transform(Vector2.ZERO)
	for q in _puffs:
		if q.t < 0.0:
			continue
		var f: float = q.t / q.life
		draw_circle(q.p, lerpf(q.r0, q.r1, f), Color(C_DUST, 0.42 * (1.0 - f)))
	for c in _clods:
		var a := clampf((c.life - c.t) / (c.life * 0.4), 0.0, 1.0)
		var r: float = c.r
		if r < 2.5:
			# too small for an outline: it would be all outline, a black speck (ART-013)
			draw_rect(Rect2(c.p - Vector2(r, r), Vector2(r, r) * 2.0), Color(c.col, a))
			continue
		draw_rect(Rect2(c.p - Vector2(r, r), Vector2(r, r) * 2.0), Color(C_CLOD_EDGE, 0.8 * a))
		draw_rect(Rect2(c.p - Vector2(r, r) + Vector2(1, 1), Vector2(r, r) * 2.0 - Vector2(2, 2)), Color(c.col, a))
	for sp in _sparks:
		var f: float = sp.t / SPARK_SECONDS
		for i in 6:
			var way := Vector2.from_angle(sp.seed + TAU * i / 6.0)
			draw_line(sp.at + way * (6.0 + 16.0 * f), sp.at + way * (12.0 + 26.0 * f), Color(sp.col, 1.0 - f), 2.5)
	for d in _drifts:
		if d.t < 0.0:
			continue
		var f: float = d.t / 1.2
		var p: Vector2 = d.p + Vector2(6.0 * sin(d.phase + f * 7.0), -46.0 * f)
		var a := (1.0 - f) * minf(f * 6.0, 1.0)
		draw_circle(p, 3.6, Color(0.09, 0.06, 0.06, 0.5 * a))
		draw_circle(p, 2.6, Color(0.95, 0.92, 0.78, 0.8 * a))
	for c in _chips:
		draw_circle(c.p, c.r, Color(c.col, 1.0 - c.t / 0.4))
	for r in _rings:
		var f: float = r.t / r.dur
		draw_arc(r.at, lerpf(r.r0, r.r1, f), 0, TAU, 20, Color(r.col, 1.0 - f), 2.2, true)
	for m in _motes:
		if m.t < 0.0:
			continue
		for k in 3:
			var tt: float = m.t - 0.035 * (2 - k)
			if tt < 0.0:
				continue
			var p := _mote_pos(m, tt)
			var r := 2.2 + 1.3 * k
			if k == 2:
				draw_circle(p, r + 1.6, C_LINE)
			draw_circle(p, r, Color(C_MARK, 0.45 + 0.275 * k))
