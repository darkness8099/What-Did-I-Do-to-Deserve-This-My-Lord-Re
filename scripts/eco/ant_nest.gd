extends Node2D
## One ant nest (二级魔物「群」, stage two: the main loop). Task ECO-007.
##
## A mature wild unit settles on a cell and plants the first fungus cell there. The unit
## itself stays what it was: it becomes the nest's first worker and what it carries goes
## into the store. There is no mother yet.
##   - Workers bring what they carry whenever they stand on the nest cell. A hungry one
##     also eats from the store there; what it eats passes into the soil (ECO-010).
##   - Store reaches NEST_MOTHER_COST: the mother is raised from it. She holds that amount
##     until she dies.
##   - With a mother, the store pays for new worker units (up to NEST_WORKER_MAX, one every
##     NEST_WORKER_EVERY seconds) and for her upkeep (1 point into the soil every
##     NEST_UPKEEP_EVERY seconds). On an empty store she starves after NEST_MOTHER_STARVE.
##   - Fungus cells show the store: one per NEST_FUNGUS_HOLDS, up to NEST_FUNGUS_MAX, spreading
##     over the open cells nearest the nest. The store cannot exceed what they hold: the
##     rest seeps into the soil.
##   - No mother and no living worker: the nest is gone and its store returns to the soil.
##
## Nothing leaves the ledger here: every point is in the store, in the mother, in a unit,
## or handed to the scene through `seeped`, `mother_died` and `died`.
##
## The look is a placeholder drawn in code (no art yet).

const Spec := preload("res://scripts/burrow/grid_spec.gd")
const Eco := preload("res://scripts/eco/eco_spec.gd")
const Rules := preload("res://scripts/eco/eco_rules.gd")

## `amount` left the store for the soil around the nest (overflow, or the mother's upkeep).
signal seeped(nest: Node2D, amount: int, why: String)
signal mother_raised(nest: Node2D)
## The mother starved. `had` is what she held; the scene returns it to the soil.
signal mother_died(nest: Node2D, had: int)
## A new unit is paid for; the scene makes it and adds it to `workers`.
signal worker_ready(nest: Node2D)
## The nest is gone. `had` is the store it still held.
signal died(nest: Node2D, had: int)

const C_FUNGUS := Color("ddd3ea")
const C_FUNGUS_DARK := Color("a99bc0")
const C_CORE := Color("efe6d2")
const C_MOTHER := Color("c98a4a")
const C_MOTHER_DARK := Color("7d4f2a")

var grid: RefCounted
var uid := 0
var cell := Vector2i.ZERO
var store := 0
var has_mother := false
var mother_body := 0
var workers: Array[Node2D] = []
var fungus: Array[Vector2i] = []     ## in the order they appeared; fungus[0] is the nest cell
var field: Dictionary = {}           ## corridor steps from the nest to every reachable open cell
var alive := true
var age := 0.0
var hauled := 0                      ## everything ever brought in
var units_raised := 0
var fed_out := 0                     ## store eaten by its workers over its life

var _upkeep_t := 0.0
var _worker_t := 0.0
var _empty_t := 0.0
var _fungus_t := 0.0


func setup(g: RefCounted, id: int, at: Vector2i) -> void:
	grid = g
	uid = id
	cell = at
	fungus = [cell]
	refresh_paths()


## Call after the map changed (a cell was dug).
func refresh_paths() -> void:
	field = Rules.step_field(cell, grid)
	queue_redraw()


## Corridor steps from the nest to `c`, or -1 when there is no way.
func steps_to(c: Vector2i) -> int:
	return int(field.get(c, -1))


func workers_alive() -> int:
	var n := 0
	for w in workers:
		n += 1 if is_instance_valid(w) and w.alive else 0
	return n


func has_room() -> bool:
	return alive and workers_alive() < Eco.NEST_WORKER_MAX


## Everything the nest itself holds (the ledger counts it as carried).
func held() -> int:
	return store + mother_body


func deposit(amount: int) -> void:
	if amount <= 0 or not alive:
		return
	store += amount
	hauled += amount
	_settle_mother()
	var over := store - Rules.nest_store_cap()
	if over > 0:
		store -= over
		seeped.emit(self, over, "overflow")


## A hungry worker eats `points` from the store. What it eats passes into the soil around
## the nest, like the mother's upkeep. Returns the points actually eaten.
func feed(points: int) -> int:
	var n := clampi(points, 0, store)
	if n > 0 and alive:
		store -= n
		fed_out += n
		seeped.emit(self, n, "fed")
		return n
	return 0


## Pay for the second ant of a worker unit that was left with one (ECO-012). The scene
## checks Rules.worker_refill first and puts the price on the unit.
func pay_refill() -> int:
	var n := mini(Eco.WORKER_REFILL_COST, store)
	store -= n
	return n


func _settle_mother() -> void:
	if not has_mother and store >= Eco.NEST_MOTHER_COST:
		store -= Eco.NEST_MOTHER_COST
		mother_body = Eco.NEST_MOTHER_COST
		has_mother = true
		_empty_t = 0.0
		_upkeep_t = 0.0
		_worker_t = 0.0
		queue_redraw()
		mother_raised.emit(self)


func advance(delta: float) -> void:
	if not alive:
		return
	age += delta
	for w in workers.duplicate():
		if not is_instance_valid(w) or not w.alive:
			workers.erase(w)
	if has_mother:
		_upkeep_t += delta
		if _upkeep_t >= Eco.NEST_UPKEEP_EVERY:
			_upkeep_t -= Eco.NEST_UPKEEP_EVERY
			if store > 0:
				store -= 1
				seeped.emit(self, 1, "upkeep")
		_empty_t = _empty_t + delta if store <= 0 else 0.0
		if _empty_t >= Eco.NEST_MOTHER_STARVE:
			var had := mother_body
			mother_body = 0
			has_mother = false
			queue_redraw()
			mother_died.emit(self, had)
	if has_mother and workers.size() < Eco.NEST_WORKER_MAX and store >= Eco.NEST_WORKER_COST + Eco.NEST_WORKER_RESERVE:
		_worker_t += delta
		if _worker_t >= Eco.NEST_WORKER_EVERY:
			_worker_t = 0.0
			store -= Eco.NEST_WORKER_COST
			units_raised += 1
			worker_ready.emit(self)
	else:
		_worker_t = 0.0
	_fungus_tick(delta)
	if not has_mother and workers.is_empty():
		alive = false
		var left := store
		store = 0
		fungus.clear()
		queue_redraw()
		died.emit(self, left)


## The fungus follows the store, one cell at a time.
func _fungus_tick(delta: float) -> void:
	var want := Rules.nest_fungus_cells(store)
	if fungus.size() == want:
		_fungus_t = 0.0
		return
	_fungus_t += delta
	if _fungus_t < Eco.NEST_FUNGUS_STEP:
		return
	_fungus_t = 0.0
	if fungus.size() > want:
		fungus.pop_back()
		queue_redraw()
		return
	# the open cell beside the fungus that is nearest the nest
	var best := cell
	var best_d := -1
	for f in fungus:
		for d: Vector2i in Eco.N4:
			var n := f + d
			if fungus.has(n) or not field.has(n):
				continue
			var steps := int(field[n])
			if best_d < 0 or steps < best_d:
				best = n
				best_d = steps
	if best_d >= 0:
		fungus.append(best)
		queue_redraw()


# ------------------------------------------------------------------ placeholder look

static func _h(x: int, y: int, k: int) -> float:
	var v := (x * 73856093) ^ (y * 19349663) ^ (k * 83492791)
	return float(absi(v) % 1000) / 1000.0


func _draw() -> void:
	var u := Spec.CELL_PX
	for c in fungus:
		var o := Vector2(c) * u
		# tufts along every side that is not open, and in the four corners
		for side in 4:
			var d: Vector2i = Spec.DIRS[side]
			if grid.is_open(c + d):
				continue
			for k in 6:
				var t := (k + 0.5) / 6.0 + (_h(c.x, c.y, side * 7 + k) - 0.5) * 0.08
				var depth := 3.0 + 4.0 * _h(c.y, c.x, side * 11 + k)
				var p: Vector2
				match side:
					0: p = Vector2(u - depth, t * u)
					1: p = Vector2(t * u, u - depth)
					2: p = Vector2(depth, t * u)
					_: p = Vector2(t * u, depth)
				var r := 4.0 + 3.0 * _h(c.x + k, c.y, side)
				draw_circle(o + p, r + 1.0, C_FUNGUS_DARK)
				draw_circle(o + p, r, C_FUNGUS)
		for corner: Vector2 in [Vector2(5, 5), Vector2(u - 5, 5), Vector2(5, u - 5), Vector2(u - 5, u - 5)]:
			draw_circle(o + corner, 5.0, C_FUNGUS_DARK)
			draw_circle(o + corner, 4.0, C_FUNGUS)
	if not alive:
		return
	# the nest cell: a cluster in the middle, and the mother once there is one
	var mid := Spec.center(cell) * u
	for k in 7:
		var a := TAU * k / 7.0
		var p := mid + Vector2(cos(a), sin(a)) * (9.0 + 4.0 * _h(cell.x, cell.y, k))
		draw_circle(p, 5.5, C_FUNGUS_DARK)
		draw_circle(p, 4.5, C_CORE)
	if has_mother:
		draw_set_transform(mid, 0.0, Vector2(1.0, 0.66))
		draw_circle(Vector2(2, 0), 15.0, C_MOTHER_DARK)
		draw_circle(Vector2(2, 0), 13.5, C_MOTHER)
		draw_set_transform(Vector2.ZERO)
		draw_circle(mid + Vector2(-13, 0), 6.5, C_MOTHER_DARK)
		draw_circle(mid + Vector2(-13, 0), 5.5, C_MOTHER)
