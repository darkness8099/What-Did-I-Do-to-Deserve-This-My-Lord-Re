extends Node2D
## A tier-three creature's den (task ECO-016: a trial of the second draft of DES-002, built so
## that the user can watch it; the draft is not settled).
##
## One soil block hollowed out behind the wall its keeper lives in. It is sealed: neither
## soil nor tunnel, so mosses and ants cannot come in and the player cannot dig it. It holds
## at most one egg, and the egg holds the nutrient its parent has fed it. Digging a block
## right beside the den opens it; the scene then removes it and breaks the egg.
## ECO-018 (the third trial): a den has no keeper, the egg holds what its parent had to spare
## when it laid, and it hatches by itself when `hatch_left` runs out.
##
## State plus a placeholder look drawn in code (no art yet). Only the scene changes the state.

const Spec := preload("res://scripts/burrow/grid_spec.gd")
const Eco := preload("res://scripts/eco/eco_spec.gd")

const C_HOLLOW := Color("140e15")
const C_RIM := Color("9a7650")
const C_STRAW := Color("c9a86a")
const C_EGG := Color("ece3cf")
const C_EGG_SHADE := Color("b7a68c")
const C_EGG_SPOT := Color("8f7fa8")
const C_CRACK := Color("3d3050")
const C_GLOW := Color("ffd76a")

var uid := 0
var cell := Vector2i.ZERO
var keeper: Node2D                 ## the creature that keeps it; null for an empty den
var has_egg := false
var egg := 0                       ## nutrient the egg holds
var age := 0.0
var door := Vector2i.DOWN          ## from the den towards the block it was dug from (for the look; ECO-018: the young one starts there)
var hatch_left := -1.0             ## ECO-018: seconds until the egg hatches by itself; -1 when it does not (the first two trials)

var _clock := 0.0
var _fed := 0.0                    ## seconds left of the glow after a feed
var _new := 0.0                    ## seconds left of the pop when the egg is laid


func setup(id: int, at: Vector2i, towards: Vector2i) -> void:
	uid = id
	cell = at
	door = towards
	position = Spec.center(at) * Spec.CELL_PX
	queue_redraw()


func lay() -> void:
	has_egg = true
	egg = 0
	_new = 0.5


func feed(amount: int) -> void:
	egg += amount
	_fed = 0.7


## Take the egg away (hatched, broken or lost). Returns the nutrient it held.
func clear_egg() -> int:
	var had := egg
	has_egg = false
	egg = 0
	hatch_left = -1.0
	return had


func advance(delta: float) -> void:
	age += delta
	_clock += delta
	if has_egg and hatch_left > 0.0:
		hatch_left = maxf(hatch_left - delta, 0.0)
	_fed = maxf(_fed - delta, 0.0)
	_new = maxf(_new - delta, 0.0)
	queue_redraw()


# ------------------------------------------------------------------ placeholder look

func _oval(rx: float, ry: float, n: int, top_narrow := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		var x := cos(a) * rx * (1.0 + top_narrow * sin(a))
		pts.append(Vector2(x, sin(a) * ry))
	return pts


func _draw() -> void:
	var kept := keeper != null or hatch_left >= 0.0
	# the hollow: an uneven dark chamber with a lit lip, and a short neck towards its door
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		var w := 0.88 + 0.12 * sin(i * 2.7 + uid * 1.3)
		pts.append(Vector2(cos(a) * 25.0 * w, sin(a) * 21.0 * w + 2.0))
	draw_line(Vector2(door) * 12.0, Vector2(door) * 31.0, C_HOLLOW, 12.0)
	draw_colored_polygon(pts, C_HOLLOW)
	var lip := pts.duplicate()
	lip.append(pts[0])
	draw_polyline(lip, Color(C_RIM, 0.95 if kept else 0.4), 2.0, true)
	if kept:
		# bedding on the floor
		for i in 7:
			var x := -17.0 + i * 5.4
			draw_line(Vector2(x, 15.0 + 1.5 * sin(i * 1.9)), Vector2(x + 7.0, 19.0 - 1.5 * cos(i * 1.3)), Color(C_STRAW, 0.85), 2.0)
	else:
		# nobody keeps it: a few threads across the mouth
		for i in 3:
			draw_line(Vector2(-18.0 + i * 9.0, -14.0), Vector2(-4.0 + i * 9.0, 12.0), Color(1, 1, 1, 0.1), 1.0)
	if not has_egg:
		return
	var k := clampf(float(egg) / Eco.BURROWER_EGG_FULL, 0.0, 1.0)
	if hatch_left >= 0.0:
		k = clampf(1.0 - hatch_left / Eco.BURROWER_HATCH_SECONDS, 0.0, 1.0)   # an egg that hatches by itself grows with time
	var size := lerpf(0.5, 1.0, k) * (1.0 + 0.3 * _new / 0.5)
	var tilt := 0.0
	if k >= 0.7:
		tilt = 0.1 * sin(_clock * 7.0)          # it stirs as it nears hatching
	draw_set_transform(Vector2(0, 5.0), tilt, Vector2(size, size))
	var shell := _oval(11.5, 14.5, 18, -0.16)
	draw_colored_polygon(shell, C_EGG_SHADE)
	draw_set_transform(Vector2(-1.2, 3.8), tilt, Vector2(size * 0.9, size * 0.9))
	draw_colored_polygon(shell, C_EGG)
	draw_set_transform(Vector2(0, 5.0), tilt, Vector2(size, size))
	for s: Vector2 in [Vector2(-4, -5), Vector2(4, 1), Vector2(-2, 6)]:
		draw_circle(s, 1.8, C_EGG_SPOT)
	var outline := shell.duplicate()
	outline.append(shell[0])
	draw_polyline(outline, C_CRACK, 1.5, true)
	if k >= 0.7:
		draw_polyline(PackedVector2Array([Vector2(-9, -3), Vector2(-4, -6), Vector2(-1, -2), Vector2(4, -6), Vector2(8, -3)]), C_CRACK, 1.5, true)
	draw_set_transform(Vector2.ZERO)
	if _fed > 0.0:
		var f := _fed / 0.7
		draw_arc(Vector2(0, 5.0), 14.0 + 10.0 * (1.0 - f), 0.0, TAU, 24, Color(C_GLOW, f), 2.5)
