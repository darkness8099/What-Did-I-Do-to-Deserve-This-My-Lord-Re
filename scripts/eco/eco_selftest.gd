extends RefCounted
## Headless checks for the ecology test. Run with:
##   godot --headless --path . --fixed-fps 60 res://scenes/eco_lab.tscn -- --selftest
## It calls the pure rules directly, drives single moss and plant nodes on small test
## grids, then drives the real scene with fixed time steps and checks invariants every
## frame. It cannot judge how anything looks.

const Spec := preload("res://scripts/burrow/grid_spec.gd")
const Eco := preload("res://scripts/eco/eco_spec.gd")
const Rules := preload("res://scripts/eco/eco_rules.gd")
const Grid := preload("res://scripts/eco/eco_grid.gd")
const Moss := preload("res://scripts/eco/moss.gd")
const Plant := preload("res://scripts/eco/plant.gd")
const Ant := preload("res://scripts/eco/ant_unit.gd")
const Nest := preload("res://scripts/eco/ant_nest.gd")
const Burrower := preload("res://scripts/eco/burrower.gd")
const Hero := preload("res://scripts/eco/hero.gd")
const MapGen := preload("res://scripts/eco/eco_mapgen.gd")
const Soil := preload("res://scripts/eco/eco_soil.gd")

var _checks := 0
var _fails := 0
var _frame_fail := ""
var _events: Array[Dictionary] = []
var _visited: Dictionary = {}
var _watched: Dictionary = {}


const TRAP_GONE_AFTER := 1.0       ## ECO-033: seconds that cover a trap's last clip and its fading away


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("[eco-selftest] %s  %s" % ["PASS" if ok else "FAIL", what])


func _grid(layout: Array[String], nutrient: Array[String]) -> RefCounted:
	var g := Grid.new()
	g.load_layout(layout)
	g.load_nutrient(nutrient)
	return g


func run(main: Node) -> int:
	# ECO-029: everything written before it checks the heroes as they were (the fan wiki's
	# rules, only what is in the way); the original's rules have their own checks at the end
	main.hero_orig = false
	main.hero_skills = false          # ECO-032: these checks are about heroes without spirit and skills
	main.fight_mode = 1
	_rules_movement()
	_rules_ecology()
	_rules_scatter()
	_rules_life()
	_moss_node()
	_plant_node()
	_ant_rules()
	_ant_node()
	_nest_rules()
	_nest_node()
	_soil_cap()
	_burrower_rules()
	_burrower_node()
	_den_rules()
	_shared_den_rules()
	_young_rules()
	_young_node()
	_hero_rules()
	_hero_node()
	_ambush_node()
	_dig_power_rules()
	_hand_rules()
	_knock_rules()
	_mapgen()
	_scene(main)
	_scene_nest(main)
	main.breeding = false               # stage one on its own
	_scene_burrower(main)
	main.breeding = true
	main.shared_dens = false            # dens of their own: the first two trials
	main.stay_by_den = true             # the first trial (ECO-016)
	_scene_den(main)
	main.stay_by_den = false            # the second (ECO-017)
	_scene_den_roaming(main)
	main.stay_by_den = Eco.BURROWER_STAYS_BY_DEN
	main.shared_dens = true             # the third (ECO-018)
	main.young_out = false
	_scene_den_shared(main)
	main.young_out = true               # the fourth (ECO-019)
	_scene_young(main)
	main.young_out = Eco.BURROWER_YOUNG_COMES_OUT
	main.shared_dens = Eco.BURROWER_SHARED_DENS
	main.breeding = Eco.BURROWER_BREEDS
	_scene_hero(main)
	_scene_exp_player(main)
	_scene_dig_power(main)
	_scene_hand(main)
	_scene_long(main)
	_scene_knock(main)
	_scene_generated(main)
	_hero_code_rules()
	main.hero_orig = Eco.HERO_AS_ORIGINAL
	main.fight_mode = Eco.HERO_FIGHT_MODE
	_scene_hero_code(main)
	_scene_hero_sight(main)
	_scene_overlord(main)
	_scene_traps(main)
	_hero_walk_code()
	print("[eco-selftest] %d checks, %d failures" % [_checks, _fails])
	return _fails


# ------------------------------------------------------------------ pure rules

func _rules_movement() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var open: Dictionary = {}
	var can := func(c: Vector2i) -> bool: return open.has(c)
	var p := Vector2i(5, 5)
	var right := Vector2i(1, 0)

	open.clear()
	open[p + right] = true
	open[p + Vector2i(0, 1)] = true
	var r := Rules.next_step(p, right, can, rng)
	_check(r.moved and r.pos == p + right and r.dir == right, "goes straight while the way ahead is open")

	open.clear()
	open[p + Vector2i(0, 1)] = true
	open[p - right] = true
	r = Rules.next_step(p, right, can, rng)
	_check(r.moved and r.pos == p + Vector2i(0, 1), "blocked with one free side: takes that side, not the way back")

	open.clear()
	open[p + Vector2i(0, 1)] = true
	open[p + Vector2i(0, -1)] = true
	var seen: Dictionary = {}
	for i in 60:
		seen[Rules.next_step(p, right, can, rng).dir] = true
	_check(seen.size() == 2 and seen.has(Vector2i(0, 1)) and seen.has(Vector2i(0, -1)), "blocked with both sides free: picks either at random")

	open.clear()
	open[p - right] = true
	r = Rules.next_step(p, right, can, rng)
	_check(r.moved and r.dir == -right, "dead end: turns back")

	open.clear()
	r = Rules.next_step(p, right, can, rng)
	_check(not r.moved and r.pos == p and r.dir == right, "walled in on all sides: stays put")


func _rules_ecology() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var layout: Array[String] = ["#####", "#...#", "#.o.#", "#...#", "#####"]
	var c := Vector2i(2, 2)

	var g := _grid(layout, ["00000", "00200", "03040", "00500", "00000"])
	var r := Rules.resolve_ecology(1, c, g, rng)
	_check(r.action == "absorb" and r.carried == 2 and g.nutrient(Vector2i(2, 1)) == 1, "carrying 1: absorbs 1, from the block above first")

	g = _grid(layout, ["00000", "00000", "00040", "00000", "00000"])
	r = Rules.resolve_ecology(0, c, g, rng)
	_check(r.action == "absorb" and g.nutrient(Vector2i(3, 2)) == 3, "skips empty soil and absorbs from the first block that has nutrient")

	g = _grid(layout, ["00000", "00000", "00000", "00000", "00000"])
	r = Rules.resolve_ecology(0, c, g, rng)
	var r2 := Rules.resolve_ecology(3, c, g, rng)
	_check(r.action == "none" and r2.action == "none" and r2.carried == 3 and g.soil_total() == 0, "no nutrient soil around: neither absorbs nor releases")

	var ok := true
	for i in 40:
		g = _grid(layout, ["00000", "00100", "00020", "00000", "00000"])
		r = Rules.resolve_ecology(3, c, g, rng)
		ok = ok and r.action == "release" and r.carried == 1 and g.soil_total() == 5
		ok = ok and g.nutrient(Vector2i(1, 2)) == 0 and g.nutrient(Vector2i(2, 3)) == 0
	_check(ok, "carrying 3: releases 2, keeps 1, never onto soil that had no nutrient")

	g = _grid(layout, ["00000", "00100", "00000", "00000", "00000"])
	r = Rules.resolve_ecology(2, c, g, rng)
	_check(r.action == "release" and r.carried == 1 and g.nutrient(Vector2i(2, 1)) == 2, "carrying 2: releases 1, keeps 1")


func _rules_scatter() -> void:
	var layout: Array[String] = ["#####", "#...#", "#.o.#", "#...#", "#####"]
	var zero: Array[String] = ["00000", "00000", "00000", "00000", "00000"]
	var g := _grid(layout, zero)
	var got := Rules.scatter(Vector2i(2, 2), 11, g, "test")
	var lo := 99
	var hi := 0
	for y in range(1, 4):
		for x in range(1, 4):
			if Vector2i(x, y) != Vector2i(2, 2):
				lo = mini(lo, g.nutrient(Vector2i(x, y)))
				hi = maxi(hi, g.nutrient(Vector2i(x, y)))
	_check(g.soil_total() == 11 and got.size() == 11 and lo == 1 and hi == 2 and g.pool_total == 0, "dig leftovers spread evenly over the nearest ring of soil")

	g = _grid(["#########", "#########", "#########", "#########", "####o####", "#########", "#########", "#########", "#########"],
		["000000000", "000000000", "000000000", "000000000", "000000000", "000000000", "000000000", "000000000", "000000000"])
	Rules.scatter(Vector2i(4, 4), 4, g, "dig-leftover(test)")
	_check(g.soil_total() == 0 and g.pool_total == 4 and g.pool_entries.size() == 1 and g.pool_entries[0].source == "dig-leftover(test)",
		"no soil within three rings: leftovers go to the floating pool with amount and source")


func _rules_life() -> void:
	# HP: one point every second completed move.
	var hp := Eco.HP_INITIAL
	var moves := 0
	var trace: Array[int] = []
	for i in 6:
		var h := Rules.move_hp(hp, moves)
		hp = h.hp
		moves = h.moves
		trace.append(hp)
	_check(trace == [16, 15, 15, 14, 14, 13], "walking costs 1 HP every 2 completed moves (%s)" % [trace])

	_check(Rules.crawler_fate(2, 2, false) == "bud" and Rules.crawler_fate(3, 3, false) == "live"
		and Rules.crawler_fate(2, 1, false) == "live", "buds only when HP <= 2 and carrying >= 2")
	_check(Rules.crawler_fate(1, 3, true) == "live" and Rules.crawler_fate(0, 3, true) == "starve",
		"a cell that already holds a bud or flower: keeps crawling, starves if HP runs out there")
	_check(Rules.crawler_fate(0, 1, false) == "starve" and Rules.crawler_fate(0, 2, false) == "bud",
		"out of HP: starves with less than 2, buds with 2 or more")

	var g := _grid(["#######", "#.....#", "#.....#", "#..o..#", "#.....#", "#.....#", "#######"],
		["0000000", "0900000", "0000000", "0000000", "0000000", "0000000", "0000000"])
	var none := Rules.plant_draw(Vector2i(3, 3), 1, g)
	var got := Rules.plant_draw(Vector2i(3, 3), 2, g)
	_check(none == Vector2i(-1, -1) and got == Vector2i(1, 1) and g.nutrient(Vector2i(1, 1)) == 8,
		"a plant draws 1 point from soil inside its radius only")
	g = _grid(["#######", "#.....#", "#.....#", "#..o..#", "#.....#", "#.....#", "#######"],
		["0000000", "0900000", "0000000", "0000000", "0000100", "0000000", "0000000"])
	_check(Rules.plant_draw(Vector2i(3, 3), 2, g) == Vector2i(4, 4), "a plant draws from the nearest ring first")

	g = _grid(["#######", "#.....#", "#.....#", "#..o..#", "#.....#", "#.....#", "#######"],
		["0000000", "0000000", "0009000", "0000000", "0000000", "0000000", "0000000"])
	g.add_nutrient(Vector2i(3, 2), 2)
	var skipped := Rules.plant_draw(Vector2i(3, 3), 2, g)
	g.add_nutrient(Vector2i(3, 2), -1)
	var taken := Rules.plant_draw(Vector2i(3, 3), 2, g)
	_check(skipped == Vector2i(-1, -1) and taken == Vector2i(3, 2) and g.nutrient(Vector2i(3, 2)) == 9,
		"a plant leaves soil holding 11 or more alone, and draws again once it is below 11")

	# Death return: one point per soil cell, below first, then beside, then above; the rest is lost.
	var ring: Array[String] = ["#####", "#...#", "#.o.#", "#...#", "#####"]
	var zero5: Array[String] = ["00000", "00000", "00000", "00000", "00000"]
	g = _grid(ring, zero5)
	var back := Rules.death_scatter(Vector2i(2, 2), 3, g, "test")
	_check(back == [Vector2i(2, 3), Vector2i(1, 3), Vector2i(3, 3)] and g.soil_total() == 3 and g.pool_total == 0,
		"starved nutrient returns to soil, one point per cell, the cells below first")
	g = _grid(ring, zero5)
	back = Rules.death_scatter(Vector2i(2, 2), 11, g, "test")
	_check(back.size() == 8 and g.soil_total() == 8 and g.pool_total == 3 and g.pool_entries[0].source == "test:no-soil-left",
		"each soil cell takes at most 1; what finds no soil is lost to the floating pool with its source")

	var o11 := Rules.offspring(11)
	var o8 := Rules.offspring(8)
	var o20 := Rules.offspring(20)
	_check(o11.count == 5 and o11.each == 2 and o11.left == 1 and o8.count == 4 and o8.left == 0
		and o20.count == 5 and o20.left == 10 and o11.count * o11.each + o11.left == 11,
		"offspring = min(5, collected / 2), each carrying 2; the rest is reported as left over and nothing is used up")


# ------------------------------------------------------------------ single nodes

func _moss_node() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# Walled in: it never completes a move, so it never loses HP.
	var g := _grid(["###", "#o#", "###"], ["000", "000", "000"])
	var s := Node2D.new()
	s.set_script(Moss)
	s.setup(g, rng, 1, Vector2i(1, 1), Vector2i.RIGHT, 0)
	for i in 600:
		s.advance(1.0 / 60.0)
	_check(s.hp == Eco.HP_INITIAL and s.total_moves == 0, "standing still costs no HP")
	s.free()

	# A barren corridor: it loses 1 HP every 2 moves, and absorbing heals 1 (capped).
	g = _grid(["#######", "#ooooo#", "#######"], ["0000000", "0000000", "0000000"])
	s = Node2D.new()
	s.set_script(Moss)
	s.setup(g, rng, 2, Vector2i(1, 1), Vector2i.RIGHT, 0)
	var at_moves: Dictionary = {}
	s.arrived.connect(func(x: Node2D) -> void: at_moves[x.total_moves] = x.hp)
	for i in 60 * 21:
		s.advance(1.0 / 60.0)
	_check(at_moves.get(10, -1) == 11 and at_moves.get(20, -1) == 6, "barren corridor: HP 11 after 10 moves, 6 after 20")
	s.free()

	g = _grid(["#######", "#.....#", "#ooooo#", "#######"], ["0000000", "0999990", "0000000", "0000000"])
	s = Node2D.new()
	s.set_script(Moss)
	s.setup(g, rng, 3, Vector2i(1, 2), Vector2i.RIGHT, 0)
	s.hp = Eco.HP_MAX
	var top := [0]
	var absorbed := [0]
	s.ecology_done.connect(func(_x: Node2D, r: Dictionary) -> void: absorbed[0] += 1 if r.action == "absorb" else 0)
	s.arrived.connect(func(x: Node2D) -> void: top[0] = maxi(top[0], x.hp))
	for i in 60 * 9:
		s.advance(1.0 / 60.0)
	_check(absorbed[0] >= 2 and top[0] == Eco.HP_MAX, "absorbing heals 1 HP, never above the maximum (%d absorbs)" % absorbed[0])
	s.free()


func _plant_node() -> void:
	var layout: Array[String] = ["#########", "#.......#", "#.......#", "#.......#", "#...o...#", "#.......#", "#.......#", "#.......#", "#########"]
	var c := Vector2i(4, 4)

	# Plenty of soil around: 6 draws take a bud from 2 to 8 and it blooms.
	var g := _grid(layout, ["000000000", "000000000", "000000000", "000900000", "000000000", "000000000", "000000000", "000000000", "000000000"])
	var p := Node2D.new()
	p.set_script(Plant)
	p.setup(g, c, 2, 0)
	var bloom_tick := [-1]
	p.bloomed.connect(func(x: Node2D) -> void: bloom_tick[0] = x.ticks)
	for i in 6:
		p.advance(Eco.STAGE_TICK)
	_check(bloom_tick[0] == 6 and p.stage == Plant.Stage.FLOWER and p.hp == Eco.FLOWER_MAX_HP and p.collected == 8 and g.soil_total() == 3,
		"bud draws 1 per second and blooms on reaching 8")

	# The flower keeps drawing (7x7, capped at 11), loses 4 HP a second and releases on the sixth.
	g.add_nutrient(Vector2i(1, 1), 20)
	var released := [-1, -1]
	p.released.connect(func(x: Node2D, had: int) -> void:
		released[0] = x.ticks
		released[1] = had)
	for i in 8:
		p.advance(Eco.STAGE_TICK)
	_check(released[0] == 12 and released[1] == 11 and p.collected == 0 and not p.alive,
		"flower collects up to 11, lasts six seconds, and hands its collected nutrient over once")
	p.free()

	# Nothing to draw: 1 HP lost every 3 seconds; at 0 HP it withers and hands over what it held.
	g = _grid(layout, ["000000000", "000000000", "000000000", "000000000", "000000000", "000000000", "000000000", "000000000", "000000000"])
	p = Node2D.new()
	p.set_script(Plant)
	p.setup(g, c, 3, 0)
	for i in 9:
		p.advance(Eco.STAGE_TICK)
	var hp_after_9: int = p.hp
	var wither := [-1, -1]
	p.withered.connect(func(x: Node2D, had: int) -> void:
		wither[0] = x.ticks
		wither[1] = had)
	for i in 30:
		p.advance(Eco.STAGE_TICK)
	_check(hp_after_9 == Eco.BUD_MAX_HP - 3 and wither[0] == 30 and wither[1] == 3 and p.collected == 0,
		"starving bud loses 1 HP every 3 seconds and withers at 0, handing over what it held once")
	p.free()


# ------------------------------------------------------------------ generated map

func _ant_rules() -> void:
	_check(Rules.ant_wants_food(Eco.ANT_EAT_BELOW_HP - 1) and not Rules.ant_wants_food(Eco.ANT_EAT_BELOW_HP), "ant unit eats only under %d HP" % Eco.ANT_EAT_BELOW_HP)
	_check(Rules.ant_members_after(Eco.ANT_MEMBER_HP, 2) == 2 and Rules.ant_members_after(Eco.ANT_MEMBER_HP - 1, 2) == 1
		and Rules.ant_members_after(Eco.ANT_HP_MAX, 1) == 1 and Rules.ant_members_after(0, 1) == 0,
		"one ant dies under one share of HP (%d); healing never brings it back" % Eco.ANT_MEMBER_HP)
	_check(Rules.ant_bite_damage(2) == 2 * Rules.ant_bite_damage(1) and Rules.ant_bite_heal(2) == 2 * Rules.ant_bite_heal(1)
		and Rules.ant_hp_cap(1) * 2 == Rules.ant_hp_cap(2), "bite damage, healing and the HP cap count the ants alive")
	var t := Rules.ant_take(Eco.ANT_NUTRIENT_CAPACITY - 2, 5)
	_check(t.carried == Eco.ANT_NUTRIENT_CAPACITY and t.gained == 2 and t.overflow == 3, "prey nutrient fills the unit up to its capacity; the rest overflows")
	# ECO-012
	var line := Eco.ANT_EAT_BELOW_HP
	_check(Rules.ant_wants_food(line / 2 - 1, 1) and not Rules.ant_wants_food(line / 2, 1) and Rules.ant_wants_food(line - 1, 2) and line / 2 < Rules.ant_hp_cap(1),
		"with one ant left the eating line is halved (%d), so a unit of one can be full too" % (line / 2))
	var haul := Eco.WORKER_HAUL
	_check(Rules.worker_gathers(true, false, 0) and Rules.worker_gathers(true, false, haul - 1) and not Rules.worker_gathers(true, false, haul)
		and not Rules.worker_gathers(true, true, 0) and not Rules.worker_gathers(false, false, 0),
		"taking prey for the nest without hunger is for workers carrying under %d; not for a wild unit or a worker on its way home" % haul)
	var lvl := Eco.WORKER_GATHER_LEVEL
	_check(Rules.worker_takes("flower") == (lvl >= 1) and Rules.worker_takes("bud") == (lvl >= 2) and Rules.worker_takes("moss") == (lvl >= 3),
		"... and only for the prey of the level in force (%d: %s)" % [lvl, ["nothing", "flowers", "buds and flowers", "everything"][clampi(lvl, 0, 3)]])
	var wait := Eco.WORKER_REFILL_VISITS
	var need := Eco.WORKER_REFILL_COST + Eco.NEST_WORKER_RESERVE
	_check(Rules.worker_refill(1, wait, true, need) and not Rules.worker_refill(2, wait, true, need) and not Rules.worker_refill(1, wait - 1, true, need)
		and not Rules.worker_refill(1, wait, false, need) and not Rules.worker_refill(1, wait, true, need - 1),
		"a worker left with one ant gets the second back on its visit number %d to a nest with a mother and %d in the store" % [wait, need])
	# ECO-013: the ant's own walk
	var corridor := func(c: Vector2i) -> bool: return c.y == 0
	var corner := func(c: Vector2i) -> bool: return c == Vector2i(0, 0) or c == Vector2i(-1, 0) or c == Vector2i(0, 1)
	var tee := func(c: Vector2i) -> bool: return c.y == 0 or c == Vector2i(0, 1)
	var dead := func(c: Vector2i) -> bool: return c == Vector2i(0, 0) or c == Vector2i(-1, 0)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var seen := {}
	var straight := true
	var turned := true
	for i in 200:
		straight = straight and Rules.ant_step(Vector2i.ZERO, Vector2i.RIGHT, corridor, r).dir == Vector2i.RIGHT
		turned = turned and Rules.ant_step(Vector2i.ZERO, Vector2i.RIGHT, corner, r).dir == Vector2i.DOWN
		seen[Rules.ant_step(Vector2i.ZERO, Vector2i.RIGHT, tee, r).dir] = true
	if Eco.ANT_TURNS_AT_JUNCTIONS:
		_check(straight and turned and seen.size() == 2 and seen.has(Vector2i.RIGHT) and seen.has(Vector2i.DOWN),
			"an ant unit goes straight along a corridor, always rounds a corner, and takes any way but the one back at a junction")
	else:
		_check(straight and turned and seen.size() == 1 and seen.has(Vector2i.RIGHT), "with the old walk switched on an ant unit goes straight on through a junction")
	var back := Rules.ant_step(Vector2i.ZERO, Vector2i.RIGHT, dead, r)
	var stuck := Rules.ant_step(Vector2i.ZERO, Vector2i.RIGHT, func(_c: Vector2i) -> bool: return false, r)
	_check(back.moved and back.dir == Vector2i.LEFT and not stuck.moved, "... it turns back only at a dead end, and stays put when walled in")


func _ant_node() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# Nothing to eat in a corridor: loses 1 HP every few moves, one ant drops, then the unit starves.
	var g := _grid(["#######", "#ooooo#", "#######"], ["0000000", "0000000", "0000000"])
	var a := Node2D.new()
	a.set_script(Ant)
	a.setup(g, rng, 1, Vector2i(1, 1), Vector2i.RIGHT, 12)
	var lost_at := [-1]
	var starved := [-1, -1]
	var bad := [""]
	a.member_died.connect(func(x: Node2D) -> void: lost_at[0] = x.total_moves)
	a.starved.connect(func(x: Node2D, had: int) -> void: starved[0] = x.total_moves; starved[1] = had)
	var done := [false]
	a.gone.connect(func(_x: Node2D) -> void: done[0] = true)
	var every := Eco.ANT_HP_COST_EVERY_MOVES
	for i in 60 * (Eco.ANT_HP_INITIAL * every + 10):
		a.advance(1.0 / 60.0)
		for q: Vector2 in a.ant_points():
			if not g.is_open(Spec.cell_of(q)):
				bad[0] = "an ant stood in a wall at move %d" % a.total_moves
	var first_loss := (Eco.ANT_HP_INITIAL - Eco.ANT_MEMBER_HP + 1) * every
	_check(lost_at[0] == first_loss, "barren corridor, 1 HP every %d moves: the second ant dies after %d moves (at move %d)" % [every, first_loss, lost_at[0]])
	_check(starved[0] == Eco.ANT_HP_INITIAL * every and starved[1] == 12 and a.carried == 0 and not a.alive,
		"... and the unit starves after %d moves, handing back the 12 it carried" % (Eco.ANT_HP_INITIAL * every))
	_check(done[0] and bad[0] == "", "both ants stay inside the corridor through every about-turn, and the node reports when it is done" + ("" if bad[0] == "" else "  -> " + bad[0]))
	a.free()

	# A moss in the way: the unit stops, the two ants bite in rounds, the moss dies and its
	# nutrient moves over.
	g = _grid(["#######", "#ooooo#", "#######"], ["0000000", "0000000", "0000000"])
	var m := Node2D.new()
	m.set_script(Moss)
	m.setup(g, rng, 2, Vector2i(2, 1), Vector2i.RIGHT, 3)
	a = Node2D.new()
	a.set_script(Ant)
	a.find_prey = func(c: Vector2i) -> Dictionary:
		return {"node": m, "kind": "moss"} if m.alive and not m.held and m.pos.distance_to(Spec.center(c)) < Eco.ANT_REACH else {}
	a.setup(g, rng, 3, Vector2i(1, 1), Vector2i.RIGHT, 10)
	var meal := [0, 0, 0.0]
	var clock := [0.0]
	var first := [-1.0]
	a.ate.connect(func(_x: Node2D, _k: String, gained: int, _o: int) -> void: meal[0] += 1; meal[1] = gained; meal[2] = clock[0])
	for i in 60 * 6:
		clock[0] += 1.0 / 60.0
		a.advance(1.0 / 60.0)
		if first[0] < 0.0 and a.phase == Ant.Phase.EAT:
			first[0] = clock[0]
	var rounds := ceili(float(Eco.HP_INITIAL) / Rules.ant_bite_damage(2))
	_check(meal[0] == 1 and meal[1] == 3 and a.carried == 13 and m.carried == 0 and not m.alive,
		"a hungry unit eats the moss standing in its cell and takes the 3 it carried")
	_check(absf((meal[2] - first[0]) - rounds * Eco.ANT_BITE_SECONDS) < 0.05,
		"two ants need %d rounds of %.1f s for a fresh moss (took %.2f s)" % [rounds, Eco.ANT_BITE_SECONDS, meal[2] - first[0]])
	_check(a.hp == Eco.ANT_HP_INITIAL + rounds * Rules.ant_bite_heal(2) - a.total_moves / Eco.ANT_HP_COST_EVERY_MOVES * Eco.ANT_HP_COST,
		"each round heals %d per ant; eating itself costs no HP (hp %d)" % [Eco.ANT_BITE_HEAL, a.hp])

	# Fed above the threshold it walks past food.
	var m2 := Node2D.new()
	m2.set_script(Moss)
	m2.setup(g, rng, 4, Vector2i(4, 1), Vector2i.RIGHT, 0)
	a.find_prey = func(_c: Vector2i) -> Dictionary: return {"node": m2, "kind": "moss"} if m2.alive and not m2.held else {}
	a.hp = Eco.ANT_HP_MAX
	for i in 60 * 5:
		a.advance(1.0 / 60.0)
	_check(m2.alive and not m2.held and meal[0] == 1, "a unit at %d HP or more does not eat" % Eco.ANT_EAT_BELOW_HP)

	# ECO-012: the same unit as a worker takes the moss for its nest and gains no HP from it.
	var home := Node2D.new()
	a.nest = home
	a.carried = 0
	a.hp = Eco.ANT_HP_MAX
	m2.carried = 3
	var hp_at := [-1, -1]
	a.ate.connect(func(x: Node2D, _k: String, _g: int, _o: int) -> void: hp_at[1] = x.hp)
	for i in 60 * 8:
		a.advance(1.0 / 60.0)
		if hp_at[0] < 0 and a.phase == Ant.Phase.EAT:
			hp_at[0] = a.hp
	if Rules.worker_takes("moss"):
		_check(not m2.alive and meal[0] == 2 and a.carried == 3 and a.gathering and hp_at[0] > 0 and hp_at[1] == hp_at[0],
			"a worker that is not hungry takes the moss it walks onto and the 3 it carried, without gaining HP (hp %d before, %d after)" % [hp_at[0], hp_at[1]])
	else:
		_check(m2.alive and not m2.held and meal[0] == 1 and a.carried == 0 and not a.gathering,
			"with taking for the nest switched off, a worker that is not hungry walks past the moss like a wild unit")
	var meals_so_far: int = meal[0]
	var m3 := Node2D.new()
	m3.set_script(Moss)
	m3.setup(g, rng, 5, Vector2i(3, 1), Vector2i.RIGHT, 0)
	a.find_prey = func(_c: Vector2i) -> Dictionary: return {"node": m3, "kind": "moss"} if m3.alive and not m3.held else {}
	a.hp = Eco.ANT_HP_MAX
	a.carried = Eco.WORKER_HAUL
	a.homing = true
	for i in 60 * 5:
		a.advance(1.0 / 60.0)
	_check(m3.alive and not m3.held and meal[0] == meals_so_far, "... and in any case leaves it alone once it has a load to bring home")

	# ECO-012: one ant is lost, then given back.
	a.homing = false
	a.carried = 0
	a.find_prey = Callable()
	a.hp = Eco.ANT_MEMBER_HP + 1
	for i in 60 * 8:
		a.advance(1.0 / 60.0)
	var hp_one: int = a.hp
	var one: bool = a.members == 1 and a.ant_points().size() == 1
	a.home_visits = 2
	a.add_member()
	for i in 60 * 3:
		a.advance(1.0 / 60.0)
	var pts: Array[Vector2] = a.ant_points()
	_check(one and a.members == 2 and pts.size() == 2 and a.home_visits == 0 and a.hp >= hp_one + Eco.ANT_MEMBER_HP - 1
		and pts[0].distance_to(pts[1]) > 0.3,
		"a unit left with one ant, given the second back, has two again and %d more HP; its visits are counted afresh" % Eco.ANT_MEMBER_HP)
	a.free()
	home.free()
	m.free()
	m2.free()
	m3.free()


# ------------------------------------------------------------------ ant nests (ECO-007)

func _nest_rules() -> void:
	var full := Eco.NEST_MATURE_CARRIED
	var fed := Eco.NEST_MATURE_FED_WITHIN
	_check(Rules.ant_mature(full, 2, fed) and not Rules.ant_mature(full - 1, 2, 0) and not Rules.ant_mature(full, 1, 0) and not Rules.ant_mature(full, 2, fed + 1),
		"a wild unit is ready to settle with a full load (%d), both ants alive, fed within %d moves" % [full, fed])
	var cap := Eco.NEST_UNIT_CAP
	_check(is_equal_approx(Rules.nest_chance(1, 0), Eco.NEST_CHANCE_DEAD_END) and is_equal_approx(Rules.nest_chance(2, 0), Eco.NEST_CHANCE_CORRIDOR)
		and Rules.nest_chance(3, 0) == 0.0 and Rules.nest_chance(4, 0) == 0.0,
		"settling chance per cell: dead end %.2f, corridor %.2f, junction never" % [Eco.NEST_CHANCE_DEAD_END, Eco.NEST_CHANCE_CORRIDOR])
	_check(is_equal_approx(Rules.nest_chance(1, cap / 2), Eco.NEST_CHANCE_DEAD_END * 0.5) and Rules.nest_chance(1, cap) == 0.0 and Rules.nest_chance(1, cap + 5) == 0.0,
		"... and it falls with the ant units alive on the map, to nothing at %d" % cap)
	var holds := Eco.NEST_FUNGUS_HOLDS
	_check(Rules.nest_fungus_cells(0) == 1 and Rules.nest_fungus_cells(holds) == 1 and Rules.nest_fungus_cells(holds + 1) == 2
		and Rules.nest_fungus_cells(9999) == Eco.NEST_FUNGUS_MAX and Rules.nest_store_cap() == holds * Eco.NEST_FUNGUS_MAX,
		"fungus cells show the store: one per %d, at most %d (store cap %d)" % [holds, Eco.NEST_FUNGUS_MAX, Rules.nest_store_cap()])

	# upkeep and eating from the store (ECO-010)
	var ev := Eco.ANT_HP_COST_EVERY_MOVES
	_check(Rules.ant_move_hp(40, ev) == 40 - Eco.ANT_HP_COST and (ev == 1 or Rules.ant_move_hp(40, ev + 1) == 40) and Rules.ant_move_hp(40, 2 * ev) == 40 - Eco.ANT_HP_COST,
		"an ant unit loses %d HP on every %s completed move" % [Eco.ANT_HP_COST, "one" if ev == 1 else "%dth" % ev])
	var weak := Eco.WORKER_HOME_BELOW_HP
	_check(Rules.worker_goes_home_to_eat(weak - 1, 2) and not Rules.worker_goes_home_to_eat(weak, 2)
		and Rules.worker_goes_home_to_eat(weak / 2 - 1, 1) and not Rules.worker_goes_home_to_eat(weak / 2, 1),
		"a worker under %d HP (%d with one ant left) walks home to eat" % [weak, weak / 2])
	var heal := Eco.WORKER_STORE_HEAL
	var hungry := Eco.ANT_EAT_BELOW_HP - 1
	var meal := ceili(float(Eco.ANT_HP_MAX - hungry) / heal)
	_check(Rules.worker_meal(Eco.ANT_EAT_BELOW_HP, 2, 99) == 0 and Rules.worker_meal(hungry, 2, 99) == meal and Rules.worker_meal(hungry, 2, 1) == 1
		and Rules.worker_meal(hungry, 2, 0) == 0 and Rules.worker_meal(2, 1, 99) == ceili(float(Rules.ant_hp_cap(1) - 2) / heal),
		"only a hungry unit eats from the store: %d HP a point, up to its HP cap, no more than the store holds" % heal)

	# shortest way home
	var g := _grid(["#######", "#ooooo#", "#o...o#", "#ooooo#", "#######"], ["0000000", "0000000", "0000000", "0000000", "0000000"])
	var f := Rules.step_field(Vector2i(1, 1), g)
	_check(int(f[Vector2i(5, 1)]) == 4 and int(f[Vector2i(3, 3)]) == 4 and int(f[Vector2i(5, 3)]) == 6 and not f.has(Vector2i(3, 2)),
		"corridor steps are counted through open cells only")
	_check(Rules.step_home(Vector2i(3, 1), Vector2i.LEFT, f) == Vector2i.LEFT and Rules.step_home(Vector2i(1, 3), Vector2i.LEFT, f) == Vector2i.UP
		and Rules.step_home(Vector2i(1, 1), Vector2i.LEFT, f) == Vector2i.ZERO and Rules.step_home(Vector2i(3, 2), Vector2i.LEFT, f) == Vector2i.ZERO,
		"the step home is the neighbour one step nearer; none at the nest itself or off the paths")
	g.dig(Vector2i(3, 2))
	f = Rules.step_field(Vector2i(3, 1), g)
	_check(int(f[Vector2i(3, 3)]) == 2, "a newly dug cell shortens the way")

	# seeping into the ring of soil around the nest
	g = _grid(["#####", "#.o.#", "#...#", "#####"], ["00000", "03020", "01500", "00000"])
	Rules.seep(Vector2i(2, 1), 4, g, "test")
	_check(g.nutrient(Vector2i(1, 1)) == 3 and g.nutrient(Vector2i(3, 1)) == 2 and g.nutrient(Vector2i(1, 2)) == 3 and g.nutrient(Vector2i(2, 2)) == 5
		and g.nutrient(Vector2i(3, 2)) == 2 and g.pool_total == 0,
		"what leaves a nest goes to the poorest soil cell right around it, one point at a time")
	g = _grid(["#####", "#ooo#", "#####"], ["00000", "00000", "00000"])
	Rules.seep(Vector2i(2, 1), 3, g, "test")
	_check(g.pool_total == 3, "with no soil anywhere near it is lost to the floating pool")


func _nest_node() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var g := _grid(["########", "#oooooo#", "########"], ["00000000", "00000000", "00000000"])
	var n := Node2D.new()
	n.set_script(Nest)
	n.setup(g, 1, Vector2i(1, 1))
	var units: Array[Node2D] = []
	var make := func() -> Node2D:
		var w := Node2D.new()
		w.set_script(Ant)
		w.setup(g, rng, 10 + units.size(), Vector2i(1, 1), Vector2i.RIGHT, 0)
		units.append(w)
		n.workers.append(w)
		return w
	var out := {"seep": 0, "upkeep": 0, "raised": 0, "mother_back": -1, "died": -1, "units": 0}
	n.seeped.connect(func(_x: Node2D, amount: int, why: String) -> void:
		out.seep += amount
		if why == "upkeep":
			out.upkeep += amount)
	n.mother_raised.connect(func(_x: Node2D) -> void: out.raised += 1)
	n.mother_died.connect(func(_x: Node2D, had: int) -> void: out.mother_back = had)
	n.died.connect(func(_x: Node2D, had: int) -> void: out.died = had)
	n.worker_ready.connect(func(_x: Node2D) -> void:
		out.units += 1
		make.call())
	make.call()

	n.deposit(30)
	_check(n.store == 30 and not n.has_mother and n.fungus == [Vector2i(1, 1)], "a new nest is one fungus cell with a store and no mother")
	for i in 60 * 30:
		n.advance(1.0 / 60.0)
	_check(n.store == 30 and out.units == 0 and out.seep == 0 and n.fungus.size() == 2, "without a mother nothing is spent: no upkeep, no new units; the fungus follows the store")
	n.deposit(Eco.NEST_MOTHER_COST - 30 + 5)
	_check(n.has_mother and out.raised == 1 and n.store == 5 and n.mother_body == Eco.NEST_MOTHER_COST and n.held() == Eco.NEST_MOTHER_COST + 5,
		"at %d in the store the mother is raised and holds that amount" % Eco.NEST_MOTHER_COST)
	n.deposit(200)
	var cap := Rules.nest_store_cap()
	_check(n.store == cap and out.seep == 205 - cap, "the store stops at %d; the rest seeps out" % cap)

	var seep_fed: int = out.seep
	_check(n.feed(7) == 7 and n.store == cap - 7 and out.seep - seep_fed == 7 and n.feed(999) == cap - 7 and n.store == 0 and n.feed(1) == 0 and out.seep - seep_fed == cap,
		"what a worker eats from the store leaves it for the soil, and it cannot eat more than there is")
	n.store = cap
	var seep_before: int = out.seep
	for i in 60 * 100:
		n.advance(1.0 / 60.0)
	var ups: int = out.upkeep
	_check(out.units == Eco.NEST_WORKER_MAX - 1 and n.workers.size() == Eco.NEST_WORKER_MAX and out.seep - seep_before == ups and ups == int(100.0 / Eco.NEST_UPKEEP_EVERY)
		and n.store == cap - out.units * Eco.NEST_WORKER_COST - ups,
		"the mother raises units up to %d for %d each, and her upkeep moves 1 point to the soil every %.0f s" % [Eco.NEST_WORKER_MAX, Eco.NEST_WORKER_COST, Eco.NEST_UPKEEP_EVERY])
	_check(n.fungus == [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)] or n.fungus.size() == Rules.nest_fungus_cells(n.store),
		"the fungus spreads over the open cells nearest the nest (%d cells for a store of %d)" % [n.fungus.size(), n.store])

	# Decline: the workers die, the store runs out, the mother starves, the nest is gone.
	for w in units:
		w.alive = false
	n.store = 3
	var total_before: int = n.held()
	var seep_mid: int = out.seep
	var t := 0.0
	while n.alive and t < 400.0:
		n.advance(1.0 / 60.0)
		t += 1.0 / 60.0
	var expect := 3 * Eco.NEST_UPKEEP_EVERY + Eco.NEST_MOTHER_STARVE
	_check(not n.alive and out.mother_back == Eco.NEST_MOTHER_COST and out.died == 0 and absf(t - expect) < Eco.NEST_UPKEEP_EVERY + 1.0,
		"with no workers the store drains, the mother starves %.0f s after it is empty, and the nest is gone (%.0f s)" % [Eco.NEST_MOTHER_STARVE, t])
	_check(total_before == (out.seep - seep_mid) + out.mother_back + out.died, "every point the nest held is handed back")
	for w in units:
		w.free()
	n.free()


func _scene_nest(main: Node) -> void:
	main.load_map("small")
	var keep_fit := func(a: Node2D) -> void:
		a.hp = Eco.ANT_HP_MAX
		a.moves_since_meal = 0
	var a: Node2D = main._new_ant(Vector2i(4, 4), Eco.NEST_MATURE_CARRIED)
	main.initial_total += Eco.NEST_MATURE_CARRIED      # the test puts loaded units on the map
	_frame_fail = ""
	var t := 0.0
	while main.nests.is_empty() and t < 60.0:
		keep_fit.call(a)
		_run(main, 0.5)
		t += 0.5
	var ok: bool = main.nests.size() == 1
	var n: Node2D = main.nests[0] if ok else null
	_check(ok and a.nest == n and a.carried == 0 and n.store == Eco.NEST_MATURE_CARRIED and not n.has_mother and main._open_ways(n.cell).size() <= 2,
		"a mature wild unit settles (%s, %.1f s): its load becomes the store, it becomes the nest's first worker, no mother yet" % [n.cell if ok else "nowhere", t])
	if not ok:
		return

	# hauling: with enough on it, a worker walks home by the shortest way
	while n.steps_to(a.cell) < 5 and t < 120.0:
		keep_fit.call(a)
		_run(main, 0.25)
		t += 0.25
	a.carried = Eco.WORKER_HAUL
	main.initial_total += Eco.WORKER_HAUL
	a.head_home()
	var from_steps: int = n.steps_to(a.cell)
	var moves0: int = a.total_moves
	var guard := 0.0
	while a.carried > 0 and guard < 30.0:
		keep_fit.call(a)
		_run(main, 0.25)
		guard += 0.25
	_check(a.carried == 0 and not a.homing and n.store == Eco.NEST_MATURE_CARRIED + Eco.WORKER_HAUL and a.total_moves - moves0 <= from_steps + 2,
		"a worker carrying %d finishes its step and goes home by the shortest way (%d steps away, %d moves) and empties into the store" % [Eco.WORKER_HAUL, from_steps, a.total_moves - moves0])

	# joining: a mature wild unit inside the scent of a nest with room joins it
	var b: Node2D = main._new_ant(Vector2i(6, 5), Eco.NEST_MATURE_CARRIED)
	main.initial_total += Eco.NEST_MATURE_CARRIED
	guard = 0.0
	while b.carried > 0 and guard < 40.0:
		keep_fit.call(a)
		keep_fit.call(b)
		_run(main, 0.25)
		guard += 0.25
	_check(b.nest == n and main.counts.joined == 1 and main.nests.size() == 1 and n.has_mother and main.counts.mothers == 1
		and n.held() == 2 * Eco.NEST_MATURE_CARRIED + Eco.WORKER_HAUL,
		"a second mature unit near the nest joins it instead of settling; its load raises the mother")
	var c: Node2D = main._new_ant(Vector2i(6, 3), Eco.NEST_MATURE_CARRIED)
	var d: Node2D = main._new_ant(Vector2i(8, 4), Eco.NEST_MATURE_CARRIED)
	main.initial_total += 2 * Eco.NEST_MATURE_CARRIED
	guard = 0.0
	while guard < 25.0:
		for x: Node2D in [a, b, c, d]:
			keep_fit.call(x)
		_run(main, 0.25)
		guard += 0.25
	var wild := 0
	for x: Node2D in [c, d]:
		wild += 1 if x.nest == null else 0
	_check(n.workers_alive() == Eco.NEST_WORKER_MAX and wild == 1 and main.nests.size() == 1,
		"a full nest (%d units) takes no more: the unit left over stays wild, and nobody settles inside the scent" % Eco.NEST_WORKER_MAX)

	# eating from the store: a weak worker walks home and eats until it is full
	var fed0: int = main.counts.fed
	var seeped0: int = main.counts.seeped
	a.hp = Eco.WORKER_HOME_BELOW_HP - 1
	guard = 0.0
	while main.counts.fed == fed0 and guard < 40.0:
		for x: Node2D in [b, c, d]:
			keep_fit.call(x)
		_run(main, 0.25)
		guard += 0.25
	var ate: int = main.counts.fed - fed0
	_check(ate > 0 and n.fed_out == ate and a.hp >= Eco.ANT_HP_MAX - 1 and main.counts.seeped - seeped0 >= ate and _frame_fail == "",
		"a weak worker walks home and eats %d from the store (hp %d); what it ate is in the soil around the nest" % [ate, a.hp]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# ECO-012: a worker left with one ant gets the second back at the nest, for a price
	a.hp = Eco.ANT_MEMBER_HP - 1
	guard = 0.0
	while a.members > 1 and guard < 10.0:
		for x: Node2D in [b, c, d]:
			keep_fit.call(x)
		_run(main, 0.25)
		guard += 0.25
	var lone: bool = a.members == 1
	var visits0: int = a.home_visits
	a.hp = 5
	var top_up: int = maxi(40 - n.store, 0)
	n.store += top_up
	main.initial_total += top_up
	var body0: int = a.body
	var refilled0: int = main.counts.refilled
	var first_visit := [-1, -1]                       # members and visits after its first time home
	guard = 0.0
	while main.counts.refilled == refilled0 and a.alive and guard < 240.0:
		for x: Node2D in [b, c, d]:
			keep_fit.call(x)
		if a.home_visits == 1 and first_visit[0] < 0:
			first_visit = [a.members, a.home_visits]
		# it comes home again as a worker does: with a load to bring
		if a.members == 1 and not a.homing and n.steps_to(a.cell) >= 2 and a.home_visits >= 1:
			a.carried = Eco.WORKER_HAUL
			main.initial_total += Eco.WORKER_HAUL
			a.head_home()
		_run(main, 0.25)
		guard += 0.25
	_check(lone and visits0 == 0 and first_visit == [1, 1] and a.members == 2 and a.body == body0 + Eco.WORKER_REFILL_COST and a.ant_points().size() == 2
		and a.hp > Eco.ANT_MEMBER_HP and _frame_fail == "",
		"a worker left with one ant is not given the second on its first time home; on visit %d it gets it back for %d from the store (hp %d)" % [Eco.WORKER_REFILL_VISITS, Eco.WORKER_REFILL_COST, a.hp]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# ECO-013: what a full unit cannot take from its prey returns to the soil around it
	var soil0: int = main.grid.soil_total()
	var pool0: int = main.grid.pool_total
	main._on_ant_ate(b, "moss", 0, 4)
	main.initial_total += 4                            # the test made these 4 points up
	_check(main.grid.soil_total() == soil0 + 4 and main.grid.pool_total == pool0 and main.counts.spilled == 4,
		"what a full ant unit cannot take from its prey goes back to the soil around it, not to the floating pool")

	# digging changes the ways home
	var side := Vector2i(n.cell.x, n.cell.y - 1) if main.grid.can_dig(Vector2i(n.cell.x, n.cell.y - 1)) else Vector2i(n.cell.x, n.cell.y + 1)
	var dug: bool = main.do_dig(side, true)
	_check(dug and n.steps_to(side) == 1, "a cell dug beside the nest is on its paths at once")

	# decline: everybody starves, the store is gone, the nest ends and the ledger still adds up
	main.initial_total -= n.store
	n.store = 0
	guard = 0.0
	while not main.nests.is_empty() and guard < 200.0 * Eco.ANT_HP_COST_EVERY_MOVES:
		_run(main, 1.0)
		guard += 1.0
	var orphans := 0
	for x in main.ants:
		orphans += 1 if x.nest != null else 0
	_check(main.nests.is_empty() and main.counts.nest_died == 1 and main.counts.mother_died == 1 and orphans == 0 and _frame_fail == ""
		and main.ledger_total() == main.initial_total,
		"when the units starve and the store is empty the mother starves and the nest is gone; nothing is lost from the ledger"
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))


# ------------------------------------------------------------------ soil cap and the tier-three stand-in (ECO-011)

func _soil_cap() -> void:
	var cap := Eco.SOIL_NUTRIENT_MAX
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var left := Vector2i(1, 1)
	var right := Vector2i(3, 1)
	var g := _grid(["#####", "#.o.#", "#####"], ["00000", "01010", "00000"])
	g.add_nutrient(left, cap - 1)
	_check(g.room(left) == 0 and g.room(right) == cap - 1 and g.room(Vector2i(2, 1)) == 0 and g.room(Vector2i(0, 0)) == 0,
		"a soil block has room up to %d; open cells and rock have none" % cap)
	var ok := true
	for i in 20:
		var res := Rules.resolve_ecology(3, Vector2i(2, 1), g, rng)
		ok = ok and res.action == "release" and res.carried == 1
	_check(ok and g.nutrient(left) == cap and g.nutrient(right) == 41, "a moss never releases into a full block: everything goes to the one with room")
	g.add_nutrient(right, cap - 41)
	var kept := Rules.resolve_ecology(3, Vector2i(2, 1), g, rng)
	_check(kept.action == "none" and kept.carried == 3 and g.soil_total() == 2 * cap, "with every block around it full it keeps what it carries")

	var ring := ["#####", "#...#", "#.o.#", "#...#", "#####"] as Array[String]
	var none := ["00000", "00000", "00000", "00000", "00000"] as Array[String]
	var mid := Vector2i(2, 2)
	g = _grid(ring, none)
	g.add_nutrient(Vector2i(2, 3), cap)
	Rules.death_scatter(mid, 3, g, "test")
	_check(g.nutrient(Vector2i(2, 3)) == cap and g.soil_total() == cap + 3 and g.pool_total == 0, "the death rule passes over a full block")
	g = _grid(ring, none)
	Rules.death_scatter(mid, 20, g, "test")
	_check(g.soil_total() == 8 and g.pool_total == 12, "one pass of the death rule gives each block 1 point; the rest is lost to the pool")
	g = _grid(ring, none)
	Rules.death_scatter_all(mid, 20, g, "test")
	var lo := 99
	var hi := 0
	for y in range(1, 4):
		for x in range(1, 4):
			if Vector2i(x, y) != mid:
				lo = mini(lo, g.nutrient(Vector2i(x, y)))
				hi = maxi(hi, g.nutrient(Vector2i(x, y)))
	_check(g.soil_total() == 20 and g.pool_total == 0 and lo == 2 and hi == 3, "repeated passes return all of it to the soil, pass by pass (2 or 3 per block for 20)")
	for y in range(1, 4):
		for x in range(1, 4):
			g.add_nutrient(Vector2i(x, y), g.room(Vector2i(x, y)))
	Rules.death_scatter_all(mid, 5, g, "test")
	Rules.scatter(mid, 4, g, "test")
	Rules.seep(mid, 3, g, "test")
	_check(g.soil_total() == 8 * cap and g.pool_total == 12, "with every block around full, nothing is forced in: it goes to the floating pool")


# ------------------------------------------------------------------ tier-three creature, stage one (ECO-014)

func _ring_grid() -> RefCounted:
	# a three-cell tunnel with soil all round it: twelve wall blocks in a ring
	return _grid(["#######", "#.....#", "#.ooo.#", "#.....#", "#.....#", "#######"],
		["0000000", "0000000", "0000000", "0000000", "0000000", "0000000"])


func _burrower_rules() -> void:
	var g := _ring_grid()
	_check(Rules.is_wall_cell(Vector2i(3, 1), g) and Rules.is_wall_cell(Vector2i(1, 1), g) and Rules.is_wall_cell(Vector2i(5, 2), g)
		and not Rules.is_wall_cell(Vector2i(3, 4), g) and not Rules.is_wall_cell(Vector2i(3, 2), g) and not Rules.is_wall_cell(Vector2i(0, 0), g),
		"the creature's blocks are the soil that touches a tunnel, corners included; not deeper soil, open cells or rock")
	_check(Rules.burrower_windows(Vector2i(3, 1), g) == [Vector2i(0, 1)] and Rules.burrower_windows(Vector2i(1, 1), g).is_empty()
		and Rules.burrower_windows(Vector2i(1, 2), g) == [Vector2i(1, 0)],
		"it can look out only on an open cell right beside its block, not from a corner block")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var at := Vector2i(2, 1)
	var d := Vector2i.RIGHT
	var seen := {}
	var all_wall := true
	for i in 60:
		var s := Rules.burrower_step(at, d, g, rng)
		at = s.pos
		d = s.dir
		seen[at] = true
		all_wall = all_wall and s.moved and Rules.is_wall_cell(at, g)
	_check(all_wall and seen.size() == 12, "moving block to block it goes all the way round the tunnel and never leaves the blocks that touch it (%d of 12 visited)" % seen.size())
	var line := Eco.BURROWER_EAT_BELOW_HP
	var ev := Eco.BURROWER_HP_COST_EVERY_MOVES
	_check(Rules.burrower_hungry(line - 1) and not Rules.burrower_hungry(line)
		and Rules.burrower_move_hp(50, ev) == 50 - Eco.BURROWER_HP_COST and (ev == 1 or Rules.burrower_move_hp(50, ev + 1) == 50),
		"it is hungry under %d HP and loses %d HP on every %s completed move" % [line, Eco.BURROWER_HP_COST, "one" if ev == 1 else "%dth" % ev])
	var keep := Eco.BURROWER_KEEP
	_check(Rules.burrower_drops(keep + 1, 1) and not Rules.burrower_drops(keep, 99) and not Rules.burrower_drops(50, 0),
		"it leaves 1 point in a block it moves out of while it carries more than %d and the block has room" % keep)
	var near := Rules.cells_within(Vector2i(2, 2), 1, g)
	_check(near.size() == 2 and near.has(Vector2i(3, 2)) and Rules.cells_within(Vector2i(2, 2), 5, g).size() == 3 and Rules.cells_within(Vector2i(1, 1), 3, g).is_empty(),
		"tunnel steps are counted through open cells only")
	var half := Rules.ant_share(9, 20, 2)
	var last := Rules.ant_share(9, 20, 1)
	_check(half.carried == 4 and half.body == 10 and last.carried == 9 and last.body == 20,
		"one ant of two holds half of what the unit holds (rounded down); the last ant holds all of it")


func _burrower_node() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var g := _ring_grid()
	var b := Node2D.new()
	b.set_script(Burrower)
	b.setup(g, rng, 1, Vector2i(2, 2), 30)
	var out := {"died": -1, "gone": false, "drops": 0, "bad": ""}
	b.moved.connect(func(x: Node2D, from: Vector2i) -> void:
		if Rules.burrower_drops(x.carried, g.room(from)):
			g.add_nutrient(from, 1)
			x.carried -= 1
			out.drops += 1)
	b.died.connect(func(_x: Node2D, had: int) -> void: out.died = had)
	b.gone.connect(func(_x: Node2D) -> void: out.gone = true)
	var step := 1.0 / 60.0
	for i in int(Eco.BURROWER_DAZE * 0.9 / step):
		b.advance(step)
	_check(b.phase == Burrower.Phase.DAZE and not b.in_soil and b.cell == Vector2i(2, 2) and b.total_moves == 0,
		"hatched, it sits stunned in the open cell for %.1f s" % Eco.BURROWER_DAZE)
	var t := 0.0
	var walked := -1
	while b.alive and t < 600.0:
		b.advance(step)
		t += step
		if walked < 0 and b.in_soil:
			walked = b.total_moves
		if b.alive and b.in_soil != g.is_soil(b.cell):
			out.bad = "in_soil %s in cell %s" % [b.in_soil, b.cell]
		if b.alive and b.in_soil and not Rules.is_wall_cell(b.cell, g):
			out.bad = "in soil away from the tunnel at %s" % b.cell
	_check(walked == Eco.BURROWER_OPEN_WALK and out.bad == "", "it walks %d cells in the open, then goes into the wall beside it and stays in the blocks that touch the tunnel" % Eco.BURROWER_OPEN_WALK
		+ ("" if out.bad == "" else "  -> " + out.bad))
	var keep := Eco.BURROWER_KEEP
	_check(out.drops == 30 - keep and g.soil_total() == 30 - keep and out.died == keep and b.carried == 0,
		"it leaves 1 point in each block it moves out of until it holds %d; that is what it still has when it dies" % keep)
	var life := Eco.BURROWER_HP_INITIAL * Eco.BURROWER_HP_COST_EVERY_MOVES / Eco.BURROWER_HP_COST
	_check(not b.alive and b.total_moves == life, "with nothing to eat it starves after %d moves (%.0f s)" % [life, t])
	for i in 120:
		b.advance(step)
	_check(out.gone, "... and reports when its fade is over")
	b.free()

	# lying in wait: an ant unit comes along the tunnel and loses one ant
	g = _ring_grid()
	var a := Node2D.new()
	a.set_script(Ant)
	a.setup(g, rng, 2, Vector2i(2, 2), Vector2i.RIGHT, 9)
	a.body = 20
	b = Node2D.new()
	b.set_script(Burrower)
	b.setup(g, rng, 3, Vector2i(4, 2), 10)
	b.hp = 30
	var seen_from := [Vector2i.ZERO]
	b.sense = func(x: Node2D) -> Vector2i:
		for w: Vector2i in Rules.burrower_windows(x.cell, g):
			if a.alive and Rules.cells_within(x.cell + w, Eco.BURROWER_SIGHT, g).has(a.cell):
				seen_from[0] = w
				return w
		return Vector2i.ZERO
	b.prey_at = func(c: Vector2i) -> Node2D: return a if a.alive and a.cell == c else null
	var got := [0, 0]
	b.bit.connect(func(x: Node2D, unit: Node2D) -> void:
		got[0] += 1
		var n: int = unit.take_member()
		got[1] += n
		x.carried += n
		x.hp = mini(x.hp + Eco.BURROWER_BITE_HEAL, Eco.BURROWER_HP_MAX))
	b.enter_soil(Vector2i(3, 1))
	var waited_in: Vector2i = b.cell
	var stayed: bool = b.phase == Burrower.Phase.LURK and b.face == Vector2i(0, 1)
	t = 0.0
	while got[0] == 0 and t < 20.0:
		b.advance(step)
		a.advance(step)
		t += step
		stayed = stayed and b.cell == waited_in
	_check(stayed and got[0] == 1 and a.alive and a.members == 1 and a.ant_points().size() == 1 and got[1] == 4 + 10 and a.carried == 5 and a.body == 10
		and b.hp == 30 + Eco.BURROWER_BITE_HEAL and b.carried == 10 + 14,
		"hungry and with an ant unit near, it waits with its head out; when the unit stands in front of it, it takes one ant and that ant's share (14 of 29), and gains %d HP" % Eco.BURROWER_BITE_HEAL)
	_check(a.hp <= Rules.ant_hp_cap(1) and a.hp >= 1, "the unit lives on with one ant and one share of HP less (hp %d)" % a.hp)
	b.hp = 30                                          # still hungry, and the unit is still there
	b.prey_at = func(_c: Vector2i) -> Node2D: return a if a.alive else null
	var moves_b: int = b.total_moves
	for i in int((Eco.BURROWER_BITE_SECONDS + Eco.BURROWER_STEP_SOIL + 0.2) / step):
		b.advance(step)
	_check(got[0] == 1 and a.members == 1 and b.total_moves > moves_b and b.face == Vector2i.ZERO,
		"one ant per ambush: it draws back and moves on, even though it is still hungry and the unit has not left")

	# the last ant
	var eaten := [false]
	a.eaten.connect(func(_x: Node2D) -> void: eaten[0] = true)
	var rest: int = a.take_member()
	_check(rest == 15 and not a.alive and a.carried + a.body == 0 and eaten[0], "taking the last ant ends the unit and hands over everything it still held")
	a.free()

	# nobody comes: it gives up and moves on
	b.hp = 30
	b.sense = func(_x: Node2D) -> Vector2i: return Vector2i(0, 1) if g.is_open(b.cell + Vector2i(0, 1)) else Vector2i.ZERO
	b.prey_at = func(_c: Vector2i) -> Node2D: return null
	b._gap_left = 0                                    # the catch above made it move on; start afresh
	b.enter_soil(Vector2i(3, 1))
	var moves0: int = b.total_moves
	var waits0: int = b.waits
	t = 0.0
	while b.total_moves == moves0 and t < 60.0:
		b.advance(step)
		t += step
	_check(absf(t - (Eco.BURROWER_PATIENCE + Eco.BURROWER_STEP_SOIL)) < 0.1, "with nobody coming it draws its head in after %.0f s and moves on" % Eco.BURROWER_PATIENCE)
	var until_next := -1
	t = 0.0
	while t < 60.0 and until_next < 0:
		b.advance(step)
		t += step
		if b.waits > waits0:
			until_next = b.total_moves - moves0
	_check(until_next >= Eco.BURROWER_LURK_GAP, "... and does not lie in wait again before it has moved %d blocks on (it did after %d)" % [Eco.BURROWER_LURK_GAP, until_next])
	b.free()

	# an ant unit eaten whole while it holds a moss: the moss is let go
	g = _grid(["#######", "#ooooo#", "#######"], ["0000000", "0000000", "0000000"])
	var m := Node2D.new()
	m.set_script(Moss)
	m.setup(g, rng, 4, Vector2i(2, 1), Vector2i.RIGHT, 2)
	a = Node2D.new()
	a.set_script(Ant)
	a.find_prey = func(c: Vector2i) -> Dictionary:
		return {"node": m, "kind": "moss"} if m.alive and not m.held and m.pos.distance_to(Spec.center(c)) < Eco.ANT_REACH else {}
	a.setup(g, rng, 5, Vector2i(1, 1), Vector2i.RIGHT, 0)
	t = 0.0
	while a.phase != Ant.Phase.EAT and t < 10.0:
		a.advance(step)
		t += step
	var was_held: bool = m.held
	a.take_member()
	a.take_member()
	var moves_m: int = m.total_moves
	for i in 60 * 3:
		m.advance(step)
	_check(was_held and not a.alive and m.alive and not m.held and m.total_moves > moves_m and g.is_open(m.cell),
		"when the unit holding a moss is eaten whole, the moss is let go and crawls on")
	a.free()
	m.free()


func _scene_burrower(main: Node) -> void:
	main.load_map("small")
	var c := Vector2i(1, 4)
	main.grid.add_nutrient(c, 30)
	main.initial_total += 30
	_frame_fail = ""
	var dug: bool = main.do_dig(c, true)
	var ok: bool = dug and main.burrowers.size() == 1 and main.mosses.is_empty() and main.ants.is_empty()
	_check(ok and main.burrowers[0].carried == 30 and main.counts.born_burrower == 1 and main.ledger_total() == main.initial_total,
		"digging soil holding 30 hatches one tier-three creature that takes all of it; nothing else hatches")
	if not ok:
		return
	var b: Node2D = main.burrowers[0]
	var guard := 0.0
	while not b.in_soil and guard < 30.0:
		_run(main, 0.25)
		guard += 0.25
	_check(b.in_soil and Rules.is_wall_cell(b.cell, main.grid) and _frame_fail == "", "it goes into the soil beside the tunnel (after %.1f s)" % guard
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))
	var soil0: int = main.grid.soil_total()
	_run(main, 30.0)
	_check(main.counts.spread > 0 and main.grid.soil_total() == soil0 + main.counts.spread and b.carried == 30 - main.counts.spread and _frame_fail == "",
		"moving through the soil it leaves nutrient behind (%d points in 30 s) and the ledger still adds up" % main.counts.spread
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# dug out by the player
	guard = 0.0
	while not (b.in_soil and main.grid.can_dig(b.cell) and b.phase == Burrower.Phase.TUNNEL) and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
	var where: Vector2i = b.cell
	main.do_dig(where, true)
	_check(main.counts.dug_out == 1 and not b.in_soil and b.cell == where and b.phase == Burrower.Phase.DAZE and main.grid.is_open(where),
		"digging the block it is in leaves it sitting stunned in the open, in that cell")
	_run(main, 20.0)
	_check(b.in_soil and _frame_fail == "", "... and it finds its way back into the soil" + ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# an ant unit near it: it lies in wait and takes one
	b.hp = 20
	var a: Node2D = main._new_ant(Vector2i(4, 4), 9)
	main.initial_total += 9
	guard = 0.0
	while main.counts.burrower_bites == 0 and guard < 600.0:
		if a.alive:
			a.hp = Rules.ant_hp_cap(a.members)        # keep the test about the creature, not about hunger
		elif main.ants_alive() == 0:
			a = main._new_ant(Vector2i(4, 4), 9)
			main.initial_total += 9
		b.hp = mini(b.hp, 20)
		_run(main, 0.25)
		guard += 0.25
	_check(main.counts.burrower_bites >= 1 and b.bites >= 1 and b.hp > 20 and _frame_fail == "" and main.ledger_total() == main.initial_total,
		"in the scene it takes an ant from a unit that comes past (after %.0f s; hp %d, carries %d)" % [guard, b.hp, b.carried]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# starving: everything goes back to the soil
	for x in main.ants:
		if x.alive:
			x.hp = 1
	var pool0: int = main.grid.pool_total
	guard = 0.0
	while main.burrowers_alive() > 0 and guard < 900.0:
		b.sense = Callable()                          # no more waiting: let it walk itself out
		_run(main, 1.0)
		guard += 1.0
	_run(main, 2.0)
	_check(main.burrowers.is_empty() and main.counts.burrower_died == 1 and main.grid.pool_total == pool0
		and main.ledger_total() == main.initial_total and _frame_fail == "",
		"when it starves everything it held is back in the soil around it and the ledger still adds up"
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))


## ECO-016: den and egg, the pure rules (a trial of the second draft of DES-002).
func _den_rules() -> void:
	var layout: Array[String] = [
		"###########",
		"#.........#",
		"#.........#",
		"#.ooooooo.#",
		"#.........#",
		"#.........#",
		"#.........#",
		"###########",
	]
	var amounts: Array[String] = [
		"00000000000",
		"00000000000",
		"00000000000",
		"00000000000",
		"00000000000",
		"00007000000",
		"00000000000",
		"00000000000",
	]
	var g := _grid(layout, amounts)
	var den := Vector2i(4, 5)
	var door := Vector2i(4, 4)
	_check(Rules.den_block(den, g) and Rules.den_block(Vector2i(4, 1), g) and not Rules.den_block(door, g)
		and not Rules.den_block(Vector2i(4, 3), g) and not Rules.den_block(Vector2i(0, 0), g),
		"a den can be dug only in soil that touches no tunnel, not even at a corner")
	_check(Rules.den_site(door, g, []) == den and Rules.den_site(Vector2i(1, 3), g, []) == Vector2i(-1, -1),
		"... and only in such a block right beside the one the creature is in")
	var sp := Eco.BURROWER_DEN_SPACING
	_check(Rules.den_far_enough(den, [den + Vector2i(sp, 0)]) and not Rules.den_far_enough(den, [den + Vector2i(sp - 1, 0)])
		and not Rules.den_far_enough(den, [den + Vector2i(2, sp - 1)]) and Rules.den_site(door, g, [den + Vector2i(sp - 1, 0)]) == Vector2i(-1, -1),
		"no den is dug nearer than %d cells to another one" % sp)
	var thin := _grid(["#########", "#.......#", "#.ooooo.#", "#.......#", "#.......#", "#.ooooo.#", "#.......#", "#########"],
		["000000000", "000000000", "000000000", "000000000", "000000000", "000000000", "000000000", "000000000"])
	var none := true
	for x in range(1, 8):
		none = none and Rules.den_site(Vector2i(x, 3), thin, []) == Vector2i(-1, -1) and Rules.den_site(Vector2i(x, 4), thin, []) == Vector2i(-1, -1)
	_check(none, "soil two blocks thick between two tunnels has no room for a den")

	var field := Rules.den_field(den, g)
	_check(Rules.den_doors(den, g) == [door] and field.size() == 20 and field[door] == 0 and field[Vector2i(1, 4)] == 3
		and field[Vector2i(1, 3)] == 4 and field[Vector2i(4, 2)] == 8 and not field.has(Vector2i(4, 6)),
		"a den's door is the wall block beside it; distances from it run from wall block to wall block, round the tunnel")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var s1 := Rules.burrower_step_home(Vector2i(8, 4), Vector2i.RIGHT, field, rng, true)
	var s2 := Rules.burrower_step_home(Vector2i(4, 2), Vector2i.RIGHT, field, rng, false)
	_check(s1.moved and s1.pos == Vector2i(7, 4) and s2.moved and int(field[s2.pos]) == 7,
		"heading home, or further out than it stays, it goes one block nearer the door")
	var at := door
	var d := Vector2i.RIGHT
	var seen := {}
	var inside := true
	for i in 60:
		var st := Rules.burrower_step_home(at, d, field, rng, false)
		at = st.pos
		d = st.dir
		seen[at] = true
		inside = inside and st.moved and int(field[at]) <= Eco.BURROWER_DEN_RANGE
	var want := 0
	for c: Vector2i in field:
		want += 1 if int(field[c]) <= Eco.BURROWER_DEN_RANGE else 0
	_check(inside and seen.size() == want, "otherwise it wanders over the blocks within %d of the door and no further (%d of %d visited)" % [Eco.BURROWER_DEN_RANGE, seen.size(), want])

	var got: int = g.make_den(den)
	_check(got == 7 and g.is_den(den) and not g.is_soil(den) and not g.is_open(den) and g.nutrient(den) == 0 and g.room(den) == 0
		and not g.has_nutrient(den) and not g.can_dig(den) and g.make_den(den) == -1 and g.soil_total() == 0,
		"a den is neither soil nor tunnel: it holds nothing, takes nothing and cannot be dug; what the block held is handed to the caller")
	_check(not Rules.is_wall_cell(den, g) and not Rules.den_breached(den, g) and Rules.den_doors(den, g) == [door] and Rules.den_site(door, g, []) == Vector2i(-1, -1),
		"... and it is no block a creature can be in, nor one to dig a second den in")
	g.dig_out(door)
	_check(Rules.den_breached(den, g) and not g.can_dig(den), "once a block right beside it is dug, the den touches a tunnel")
	g.open_den(den)
	_check(g.is_open(den) and not g.is_den(den), "... and is turned into an open cell")
	g.reset()
	_check(g.is_soil(den) and not g.is_den(den) and g.nutrient(den) == 7, "a reset puts the soil back")

	var keep := Eco.BURROWER_KEEP
	var line := Eco.BURROWER_EAT_BELOW_HP
	var weak := Eco.BURROWER_DEN_LEAVE_HP
	var full := Eco.BURROWER_EGG_FULL
	_check(Rules.burrower_settles(keep) and not Rules.burrower_settles(keep + 1) and Rules.burrower_may_lay(line) and not Rules.burrower_may_lay(line - 1)
		and Rules.burrower_leaves_den(weak - 1) and not Rules.burrower_leaves_den(weak),
		"it settles once it carries no more than %d, lays only when not hungry (%d HP or more) and gives its den up under %d HP" % [keep, line, weak])
	_check(Rules.egg_feed(keep, 0) == 0 and Rules.egg_feed(keep + 12, 0) == 12 and Rules.egg_feed(keep + 12, full - 4) == 4 and Rules.egg_feed(keep - 2, 5) == 0
		and full == Eco.PREDATOR_SOIL_MAX + 1,
		"the egg gets all its parent carries above %d, up to the %d it hatches at (what tier-three soil starts at)" % [keep, full])
	var r := Eco.BURROWER_LAY_CLEAR
	_check(Rules.den_crowded(den, [den + Vector2i(r, 0)]) and Rules.den_crowded(den, [den + Vector2i(-2, r)]) and not Rules.den_crowded(den, [den + Vector2i(r + 1, 0)])
		and not Rules.den_crowded(den, []) and r == Eco.BURROWER_DEN_RANGE + 1,
		"another creature within %d cells of the den keeps its keeper from laying (the same distance in both trials)" % r)

	# ECO-017: the second trial, where it does not stay by its den
	_check(Rules.burrower_goes_home(true, keep + 1, 1) and not Rules.burrower_goes_home(true, keep, Eco.BURROWER_HP_MAX)
		and Rules.burrower_goes_home(false, 0, line) and not Rules.burrower_goes_home(false, keep + 9, line - 1),
		"it has something to do at its den when there is an egg and it carries more than %d, or no egg and it is not hungry" % keep)
	var h1 := Rules.burrower_step_roaming(Vector2i(4, 2), Vector2i.RIGHT, field, true)
	var h2 := Rules.burrower_step_roaming(Vector2i(4, 2), Vector2i.RIGHT, field, false)
	var h3 := Rules.burrower_step_roaming(door, Vector2i.RIGHT, field, true)
	_check(h1.get("moved", false) and int(field[h1.pos]) == 7 and h2.is_empty() and h3.is_empty(),
		"not staying by its den, it goes one block nearer the door from however far when it has something to do there; otherwise the den decides nothing")


## ECO-016: den and egg in the scene.
func _scene_den(main: Node) -> void:
	main.load_map("small")
	_frame_fail = ""
	var keep := Eco.BURROWER_KEEP
	var full := Eco.BURROWER_EGG_FULL
	var line := Eco.BURROWER_EAT_BELOW_HP
	var door := Vector2i(3, 5)
	var site := Vector2i(3, 6)
	var held: int = main.grid.nutrient(site)
	var soil0: int = main.grid.soil_total()
	var b: Node2D = main._spawn_burrower(Vector2i(3, 4), keep)
	main.initial_total += keep
	b.hp = 50                                         # hungry, so that it does not lay the moment the den is dug
	b.enter_soil(door)
	_check(b.phase == Burrower.Phase.DIG and main.dens.is_empty(), "with nothing to spare and thick soil behind its block, it starts digging a den")
	_run(main, Eco.BURROWER_DEN_SECONDS + 0.2)
	var ok: bool = main.dens.size() == 1 and main.dens[0].cell == site
	_check(ok and main.grid.is_den(site) and main.dens[0].keeper == b and b.den == main.dens[0] and main.counts.den_dug == 1
		and main.grid.soil_total() == soil0 and main.ledger_total() == main.initial_total and _frame_fail == "",
		"after %.0f s the block behind it is its den, and what the block held (%d) is in the soil around" % [Eco.BURROWER_DEN_SECONDS, held]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))
	if not ok:
		return
	var den: Node2D = main.dens[0]
	_check(not main.do_dig(site, true) and main.grid.is_den(site), "the den itself cannot be dug")

	b.hp = 50
	var far := 0
	var seen := {}
	for i in 160:
		_run(main, 0.25)
		var field: Dictionary = Rules.den_field(den.cell, main.grid)
		far = maxi(far, int(field.get(b.cell, 999)))
		seen[b.cell] = true
	_check(far <= Eco.BURROWER_DEN_RANGE and seen.size() >= 4 and b.den == den and _frame_fail == "",
		"it keeps to the wall within %d blocks of the den's door (it went as far as %d; %d blocks visited in 40 s)" % [Eco.BURROWER_DEN_RANGE, far, seen.size()]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	b.hp = line + 10
	var hp0: int = b.hp
	var guard := 0.0
	var at_door := false
	while not den.has_egg and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
		if b.phase == Burrower.Phase.LAY:
			at_door = Rules.den_doors(den.cell, main.grid).has(b.cell)
	_check(den.has_egg and den.egg == 0 and at_door and main.counts.egg_laid == 1 and b.hp <= hp0 - Eco.BURROWER_LAY_HP
		and b.hp >= hp0 - Eco.BURROWER_LAY_HP - 5 and _frame_fail == "",
		"not hungry, it walks to the door and lays an egg there, for %d HP (laid after %.1f s; hp %d -> %d)" % [Eco.BURROWER_LAY_HP, guard, hp0, b.hp]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	b.carried += 9
	main.initial_total += 9
	guard = 0.0
	while den.egg == 0 and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
	_check(den.egg > 0 and den.egg <= 9 and main.counts.egg_fed == den.egg and b.carried == keep and main.ledger_total() == main.initial_total and _frame_fail == "",
		"with something to spare it goes home and the egg gets it (%d of the 9; the rest it left in the blocks on the way)" % den.egg
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	guard = 0.0
	while main.counts.egg_hatched == 0 and guard < 180.0:
		if b.carried <= keep:
			b.carried += 12
			main.initial_total += 12
		b.hp = maxi(b.hp, 40)                         # keep this about the egg, not about hunger
		_run(main, 0.1)
		guard += 0.1
	var young: Node2D = main.burrowers[-1] if main.burrowers.size() == 2 else null
	_check(young != null and young != b and young.in_soil and young.carried == full and young.hp == Eco.BURROWER_HP_INITIAL and young.den == null
		and not den.has_egg and den.egg == 0 and main.counts.egg_hatched == 1 and main.counts.born_burrower == 1
		and main.ledger_total() == main.initial_total and _frame_fail == "",
		"at %d the egg hatches: the young one starts in the soil at the door holding all of it, and the den is empty again" % full
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))
	b.hp = line + 10
	_check(young != null and not main._burrower_may_lay(b), "while another creature is near the den its keeper does not lay again")
	if young != null:
		young.hp = 1                                  # the young one is not what the rest is about
	guard = 0.0
	while main.burrowers.size() > 1 and guard < 30.0:
		_run(main, 0.25)
		guard += 0.25

	# dug open by the player
	guard = 0.0
	while not den.has_egg and guard < 60.0:
		b.hp = maxi(b.hp, line + 6)                   # not hungry when it gets home either
		_run(main, 0.1)
		guard += 0.1
	b.carried += 8
	main.initial_total += 8
	guard = 0.0
	while den.egg == 0 and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
	var egg0: int = den.egg
	var pool0: int = main.grid.pool_total
	var opened: bool = main.do_dig(Rules.den_doors(den.cell, main.grid)[0], true)
	_check(opened and egg0 > 0 and main.dens.is_empty() and main.grid.is_open(site) and not main.grid.is_den(site) and b.den == null
		and main.counts.den_breached == 1 and main.counts.egg_broken == 1 and main.grid.pool_total == pool0 and main.ledger_total() == main.initial_total,
		"digging the block beside the den opens it: the den is gone, the egg is broken and what it held (%d) is in the soil around" % egg0)
	_run(main, 10.0)
	_check(_frame_fail == "" and b.alive, "... and its keeper carries on without a den" + ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# too weak to keep it; an empty den is taken, not dug again
	main.load_map("small")
	_frame_fail = ""
	var k: Node2D = main._spawn_burrower(Vector2i(9, 4), keep)
	main.initial_total += keep
	k.hp = 50
	k.enter_soil(Vector2i(9, 5))
	_run(main, Eco.BURROWER_DEN_SECONDS + 0.2)
	if main.dens.size() != 1:
		_check(false, "a second creature digs its den on the other side of the map")
		return
	var den2: Node2D = main.dens[0]
	guard = 0.0
	while not den2.has_egg and guard < 60.0:
		k.hp = maxi(k.hp, line + 6)
		_run(main, 0.1)
		guard += 0.1
	k.carried += 6
	main.initial_total += 6
	guard = 0.0
	while den2.egg == 0 and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
	var lost: int = den2.egg
	var soil1: int = main.grid.soil_total()
	k.hp = Eco.BURROWER_DEN_LEAVE_HP - 1
	guard = 0.0
	while k.den != null and guard < 30.0:
		_run(main, 0.1)
		guard += 0.1
	_check(lost > 0 and k.den == null and den2.keeper == null and not den2.has_egg and main.counts.den_left == 1 and main.counts.egg_lost == 1
		and main.dens.size() == 1 and main.grid.is_den(den2.cell) and main.grid.soil_total() == soil1 + lost
		and main.ledger_total() == main.initial_total and _frame_fail == "",
		"too weak, it gives the den up: the den stays, empty, and what its egg held (%d) is in the soil around" % lost
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))
	_run(main, 3.0)
	_check(den2.keeper == null and k.alive, "... and it does not take the den back while it is that weak")
	guard = 0.0
	while den2.keeper == null and guard < 240.0:
		k.hp = 50
		_run(main, 0.25)
		guard += 0.25
	_check(den2.keeper == k and k.den == den2 and main.counts.den_taken == 1 and main.counts.den_dug == 1 and main.dens.size() == 1 and _frame_fail == "",
		"a creature without a den that comes past an empty one takes it instead of digging another (after %.0f s)" % guard
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))


## ECO-017: the second trial. A creature with a den roams as one without and only walks
## home to lay or to feed its egg.
func _scene_den_roaming(main: Node) -> void:
	main.load_map("small")
	_frame_fail = ""
	var keep := Eco.BURROWER_KEEP
	var line := Eco.BURROWER_EAT_BELOW_HP
	var door := Vector2i(3, 5)
	var b: Node2D = main._spawn_burrower(Vector2i(3, 4), keep)
	main.initial_total += keep
	b.hp = 50                                         # hungry: nothing to do at the den yet
	b.enter_soil(door)
	_run(main, Eco.BURROWER_DEN_SECONDS + 0.2)
	if main.dens.size() != 1 or b.den != main.dens[0]:
		_check(false, "the creature of the second trial digs its den as before")
		return
	var den: Node2D = main.dens[0]
	var far := 0
	var seen := {}
	for i in 240:
		b.hp = 50
		_run(main, 0.25)
		far = maxi(far, int(Rules.den_field(den.cell, main.grid).get(b.cell, -1)))
		seen[b.cell] = true
	_check(not b.stays_by_den and far > Eco.BURROWER_DEN_RANGE + 2 and b.den == den and den.keeper == b and not den.has_egg and main.counts.den_left == 0 and _frame_fail == "",
		"not staying by its den, it roams the wall as a creature without one does and the den is still its own (it went %d blocks from the door, %d visited in 60 s)" % [far, seen.size()]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# not hungry: home from wherever it is, and an egg
	var from := int(Rules.den_field(den.cell, main.grid).get(b.cell, -1))
	var guard := 0.0
	var at_door := false
	while not den.has_egg and guard < 90.0:
		b.hp = maxi(b.hp, line + 6)                   # not hungry when it gets there either
		_run(main, 0.1)
		guard += 0.1
		if b.phase == Burrower.Phase.LAY:
			at_door = Rules.den_doors(den.cell, main.grid).has(b.cell)
	_check(den.has_egg and at_door and main.counts.egg_laid == 1 and guard <= (from + 2) * Eco.BURROWER_STEP_SOIL + Eco.BURROWER_LAY_SECONDS + 1.0 and _frame_fail == "",
		"not hungry, it walks straight home from %d blocks away and lays (%.1f s)" % [from, guard]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# hungry again, it roams; with enough to spare it comes back and the egg gets what is left
	guard = 0.0
	far = 0
	while far <= Eco.BURROWER_DEN_RANGE + 2 and guard < 120.0:
		b.hp = 50
		_run(main, 0.25)
		guard += 0.25
		far = int(Rules.den_field(den.cell, main.grid).get(b.cell, -1))
	var give := far + 6
	b.carried += give
	main.initial_total += give
	guard = 0.0
	while den.egg == 0 and guard < 90.0:
		b.hp = 50
		_run(main, 0.1)
		guard += 0.1
	_check(far > Eco.BURROWER_DEN_RANGE + 2 and den.egg > 0 and den.egg <= give and main.counts.egg_fed == den.egg and b.carried == keep
		and main.ledger_total() == main.initial_total and _frame_fail == "",
		"with %d to spare, %d blocks from home, it walks back and the egg gets what it has not left on the way (%d)" % [give, far, den.egg]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# too little to spare for the way: it never gets there with it, and stops heading home
	guard = 0.0
	far = 0
	while far <= Eco.BURROWER_DEN_RANGE + 2 and guard < 120.0:
		b.hp = 50
		_run(main, 0.25)
		guard += 0.25
		far = int(Rules.den_field(den.cell, main.grid).get(b.cell, -1))
	var egg0: int = den.egg
	b.carried += 2
	main.initial_total += 2
	_run(main, 3.0 * Eco.BURROWER_STEP_SOIL + 0.5)
	_check(far > Eco.BURROWER_DEN_RANGE + 2 and b.carried == keep and den.egg == egg0 and b.den == den and main.ledger_total() == main.initial_total and _frame_fail == "",
		"with only 2 to spare that far out, both are left in the blocks on the way and the egg gets nothing"
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# the switch works on creatures that are already there
	guard = 0.0
	far = 0
	while far <= Eco.BURROWER_DEN_RANGE and guard < 120.0:
		b.hp = 50
		_run(main, 0.25)
		guard += 0.25
		far = int(Rules.den_field(den.cell, main.grid).get(b.cell, -1))
	main.stay_by_den = true
	var told: bool = b.stays_by_den
	_run(main, (far + 2) * Eco.BURROWER_STEP_SOIL)
	var back := int(Rules.den_field(den.cell, main.grid).get(b.cell, -1))
	var inside := true
	for i in 80:
		b.hp = 50
		_run(main, 0.25)
		inside = inside and int(Rules.den_field(den.cell, main.grid).get(b.cell, 999)) <= Eco.BURROWER_DEN_RANGE
	main.stay_by_den = false
	_check(far > Eco.BURROWER_DEN_RANGE and told and not b.stays_by_den and back <= Eco.BURROWER_DEN_RANGE and inside and b.den == den and _frame_fail == "",
		"switched back to the first trial while %d blocks out, it comes back within %d of the door and stays there" % [far, Eco.BURROWER_DEN_RANGE]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))


## ECO-018: the rules of the third trial, where dens are shared and an egg hatches by itself.
func _shared_den_rules() -> void:
	var keep := Eco.BURROWER_KEEP
	var line := Eco.BURROWER_EAT_BELOW_HP
	var reach := Eco.BURROWER_DEN_REACH
	var sp := Eco.BURROWER_DEN_SPACING
	var clear := Eco.BURROWER_LAY_CLEAR
	_check(Rules.burrower_ready(true, line, keep + 1) and not Rules.burrower_ready(false, line, keep + 1)
		and not Rules.burrower_ready(true, line - 1, keep + 1) and not Rules.burrower_ready(true, line, keep),
		"ready to lay: it has eaten since it was born or last laid, is not hungry and carries more than %d" % keep)
	_check(Rules.egg_takes(keep + 7) == 7 and Rules.egg_takes(keep) == 0 and Rules.egg_takes(keep - 3) == 0
		and Rules.egg_takes(keep + 90) == Eco.BURROWER_EGG_FULL,
		"the egg takes what its parent carries above %d, up to %d" % [keep, Eco.BURROWER_EGG_FULL])
	var wide := 2 * maxi(sp, reach) + 12
	var soil_row := "#" + ".".repeat(wide - 2) + "#"
	var layout: Array[String] = ["#".repeat(wide), soil_row, soil_row, "#." + "o".repeat(wide - 4) + ".#", soil_row, soil_row, soil_row, "#".repeat(wide)]
	var zeros: Array[String] = []
	for i in layout.size():
		zeros.append("0".repeat(wide))
	var g := _grid(layout, zeros)
	var den := Vector2i(4, 5)
	var door := Vector2i(4, 4)
	g.make_den(den)
	var near := Rules.den_field(den, g, 3)
	var all := Rules.den_field(den, g)
	_check(near.size() == 7 and near[door] == 0 and near[Vector2i(7, 4)] == 3 and not near.has(Vector2i(8, 4)) and all[Vector2i(8, 4)] == 4 and all.size() > near.size(),
		"the steps to a den's door can be counted only as far as asked (%d blocks within 3, %d in all)" % [near.size(), all.size()])
	var dens: Array[Vector2i] = [den]
	var nobody: Array[Vector2i] = []
	var no_dens: Array[Vector2i] = []
	var n1 := Rules.den_nearest(Vector2i(10, 4), g, dens, reach)
	var n2 := Rules.den_nearest(Vector2i(4 + reach + 1, 4), g, dens, reach)
	_check(not n1.is_empty() and n1.den == den and n1.steps == 6 and n2.is_empty(), "the nearest empty den counts only within %d wall blocks" % reach)
	var far_x := 4 + maxi(sp, reach + 1)
	var p_lay := Rules.den_plan(door, Vector2i.RIGHT, g, dens, dens, nobody)
	var crowd: Array[Vector2i] = [den + Vector2i(clear, 0)]
	var p_crowd := Rules.den_plan(door, Vector2i.RIGHT, g, dens, dens, crowd)
	_check(p_lay.get("lay", Vector2i(-1, -1)) == den and p_crowd.is_empty(),
		"ready at the door of an empty den, it lays there, unless another creature is within %d cells of the den" % clear)
	var p_step := Rules.den_plan(Vector2i(10, 4), Vector2i.RIGHT, g, dens, dens, nobody)
	_check(p_step.has("step") and p_step.step.moved and p_step.step.pos == Vector2i(9, 4), "with an empty den within reach it goes one block nearer its door")
	var p_dig := Rules.den_plan(Vector2i(far_x, 4), Vector2i.RIGHT, g, dens, dens, nobody)
	var p_first := Rules.den_plan(Vector2i(20, 4), Vector2i.RIGHT, g, no_dens, no_dens, nobody)
	_check(p_dig.get("dig", Vector2i(-1, -1)) == Vector2i(far_x, 5) and p_first.get("dig", Vector2i(-1, -1)) == Vector2i(20, 5),
		"with no empty den within reach it digs one right behind its block")
	var p_full := Rules.den_plan(Vector2i(6, 4), Vector2i.RIGHT, g, dens, no_dens, nobody)
	var beside: Array[Vector2i] = [Vector2i(far_x + 1, 5)]
	var p_near := Rules.den_plan(Vector2i(far_x, 4), Vector2i.RIGHT, g, dens, dens, beside)
	_check(p_full.is_empty() and p_near.is_empty(),
		"... but not within %d cells of another den (so not beside one that holds an egg), and not while another creature is near the spot" % sp)


## ECO-018: the third trial in the scene. Dens are shared and an egg hatches by itself.
func _scene_den_shared(main: Node) -> void:
	var keep := Eco.BURROWER_KEEP
	var line := Eco.BURROWER_EAT_BELOW_HP
	var door := Vector2i(3, 5)
	var site := Vector2i(3, 6)

	# not ready until it has eaten: no den, and it drops what it has to spare as before
	main.load_map("small")
	_frame_fail = ""
	var a: Node2D = main._spawn_burrower(Vector2i(3, 4), keep + 9)
	main.initial_total += keep + 9
	a.hp = line + 10
	a.enter_soil(door)
	var idle: bool = a.phase != Burrower.Phase.DIG
	_run(main, 4.0 * Eco.BURROWER_STEP_SOIL + 0.2)
	_check(idle and not a.fed and main.dens.is_empty() and a.carried == keep + 9 - 4 and _frame_fail == "",
		"a creature that has not eaten since it was born is not ready to lay: it digs no den and drops what it has to spare as before (it carries %d)" % a.carried
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# ready: it digs a den that is nobody's, and lays what it has to spare
	main.load_map("small")
	_frame_fail = ""
	var soil0: int = main.grid.soil_total()
	var b: Node2D = main._spawn_burrower(Vector2i(3, 4), keep + 9)
	main.initial_total += keep + 9
	b.fed = true
	b.hp = line + 10
	b.enter_soil(door)
	_check(b.phase == Burrower.Phase.DIG and main.dens.is_empty(), "ready to lay and with no den near, it starts digging one behind its block")
	_run(main, Eco.BURROWER_DEN_SECONDS + 0.2)
	var ok: bool = main.dens.size() == 1 and main.dens[0].cell == site
	_check(ok and main.dens[0].keeper == null and b.den == null and main.grid.is_den(site) and main.counts.den_dug == 1 and b.phase == Burrower.Phase.LAY
		and b.carried == keep + 9 and main.grid.soil_total() == soil0 and _frame_fail == "",
		"the den it dug is nobody's, and it goes straight on to lay at its door" + ("" if _frame_fail == "" else "  -> " + _frame_fail))
	if not ok:
		return
	var den: Node2D = main.dens[0]
	_run(main, Eco.BURROWER_LAY_SECONDS + 0.2)
	_check(den.has_egg and den.egg == 9 and b.carried == keep and b.hp == line + 10 - Eco.BURROWER_LAY_HP and not b.fed and main.counts.egg_laid == 1
		and main.ledger_total() == main.initial_total and _frame_fail == "",
		"the egg takes all it had to spare (9); laying costs %d HP, and it must eat again before it lays another" % Eco.BURROWER_LAY_HP
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# another ready creature beside the den: one egg to a den, and no second den this near
	var c: Node2D = main._spawn_burrower(Vector2i(3, 4), keep + 4)
	main.initial_total += keep + 4
	c.fed = true
	c.hp = line + 10
	c.enter_soil(door)
	_check(main._burrower_den_plan(c).is_empty() and c.phase != Burrower.Phase.LAY and c.phase != Burrower.Phase.DIG,
		"a den holds one egg: another creature that is ready neither lays there nor digs a second den so near")
	c.hp = 1                                          # it is not what the rest is about
	b.hp = 1                                          # nor is the parent: its death must not touch the egg
	_run(main, Eco.BURROWER_HATCH_SECONDS - 2.0)
	_check(den.has_egg and den.egg == 9 and main.burrowers.is_empty() and main.counts.egg_lost == 0 and main.counts.burrower_died == 2 and _frame_fail == "",
		"its parent dies: the egg stays where it is" + ("" if _frame_fail == "" else "  -> " + _frame_fail))
	_run(main, 2.5)
	var young: Node2D = main.burrowers[0] if main.burrowers.size() == 1 else null
	_check(young != null and young.in_soil and young.cell == door and young.carried == 9 and young.hp == Eco.BURROWER_HP_INITIAL and not young.fed and young.den == null
		and not den.has_egg and den.egg == 0 and main.counts.egg_hatched == 1 and main.counts.born_burrower == 2
		and main.ledger_total() == main.initial_total and _frame_fail == "",
		"after %.0f s the egg hatches by itself: the young one starts in the soil at the den's door holding what the egg held, and the den is empty again" % Eco.BURROWER_HATCH_SECONDS
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# an empty den within reach is used again, and what it has to spare is not dropped on the way
	if young != null:
		young.hp = 1
	_run(main, 6.0)
	var far := Vector2i(9, 5)
	var steps := int(Rules.den_field(den.cell, main.grid).get(far, -1))
	var e: Node2D = main._spawn_burrower(Vector2i(9, 4), keep + 7)
	main.initial_total += keep + 7
	e.fed = true
	e.hp = line + 20
	e.enter_soil(far)
	var guard := 0.0
	while not den.has_egg and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
	_check(steps > 4 and steps <= Eco.BURROWER_DEN_REACH and den.has_egg and den.egg == 7 and e.carried == keep and main.dens.size() == 1 and main.counts.den_dug == 1
		and guard <= (steps + 1) * Eco.BURROWER_STEP_SOIL + Eco.BURROWER_LAY_SECONDS + 1.0 and main.ledger_total() == main.initial_total and _frame_fail == "",
		"ready, %d blocks from an empty den, it walks there and lays in it instead of digging another, and drops nothing on the way (%.1f s; the egg holds %d)" % [steps, guard, den.egg]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# dug open by the player: the egg is broken and what it held goes back to the soil
	var egg0: int = den.egg
	var pool0: int = main.grid.pool_total
	var opened: bool = main.do_dig(door, true)
	_check(opened and egg0 == 7 and main.dens.is_empty() and main.grid.is_open(site) and main.counts.den_breached == 1 and main.counts.egg_broken == 1
		and main.grid.pool_total == pool0 and main.ledger_total() == main.initial_total,
		"digging the block beside a shared den opens it: the den is gone, the egg is broken and what it held (%d) is in the soil around" % egg0)
	_run(main, 6.0)
	_check(_frame_fail == "" and e.alive, "... and the creature that stood at its door carries on" + ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# the switch between the trials, thrown while an egg lies in a den
	main.load_map("small")
	_frame_fail = ""
	var f: Node2D = main._spawn_burrower(Vector2i(3, 4), keep + 6)
	main.initial_total += keep + 6
	f.fed = true
	f.hp = line + 10
	f.enter_soil(door)
	_run(main, Eco.BURROWER_DEN_SECONDS + Eco.BURROWER_LAY_SECONDS + 0.4)
	var had_egg: bool = main.dens.size() == 1 and main.dens[0].has_egg and main.dens[0].egg == 6
	var soil1: int = main.grid.soil_total()
	main.shared_dens = false
	var told: bool = not f.shared_dens
	var lost: bool = main.dens.size() == 1 and not main.dens[0].has_egg and main.grid.soil_total() == soil1 + 6 and main.counts.egg_lost == 1
	_run(main, 2.0)
	var clean := _frame_fail
	main.shared_dens = true
	_run(main, 1.0)
	_check(had_egg and told and lost and f.shared_dens and f.den == null and clean == "" and _frame_fail == "" and main.ledger_total() == main.initial_total,
		"switched to dens of their own while an egg lies in a shared den, the egg is lost, what it held (6) returns to the soil and the den stays; switched back, nobody keeps a den"
		+ ("" if clean + _frame_fail == "" else "  -> " + clean + _frame_fail))


## ECO-019: where a young one comes out of the wall.
func _young_rules() -> void:
	var layout: Array[String] = [
		"###########",
		"#.........#",
		"#.........#",
		"#.ooooooo.#",
		"#.........#",
		"#.........#",
		"#.........#",
		"###########",
	]
	var zeros: Array[String] = []
	for i in layout.size():
		zeros.append("0".repeat(11))
	var g := _grid(layout, zeros)
	var den := Vector2i(4, 5)
	var door := Vector2i(4, 4)
	var e1 := Rules.den_exit(den, door, g)
	_check(e1.get("door", Vector2i(-1, -1)) == door and e1.get("out", Vector2i(-1, -1)) == Vector2i(4, 3),
		"the young one comes out through the den's door into the tunnel cell right beside it")
	var corner := Vector2i(1, 5)
	var e2 := Rules.den_exit(corner, Vector2i(1, 4), g)
	_check(Rules.den_block(corner, g) and Rules.den_doors(corner, g) == [Vector2i(1, 4)] and Rules.burrower_windows(Vector2i(1, 4), g).is_empty() and e2.is_empty(),
		"a door that touches the tunnel only at a corner lets nothing out: that young one starts in the soil")


## ECO-019: a young one out in a tunnel, and the ants that meet it.
func _young_node() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var rows: Array[String] = ["#######", "#.....#", "#ooooo#", "#.....#", "#######"]
	var zeros: Array[String] = ["0000000", "0000000", "0000000", "0000000", "0000000"]
	var g := _grid(rows, zeros)
	var step := 1.0 / 60.0
	var b := Node2D.new()
	b.set_script(Burrower)
	b.setup(g, rng, 1, Vector2i(2, 2), 9)
	var out := {"taken": 0, "settled": 0, "gone": 0}
	b.taken.connect(func(_x: Node2D) -> void: out.taken += 1)
	b.settled.connect(func(_x: Node2D) -> void: out.settled += 1)
	var plain: bool = not b.catchable()
	b.young = true
	_check(plain and b.catchable() and b.phase == Burrower.Phase.DAZE, "ants can catch a young one out in the tunnel, not a creature the player dug out")
	b.hold(Spec.center(Vector2i(3, 2)))
	for i in 120:
		b.advance(step)
	var hp0: int = b.hp
	_check(b.held and b.phase == Burrower.Phase.HELD and b.cell == Vector2i(3, 2) and b.total_moves == 0 and not b.catchable()
		and b.bitten(10) == -1 and b.hp == hp0 - 10 and b.alive,
		"caught, it is held where the ants stand, goes nowhere and loses HP to their bites")
	b.release()
	var freed: bool = not b.held and b.alive and b.phase != Burrower.Phase.HELD
	var t := 0.0
	while not b.in_soil and t < 30.0:
		b.advance(step)
		t += step
	_check(freed and b.in_soil and not b.young and out.settled == 1 and not b.catchable(), "let go, it carries on, and once it is in the soil it is young no longer (%.1f s)" % t)
	b.free()

	b = Node2D.new()
	b.set_script(Burrower)
	b.setup(g, rng, 2, Vector2i(2, 2), 9)
	b.young = true
	b.taken.connect(func(_x: Node2D) -> void: out.taken += 1)
	b.gone.connect(func(_x: Node2D) -> void: out.gone += 1)
	b.hold(Spec.center(Vector2i(2, 2)))
	var got: int = b.bitten(Eco.BURROWER_HP_INITIAL)
	for i in 120:
		b.advance(step)
	_check(got == 9 and not b.alive and b.carried == 0 and out.taken == 1 and b.phase == Burrower.Phase.DEAD and b.bitten(5) == -1 and out.gone == 1,
		"bitten to death, it hands what it held (9) to whoever bit it and fades")
	b.free()

	# a hungry ant unit comes along the tunnel while it sits stunned
	var y := Node2D.new()
	y.set_script(Burrower)
	y.setup(g, rng, 3, Vector2i(3, 2), 9)
	y.young = true
	var a := Node2D.new()
	a.set_script(Ant)
	a.find_prey = func(c: Vector2i) -> Dictionary:
		return {"node": y, "kind": "young"} if y.catchable() and y.pos.distance_to(Spec.center(c)) < Eco.ANT_REACH else {}
	a.setup(g, rng, 4, Vector2i(2, 2), Vector2i.RIGHT, 0)
	var meal := [0, 0, ""]
	a.ate.connect(func(_x: Node2D, k: String, gained: int, _o: int) -> void: meal[0] += 1; meal[1] = gained; meal[2] = k)
	var caught := -1.0
	var done := -1.0
	t = 0.0
	while t < 14.0:
		a.advance(step)
		y.advance(step)
		t += step
		if caught < 0.0 and y.held:
			caught = t
		if done < 0.0 and not y.alive:
			done = t
	var rounds := ceili(float(Eco.BURROWER_HP_INITIAL) / Rules.ant_bite_damage(2))
	_check(caught > 0.0 and meal[0] == 1 and meal[2] == "young" and meal[1] == 9 and a.carried == 9 and not y.alive and a.alive
		and absf((done - caught) - rounds * Eco.ANT_BITE_SECONDS) < 0.1,
		"a hungry ant unit that meets a young one holds it and eats it as it does a moss: %d rounds of %.1f s, and the 9 it held go to the unit" % [rounds, Eco.ANT_BITE_SECONDS])
	a.free()
	y.free()

	# an ant unit that is not hungry walks past
	y = Node2D.new()
	y.set_script(Burrower)
	y.setup(g, rng, 5, Vector2i(3, 2), 9)
	y.young = true
	a = Node2D.new()
	a.set_script(Ant)
	a.find_prey = func(c: Vector2i) -> Dictionary:
		return {"node": y, "kind": "young"} if y.catchable() and y.pos.distance_to(Spec.center(c)) < Eco.ANT_REACH else {}
	a.setup(g, rng, 6, Vector2i(2, 2), Vector2i.RIGHT, 0)
	a.hp = Eco.ANT_EAT_BELOW_HP + 10
	var touched := false
	t = 0.0
	while t < 4.0:
		a.advance(step)
		y.advance(step)
		t += step
		touched = touched or y.held
	_check(not touched and y.alive and a.meals == 0, "an ant unit that is not hungry leaves it alone")
	a.free()
	y.free()


## ECO-019: the fourth trial in the scene. A young one comes out of the wall when its egg
## hatches, and a hungry ant unit that meets it there eats it.
func _scene_young(main: Node) -> void:
	var keep := Eco.BURROWER_KEEP
	var line := Eco.BURROWER_EAT_BELOW_HP
	var door := Vector2i(3, 5)
	var out_cell := Vector2i(3, 4)
	main.load_map("small")
	_frame_fail = ""
	var b: Node2D = main._spawn_burrower(Vector2i(3, 4), keep + 9)
	main.initial_total += keep + 9
	b.fed = true
	b.hp = line + 10
	b.enter_soil(door)
	_run(main, Eco.BURROWER_DEN_SECONDS + Eco.BURROWER_LAY_SECONDS + 0.4)
	if main.dens.size() != 1 or not main.dens[0].has_egg:
		_check(false, "the creature of the fourth trial digs its den and lays as in the third")
		return
	var den: Node2D = main.dens[0]
	b.hp = 1                                          # the parent is not what this is about
	_run(main, Eco.BURROWER_HATCH_SECONDS - 1.0)
	var before: bool = den.has_egg and main.burrowers.is_empty()
	_run(main, 1.0)
	var y: Node2D = main.burrowers[0] if main.burrowers.size() == 1 else null
	_check(before and y != null and y.young and not y.in_soil and y.cell == out_cell and y.phase == Burrower.Phase.DAZE and y.carried == 9
		and y.hp == Eco.BURROWER_HP_INITIAL and not den.has_egg and main.counts.egg_hatched == 1 and main.counts.young_out == 1
		and main.ledger_total() == main.initial_total and _frame_fail == "",
		"the egg hatches and the young one breaks out through the den's door into the tunnel, stunned, holding what the egg held"
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))
	if y == null:
		return
	var guard := 0.0
	while not y.in_soil and guard < 30.0:
		_run(main, 0.1)
		guard += 0.1
	_check(y.in_soil and not y.young and y.alive and y.carried == 9 and main.counts.young_safe == 1 and main.counts.eaten_young == 0
		and guard <= Eco.BURROWER_DAZE + Eco.BURROWER_OPEN_WALK * Eco.BURROWER_STEP_OPEN + Eco.BURROWER_DIVE + 0.5 and _frame_fail == "",
		"with no ant about it walks %d cells and goes into a wall: young no longer (%.1f s after the last check)" % [Eco.BURROWER_OPEN_WALK, guard]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# the same den again; this time a hungry ant unit is beside the door when the egg hatches
	y.hp = 1
	var c: Node2D = main._spawn_burrower(Vector2i(3, 4), keep + 7)
	main.initial_total += keep + 7
	c.fed = true
	c.hp = line + 10
	c.enter_soil(door)
	guard = 0.0
	while not den.has_egg and guard < 90.0:
		c.hp = maxi(c.hp, line + 6)
		_run(main, 0.1)
		guard += 0.1
	var egg: int = den.egg
	c.hp = 1
	guard = 0.0
	while den.has_egg and guard < 30.0:
		_run(main, 0.1)
		guard += 0.1
	var z: Node2D = null
	for x in main.burrowers:
		if x.alive and x.young:
			z = x
	main._spawn_ant(Vector2i(2, 4), 0)
	var ant: Node2D = main.ants[-1]
	var held := false
	guard = 0.0
	while z != null and z.alive and guard < 20.0:
		_run(main, 0.1)
		guard += 0.1
		held = held or z.held
	_check(egg == 7 and z != null and held and not z.alive and main.counts.eaten_young == 1 and main.counts.young_out == 2 and main.counts.young_safe == 1
		and ant.alive and ant.carried == egg and main.ledger_total() == main.initial_total and _frame_fail == "",
		"a hungry ant unit that meets the young one out in the tunnel holds it and eats it; what it held (%d) goes to the unit (%.1f s)" % [egg, guard]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# what a hungry unit takes on a cell that has both, and the switch that keeps the ants off
	var w: Node2D = main._spawn_burrower(Vector2i(8, 4), 4, true, true)
	main.initial_total += 4
	var alone: Dictionary = main.find_prey(Vector2i(8, 4))
	main.ants_eat_young = false
	var off: Dictionary = main.find_prey(Vector2i(8, 4))
	main.ants_eat_young = Eco.ANT_EATS_YOUNG
	main._spawn(Vector2i(8, 4), 2)
	main.initial_total += 2
	var both: Dictionary = main.find_prey(Vector2i(8, 4))
	_check(w.young and alone.get("kind", "") == "young" and alone.node == w and off.is_empty() and both.get("kind", "") == ("young" if Eco.ANT_YOUNG_BEFORE_MOSS else "moss"),
		"on a cell with a moss and a young one a hungry unit takes the %s first; with the ants told to leave the young alone it is no prey at all" % ("young one" if Eco.ANT_YOUNG_BEFORE_MOSS else "moss"))


func _zeros(layout: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for row in layout:
		out.append("0".repeat(row.length()))
	return out


func _open_cells(g: RefCounted) -> Dictionary:
	var out := {}
	for y in g.rows:
		for x in g.cols:
			if g.is_open(Vector2i(x, y)):
				out[Vector2i(x, y)] = true
	return out


## ECO-020: the hero's rules. The four layouts are the examples on the second original game's
## guide page about how heroes move.
func _hero_rules() -> void:
	var up := Vector2i(0, -1)
	var down := Vector2i(0, 1)
	var left := Vector2i(-1, 0)
	var right := Vector2i(1, 0)
	var dive: Array[Vector2i] = [down, left, right, up]
	var climb: Array[Vector2i] = [up, left, right, down]
	_check(Rules.damage(6, 137) == 2 and Rules.damage(17, 10) == 9 and Rules.damage(110, 0) == 112 and Rules.damage(10, 10) == 2,
		"a blow takes (attack - defence) + 2, and 2 when the defence is the larger")
	var first: Dictionary = Eco.HERO_KINDS[0]
	_check(Eco.MOSS_ATK == 13 and Eco.MOSS_DEF == 2 and Eco.ANT_ATK * Eco.ANT_MEMBERS == 20 and Eco.BURROWER_ATK == 35 and Eco.BURROWER_DEF == 11
		and first.hp == 50 and first.atk == 6 and first.def == 4 and Eco.HERO_KINDS.size() == 19 and Eco.HERO_WAVES.size() == 11 and Eco.HERO_WAVE_NAMES.size() == 11
		and Rules.damage(Eco.MOSS_ATK, first.def) == 11 and Rules.damage(first.atk, Eco.MOSS_DEF) == 6 and Rules.damage(Eco.HERO_KINDS[1].atk, Eco.MOSS_DEF) >= Eco.HP_MAX,
		"the reference numbers are the second original game's book: a moss takes 11 off its first hero and that hero 6 off the moss; the second hero cuts a moss down in one blow")

	var cross: Array[String] = ["#######", "#..o..#", "#..o..#", "#ooooo#", "#..o..#", "#..o..#", "#######"]
	var g := _grid(cross, _zeros(cross))
	var known := _open_cells(g)
	var seen := {}
	for c: Vector2i in [Vector2i(3, 1), Vector2i(3, 2), Vector2i(3, 3)]:
		Rules.hero_look(c, g, seen)
	var k := Rules.hero_counts(Vector2i(3, 3), g, seen, known)
	_check(k.get(up, -1) == 0 and k.get(left, -1) == 1 and k.get(right, -1) == 1 and k.get(down, -1) == 1
		and Rules.hero_choice(k, dive).get("dir") == down and Rules.hero_choice(k, climb).get("dir") == left,
		"hero at a crossroads (the guide's example 1): the three ways on count 1 each, the way back 0, and its own order of directions decides")

	var room: Array[String] = ["#######", "#..o..#", "#.ooo.#", "#ooooo#", "#.ooo.#", "#######"]
	g = _grid(room, _zeros(room))
	known = _open_cells(g)
	seen = {}
	Rules.hero_look(Vector2i(3, 1), g, seen)
	Rules.hero_look(Vector2i(3, 2), g, seen)
	k = Rules.hero_counts(Vector2i(3, 2), g, seen, known)
	var into_room: bool = k.get(left, -1) == 1 and k.get(right, -1) == 1 and k.get(down, -1) == 3 and Rules.hero_choice(k, climb).get("dir") == down
	Rules.hero_look(Vector2i(3, 3), g, seen)
	k = Rules.hero_counts(Vector2i(3, 3), g, seen, known)
	_check(into_room and k.get(left, -1) == 2 and k.get(right, -1) == 2 and k.get(down, -1) == 2 and k.get(up, -1) == 0,
		"hero entering a small room (example 2): 1, 1 and 3, so every hero goes on down; one cell further it is 2, 2 and 2")

	var stagger: Array[String] = ["#######", "#..o..#", "#..o..#", "#..ooo#", "#ooo..#", "#..o..#", "#######"]
	g = _grid(stagger, _zeros(stagger))
	known = _open_cells(g)
	seen = {}
	for c: Vector2i in [Vector2i(3, 1), Vector2i(3, 2), Vector2i(3, 3)]:
		Rules.hero_look(c, g, seen)
	k = Rules.hero_counts(Vector2i(3, 3), g, seen, known)
	_check(k.get(right, -1) == 1 and k.get(down, -1) == 2 and not k.has(left) and Rules.hero_choice(k, dive).get("dir") == down and Rules.hero_choice(k, climb).get("dir") == down,
		"hero at staggered passages (example 3): 1 to the right, 2 below, so every hero goes down")

	var twin: Array[String] = ["#########", "#ooooo.##", "#...o..##", "#oooooo.#", "#########"]
	g = _grid(twin, _zeros(twin))
	known = _open_cells(g)
	known.erase(Vector2i(4, 2))                       # dug after the hero came in
	seen = {}
	for x in range(1, 5):
		Rules.hero_look(Vector2i(x, 1), g, seen)
	k = Rules.hero_counts(Vector2i(4, 1), g, seen, known)
	var stub: Array[String] = ["#########", "#ooooo.##", "#...o..##", "#.......#", "#########"]
	var g2 := _grid(stub, _zeros(stub))
	var known2 := _open_cells(g2)
	known2.erase(Vector2i(4, 2))
	var seen2 := {}
	for x in range(1, 5):
		Rules.hero_look(Vector2i(x, 1), g2, seen2)
	var k2 := Rules.hero_counts(Vector2i(4, 1), g2, seen2, known2)
	_check(k.get(down, -1) == 1 and k.get(left, -1) == 0 and k.get(right, -1) == 0 and Rules.hero_choice(k, climb).get("dir") == down
		and k2.get(down, -1) == 0 and Rules.hero_choice(k2, dive).has("back"),
		"a cell dug after the hero came in (example 4): it steps over it when new ground lies beyond, and with none beyond it turns back")

	var hall: Array[String] = ["#######", "#.....#", "#ooooo#", "#.....#", "#######"]
	g = _grid(hall, _zeros(hall))
	var block := Vector2i(3, 3)
	var at_end: Array[Vector2i] = [Vector2i(2, 2)]
	var at_mid: Array[Vector2i] = [Vector2i(3, 2)]
	var far: Array[Vector2i] = [Vector2i(1, 2)]
	var both: Array[Vector2i] = [Vector2i(3, 2), Vector2i(4, 2)]
	var none: Array[Vector2i] = []
	var e := Rules.ambush(block, g, at_end)
	var m := Rules.ambush(block, g, at_mid)
	var b := Rules.ambush(block, g, both)
	_check(e.get("face") == up and e.get("strike") == true and m.get("face") == up and m.get("strike") == false
		and Rules.ambush(block, g, far).is_empty() and Rules.ambush(block, g, none).is_empty() and b.get("strike") == false,
		"tier three and a hero: on an end of its 1x3 it bursts out, on the middle cell it only bites, two cells off nothing; it does not burst out onto a hero")

	var placed := Rules.hero_scatter(Vector2i(3, 2), 12, g)
	var bare: Array[String] = ["#####", "#ooo#", "#####"]
	_check(placed == 10 and g.soil_total() == 10 and Rules.hero_scatter(Vector2i(2, 1), 7, _grid(bare, _zeros(bare))) == 0,
		"a fallen hero's nutrient lands one point a block around it (10 of 12 here, the hall has 10 blocks); with no soil near, none enters the map")


## ECO-020: one hero on its own.
func _hero_node() -> void:
	var loop: Array[String] = ["#########", "#...o...#", "#.ooooo.#", "#.o...o.#", "#.ooooo.#", "#...o...#", "#########"]
	var g := _grid(loop, _zeros(loop))
	var entry := Vector2i(4, 1)
	var h := Node2D.new()
	h.set_script(Hero)
	h.setup(g, 1, entry, 0)
	var box := {"left": 0, "blows": 0, "fell": 0}
	h.left.connect(func(_h: Node2D) -> void: box.left += 1)
	var stood := {}
	var t := 0.0
	while h.present and t < 60.0:
		h.advance(0.05)
		stood[h.cell] = true
		t += 0.05
	_check(not h.present and h.alive and h.phase == Hero.Phase.LEAVE and box.left == 1 and h.cell == entry and h.seen.size() == _open_cells(g).size()
		and h.steps == 20 and h.back_steps == 10 and absf(t - (Hero.ENTER_SECONDS + 20.0 * Eco.HERO_STEP_SECONDS)) < 0.2,
		"a hero alone walks round the loop, sees every one of the %d cells, comes back the way it went and leaves: %d steps in %.1f s" % [h.seen.size(), h.steps, t])
	_check(not stood.has(Vector2i(4, 5)) and not stood.has(Vector2i(6, 2)) and h.seen.has(Vector2i(4, 5)) and h.seen.has(Vector2i(6, 2)),
		"... without stepping onto a cell it has already looked into and found nothing beyond (the one-cell stub, the last cell of the loop)")
	h.free()

	var k := Node2D.new()
	k.set_script(Hero)
	k.setup(g, 2, entry, 0)
	var foe := {"on": true}
	k.target_at = func(_h: Node2D) -> Variant: return Vector2i(4, 2) if foe.on else null
	k.swung.connect(func(_h: Node2D, at: Vector2i) -> void: box.blows += 1 if at == Vector2i(4, 2) else 100)
	k.fell.connect(func(_h: Node2D) -> void: box.fell += 1)
	t = 0.0
	while t < Hero.ENTER_SECONDS + 3.2:
		k.advance(0.05)
		t += 0.05
	var stayed: bool = k.cell == entry and k.steps == 0 and box.blows == 3 and k.phase == Hero.Phase.HIT
	foe.on = false
	t = 0.0
	while t < 2.5:
		k.advance(0.05)
		t += 0.05
	_check(stayed and k.steps >= 1 and k.cell != entry and box.blows == 4,
		"with something in reach a hero stands and hits once every %.1f s instead of walking; with nothing left it walks on" % Eco.HERO_HIT_SECONDS)
	k.hurt(k.hp - 1)
	var hanging: bool = k.alive and k.present and k.hp == 1 and box.fell == 0
	k.hurt(5)
	_check(hanging and not k.alive and not k.present and k.hp == 0 and k.phase == Hero.Phase.FALL and box.fell == 1,
		"a hero falls when its HP is gone")
	k.free()


## ECO-020, stage three of DES-002: a tier-three creature and a hero, the creature on its own.
func _ambush_node() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var hall: Array[String] = ["#######", "#.....#", "#ooooo#", "#.....#", "#######"]
	var g := _grid(hall, _zeros(hall))
	var block := Vector2i(3, 3)
	var mid := Vector2i(3, 2)
	var foes: Array[Vector2i] = [Vector2i(2, 2)]
	var b := Node2D.new()
	b.set_script(Burrower)
	b.setup(g, rng, 1, mid, 8)
	b.foe = func(x: Node2D) -> Dictionary: return Rules.ambush(x.cell, g, foes)
	b.foe_near = func(x: Node2D) -> bool:
		for f in foes:
			if absi(f.x - x.cell.x) + absi(f.y - x.cell.y) <= 1:
				return true
		return false
	var hits: Array[int] = []
	var box := {"died": -1}
	b.struck.connect(func(_b: Node2D, times: int) -> void: hits.append(times))
	b.died.connect(func(_b: Node2D, had: int) -> void: box.died = had)
	b.enter_soil(block)
	var bursting: bool = b.phase == Burrower.Phase.STRIKE and b.in_soil and b.reach_cell() == null
	b.advance(Eco.BURROWER_STRIKE_SECONDS + 0.01)
	var out: bool = not b.in_soil and b.cell == mid and b.phase == Burrower.Phase.FIGHT and hits == [Eco.BURROWER_STRIKE_TIMES] and b.reach_cell() == mid
	b.advance(Eco.BURROWER_HIT_SECONDS)
	_check(bursting and out and hits == [Eco.BURROWER_STRIKE_TIMES, 1] and b.phase == Burrower.Phase.FIGHT and b.strikes == 1,
		"with a hero on an end of its 1x3 the creature bursts out onto the middle cell with a heavy blow, then stands there and hits")
	foes.clear()
	b.advance(Eco.BURROWER_HIT_SECONDS)
	var leaving: bool = b.phase == Burrower.Phase.DIVE
	b.advance(Eco.BURROWER_DIVE + 0.01)
	_check(leaving and b.in_soil and g.is_soil(b.cell) and b.alive and b.carried == 8,
		"... and goes back into a wall once no hero is in reach")

	b.enter_soil(block)
	foes.append(mid)
	hits.clear()
	b._plan_soil()
	var snapping: bool = b.phase == Burrower.Phase.SNAP and b.in_soil and b.face == Vector2i(0, -1) and b.reach_cell() == mid
	b.advance(Eco.BURROWER_BITE_SECONDS * 2.0 + 0.01)
	_check(snapping and b.in_soil and b.cell == block and hits == [1, 1] and b.phase == Burrower.Phase.SNAP,
		"with the hero on the middle cell it stays in the wall and bites, again and again; its head out there is where a blow can reach it")
	b.hurt(b.hp + 3)
	_check(not b.alive and b.slain and box.died == 8 and b.carried == 0 and b.reach_cell() == null,
		"a hero's blows kill it and what it held is handed over for the soil")
	b.free()


## ECO-020: heroes in the scene, on the small map (13 open cells in the shape of a cross).
func _scene_hero(main: Node) -> void:
	main.load_map("small")
	_frame_fail = ""
	var total: int = main.initial_total
	var h: Node2D = main.send_hero(0)
	var guard := 0.0
	while not main.heroes.is_empty() and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
	_check(h != null and main.counts.hero_in == 1 and main.counts.hero_left == 1 and main.counts.hero_fell == 0 and main.heroes.is_empty()
		and main.ledger_total() == total and main.initial_total == total and _frame_fail == "",
		"a hero sent into the empty test map comes in at the top of the shaft, walks it all and leaves; the ledger does not move (%.1f s)" % guard
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# a whole wave of the original's story
	main.load_map("small")
	var came: int = main.send_wave(3)
	_run(main, Eco.HERO_WAVE_GAP + 0.3)
	_check(came == 2 and main.heroes.size() == 2 and main.heroes[0].kind == 2 and main.heroes[1].kind == 3 and not main.heroes[0].magic and main.heroes[1].magic
		and main.heroes[0].hp_max == 225 and main.heroes[1].def == 20 and main.heroes[1].order[0] == Vector2i(0, -1) and _frame_fail == "",
		"wave 1-3 of the second original game: its two heroes come in one after the other with the book's numbers, the second a wizard with its own order of directions")

	# one crawling moss right below the entrance
	main.load_map("small")
	main.fight_mode = 0                               # the draft: everything in reach
	main._spawn(Vector2i(6, 3), 2)
	main.initial_total += 2
	total = main.initial_total
	var moss: Node2D = main.mosses[0]
	h = main.send_hero(0)
	guard = 0.0
	while moss.alive and h.alive and guard < 30.0:
		_run(main, 0.1)
		guard += 0.1
	var lost: int = h.hp_max - h.hp
	var bite: int = Rules.damage(Eco.MOSS_ATK, h.def)
	_check(not moss.alive and h.alive and main.counts.slain_moss == 1 and h.kills == 1 and h.blows == 3 and lost >= bite and lost <= bite * 3 and lost % bite == 0
		and int(main.hero_damage.get("moss", 0)) == lost and main.ledger_total() == total and _frame_fail == "",
		"in the draft's way of fighting a crawling moss beside a hero stops and fights: the hero's third blow puts it down and its nutrient goes to the soil; each of the moss's blows took %d (hero down %d HP in %.1f s)" % [bite, lost, guard]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# the switch: they leave each other alone
	main.load_map("small")
	main.fight_mode = 2
	main._spawn(Vector2i(6, 3), 2)
	main.initial_total += 2
	h = main.send_hero(0)
	guard = 0.0
	while not main.heroes.is_empty() and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
	_check(main.counts.hero_left == 1 and main.counts.slain_moss == 0 and main.hero_damage.is_empty() and h.hp == h.hp_max and _frame_fail == "",
		"with the switch off a hero and the mosses walk through each other untouched"
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))
	# the second round (ECO-021): only what is in the way
	main.load_map("small")
	main.fight_mode = 1
	main._spawn(Vector2i(5, 4), 2)
	main.initial_total += 2
	var side: Node2D = main.mosses[0]
	h = main.send_hero(0)
	h.cell = Vector2i(6, 4)                            # at the crossroads, about to go down
	h.ahead = Vector2i(6, 5)
	var bumps: bool = main._moss_fights(side, Vector2i(6, 4)) and not main._moss_fights(side, Vector2i(4, 4)) and not main._moss_fights(side, side.cell)
	var passes: bool = main._hero_target(h) == null
	side.phase = Moss.Phase.FIGHT
	var hits_back: bool = main._hero_target(h) == Vector2i(5, 4)
	side.phase = Moss.Phase.WAIT
	side.cell = Vector2i(6, 5)
	var blocked: bool = main._hero_target(h) == Vector2i(6, 5)
	side.cell = Vector2i(5, 4)
	main.fight_mode = 0
	var draft: bool = main._hero_target(h) == Vector2i(5, 4) and main._moss_fights(side, Vector2i(4, 4))
	main.fight_mode = 2
	var out: bool = main._hero_target(h) == null and not main._moss_fights(side, Vector2i(6, 4))
	_check(bumps and passes and hits_back and blocked and draft and out,
		"only what is in the way: a moss hits a hero only when the hero stands on the cell it is about to step onto; the hero stops only for what stands on the cell ahead or is fighting it (the draft: anything beside it; mosses out: nothing)")
	main.load_map("small")
	main.fight_mode = 1
	for c: Vector2i in [Vector2i(6, 3), Vector2i(6, 4), Vector2i(5, 4), Vector2i(7, 4)]:
		main._spawn(c, 2)
		main.initial_total += 2
	total = main.initial_total
	h = main.send_hero(1)
	guard = 0.0
	while not main.heroes.is_empty() and guard < 240.0:
		_run(main, 0.1)
		guard += 0.1
	var only_moss := true
	for k: String in main.hero_damage:
		only_moss = only_moss and k == "moss"
	_check(main.heroes.is_empty() and main.counts.hero_left + main.counts.hero_fell == 1 and only_moss and main.ledger_total() == main.initial_total
		and main.initial_total == total + main.hero_brought and _frame_fail == "",
		"a hero among four mosses, fighting only what is in the way: it gets through or falls, and the ledger holds (%s after %.1f s, %d mosses slain, %d HP lost)" % [
			"walked out" if main.counts.hero_left == 1 else "fell", guard, main.counts.slain_moss, h.hurt_total]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))
	main.fight_mode = 1

	# one ant unit right below the entrance
	main.load_map("small")
	main._spawn_ant(Vector2i(6, 3), 0)
	total = main.initial_total
	var ant: Node2D = main.ants[0]
	h = main.send_hero(0)
	guard = 0.0
	while ant.alive and h.alive and guard < 30.0:
		_run(main, 0.1)
		guard += 0.1
	lost = h.hp_max - h.hp
	_check(ant.alive and not h.alive and main.counts.hero_fell == 1 and main.counts.slain_ant_units == 0 and main.counts.ant_starved == 0
		and int(main.hero_damage.get("ants", 0)) >= h.hp_max and main.hero_damage.size() == 1 and main.initial_total == total + main.hero_brought
		and main.ledger_total() == main.initial_total and _frame_fail == "",
		"an ant unit beside a hero bites, all its ants as one blow (%d with both); the first hero of the original loses this one (%.1f s, the unit left with %d of its %d ants)" % [
			Rules.damage(Eco.ANT_ATK * Eco.ANT_MEMBERS, h.def), guard, ant.members, Eco.ANT_MEMBERS]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# a tier-three creature in the wall of the passage the hero walks along, and the hero's fall
	main.load_map("small")
	main.breeding = false
	var b: Node2D = main._spawn_burrower(Vector2i(4, 4), 8)
	main.initial_total += 8
	total = main.initial_total
	b.enter_soil(Vector2i(4, 3))
	h = main.send_hero(0)
	guard = 0.0
	while h.alive and not main.heroes.is_empty() and guard < 90.0:
		b.hp = Eco.BURROWER_HP_MAX                      # it is not hunger this is about
		if b.in_soil and b.phase == Burrower.Phase.TUNNEL and b.strikes == 0:
			b.enter_soil(Vector2i(4, 3))               # it keeps to its block, and looks again, until it has struck
		_run(main, 0.1)
		guard += 0.1
	var by_t3: int = int(main.hero_damage.get("tier3", 0)) + int(main.hero_damage.get("tier3 strike", 0))
	var brought: int = Eco.HERO_KINDS[0].nutrient
	_check(not h.alive and main.counts.hero_fell == 1 and by_t3 >= h.hp_max and main.hero_damage.size() <= 2 and main.counts.t3_strikes >= 1
		and main.hero_brought == brought and main.initial_total == total + brought and main.ledger_total() == main.initial_total and b.alive and _frame_fail == "",
		"a tier-three creature in the wall takes the weak hero as it walks past (%d strikes, %d damage in all); the hero's %d points land in the soil and the ledger's total grows by as much" % [main.counts.t3_strikes, by_t3, brought]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))
	main.breeding = Eco.BURROWER_BREEDS


## ECO-015: the simulated players the measuring runs use. None of this is a rule of the game.
func _scene_exp_player(main: Node) -> void:
	_check(main.exp_tend_wants(0, 1, 0, 0, 3, true, true) == "ant" and main.exp_tend_wants(0, 3, 1, 0, 3, true, true) == "ant",
		"the tending player digs ant soil while there are fewer than 3 ant units per tier-three creature, counting the next one")
	_check(main.exp_tend_wants(0, 3, 0, 0, 3, true, true) == "t3" and main.exp_tend_wants(0, 6, 1, 0, 3, false, true) == "t3",
		"... and the rich soil once there are that many")
	_check(main.exp_tend_wants(0, 1, 0, 0, 3, false, true) == "" and main.exp_tend_wants(0, 6, 1, 0, 3, true, false) == "",
		"... and nothing when the soil it wants is not there: short of ants it leaves the rich soil alone")
	_check(main.exp_tend_wants(39, 1, 0, 20, 3, true, true) == "moss" and main.exp_tend_wants(40, 1, 0, 20, 3, true, true) == "ant"
		and main.exp_tend_wants(0, 3, 0, 20, 3, true, true) == "t3",
		"told to keep 20 mosses per ant unit, it waits for the mosses before another ant unit, but not before the rich soil")

	main.load_map("small")
	main.do_reset()
	var a := Vector2i(1, 4)
	var b := Vector2i(11, 4)
	for pair: Array in [[a, 12], [b, 40]]:
		var add: int = pair[1] - main.grid.nutrient(pair[0])
		main.grid.add_nutrient(pair[0], add)
		main.initial_total += add
	var ant_soil: Array[Vector2i] = main.exp_diggable(Eco.PREDATOR_SOIL_MIN, Eco.PREDATOR_SOIL_MAX)
	var rich_soil: Array[Vector2i] = main.exp_diggable(Eco.PREDATOR_SOIL_MAX + 1, Eco.SOIL_NUTRIENT_MAX)
	_check(ant_soil == [a] and rich_soil == [b], "the player's list of blocks it could dig tells ant soil (10..16) from richer soil")
	_frame_fail = ""
	main.exp_tend_ratio = 3
	main._exp_tend_once()
	_check(main.ants.size() == 1 and main.burrowers.is_empty() and main.grid.is_open(a) and main.exp_seen.dug_ant == 1,
		"with no ants the tending player digs the ant soil, not the richer block")
	main._exp_tend_once()
	_check(main.grid.nutrient(b) == 40 and main.burrowers.is_empty() and main.exp_seen.want_ant == 2 and main.exp_seen.no_ant_soil == 1,
		"still short of ants and no ant soil left: it digs nothing and the rich block stays")
	main.exp_tend_ratio = 1
	main._exp_tend_once()
	_check(main.burrowers.size() == 1 and main.grid.is_open(b) and main.exp_seen.dug_t3 == 1 and main.exp_seen.want_t3 == 1
		and main.ledger_total() == main.initial_total,
		"with enough ants it digs the rich block and the tier-three creature hatches")
	main.exp_tend_ratio = 3

	main.load_map("small")
	main.do_reset()
	main.grid.add_nutrient(b, 12 - main.grid.nutrient(b))
	main.initial_total = main.grid.soil_total()
	main._exp_dig_any_once()
	_check(main.ants.size() == 1 and main.grid.is_open(b) and main.exp_seen.dug_ant == 1 and main.ledger_total() == main.initial_total,
		"the player who does not choose digs the one block that holds 10 or more")
	main._exp_dig_any_once()
	_check(main.ants.size() == 1 and main.exp_seen.turns == 2 and main.exp_seen.dug_ant == 1, "... and nothing when no block holds that much")

	# the timer the repeating experiments share
	main.do_reset()
	main.demo_on = true
	main._demo_i = main._demo_steps.size()
	main.sim_time = 100.0
	var armed: bool = not main._exp_due("x", 5.0)
	main.sim_time = 104.9
	var early: bool = main._exp_due("x", 5.0)
	main.sim_time = 105.0
	var due: bool = main._exp_due("x", 5.0)
	var again: bool = main._exp_due("x", 5.0)
	_check(armed and not early and due and not again and not main._exp_due("off", 0.0),
		"a repeating experiment takes its first turn one period after the demo's digs and one turn per period")
	main._demo_i = 0
	_check(not main._exp_due("y", 5.0) and not main._exp_next.has("y"), "... and none before the demo's own digs are done")
	main.do_reset()


## ECO-024 / ECO-025: digging power and upgrades, the pure part.
func _dig_power_rules() -> void:
	var base := true
	for tribe: String in Eco.TRIBES:
		base = base and Rules.level_max(tribe) == 3 and (Eco.SPECIES_NAMES[tribe] as Array).size() == 3
	base = base and Rules.level_stat("moss", 1, "hp") == Eco.HP_INITIAL and Rules.level_stat("moss", 1, "cap") == Eco.HP_MAX
	base = base and Rules.level_stat("moss", 1, "atk") == Eco.MOSS_ATK and Rules.level_stat("moss", 1, "def") == Eco.MOSS_DEF and Rules.level_stat("moss", 1, "res") == Eco.MOSS_RES
	base = base and Rules.level_stat("ant", 1, "hp") == Eco.ANT_HP_INITIAL and Rules.level_stat("ant", 1, "cap") == Eco.ANT_HP_MAX
	base = base and Rules.level_stat("ant", 1, "atk") == Eco.ANT_ATK and Rules.level_stat("ant", 1, "def") == Eco.ANT_DEF and Rules.level_stat("ant", 1, "res") == Eco.ANT_RES
	base = base and Rules.level_stat("t3", 1, "hp") == Eco.BURROWER_HP_INITIAL and Rules.level_stat("t3", 1, "cap") == Eco.BURROWER_HP_MAX
	base = base and Rules.level_stat("t3", 1, "atk") == Eco.BURROWER_ATK and Rules.level_stat("t3", 1, "def") == Eco.BURROWER_DEF and Rules.level_stat("t3", 1, "res") == Eco.BURROWER_RES
	_check(base and not Eco.DIG_POWER_ON and not Eco.UPGRADES_ON and Eco.SPECIES_TINT.size() == 3 and Eco.SPECIES_TINT[0] == Color(1, 1, 1),
		"digging power and upgrades are off by default, and the first species of every tribe is the numbers the scene already used, untinted")
	_check(Rules.level_stat("moss", 2, "hp") == 26 and Rules.level_stat("moss", 2, "cap") == 30 and Rules.level_stat("moss", 2, "atk") == 18 and Rules.level_stat("moss", 3, "def") == 3
		and Rules.level_stat("ant", 2, "hp") == 100 and Rules.level_stat("ant", 2, "atk") * Eco.ANT_MEMBERS == 32
		and Rules.level_stat("t3", 2, "hp") == 98 and Rules.level_stat("t3", 2, "atk") == 47 and Rules.level_stat("t3", 2, "def") == 34 and Rules.level_stat("t3", 3, "res") == 25,
		"the second and third species carry the third original game's numbers: moss 26 / 30 and 18 attack, a whole ant unit 100 / 200 and 32, the tier-three creature 47 / 34")
	_check(Rules.upgrade_cost("moss", 1) == 100 and Rules.upgrade_cost("moss", 2) == 300 and Rules.upgrade_cost("moss", 3) == -1
		and Rules.upgrade_cost("ant", 1) == 250 and Rules.upgrade_cost("ant", 2) == 450 and Rules.upgrade_cost("t3", 1) == 400 and Rules.upgrade_cost("t3", 2) == 450
		and Rules.upgrade_cost("t3", 3) == -1 and Rules.upgrade_cost("t3", 0) == -1,
		"an upgrade costs what the third original game asks (moss 100 then 300, ants 250 then 450, tier three 400 then 450), and the third species is the last")
	_check(Rules.army_power("moss", 1) == 1 and Rules.army_power("moss", 3) == 2 and Rules.army_power("ant", 1) == 35 and Rules.army_power("ant", 2) == 55
		and Rules.army_power("t3", 1) == 80 and Rules.army_power("t3", 2) == 145 and Rules.army_power("t3", 3) == 255,
		"every species has its army value, as the third original game's pages give them: moss 1, an ant unit 35, a tier-three creature 80, more for the later species")
	# ECO-028: the second original game's formula; the three recorded waves of its first dungeon are the cases
	_check(Rules.army_bonus(1, 205, 0) == 105 and Rules.army_bonus(2, 298, 205) == 23 and Rules.army_bonus(3, 638, 298) == 54
		and Rules.army_bonus(1, 240, 0) == 124 and Rules.army_bonus(3, 100, 600) == 0 and Rules.army_bonus(1, 3, 0) == 0
		and Rules.army_bonus(6, 1000, 0) == 72 and Rules.army_bonus(31, 4000, 0) == 2 and Rules.army_bonus(32, 4000, 0) == 0,
		"the army part of a wave's settlement is the second original game's: (32 - n) x (gain / 4) / (15 x n) in whole numbers (205 gained in wave 1 pays 105), nothing for a loss, nothing from wave 32 on")
	_check(Rules.time_bonus(1, 84) == 92 and Rules.time_bonus(2, 90) == 180 and Rules.time_bonus(3, 210) == 40 and Rules.time_bonus(1, 130) == 0 and Rules.time_bonus(1, 500) == 0
		and Rules.dig_kept(116) == 139 and Rules.dig_kept(4) == 4 and Rules.dig_kept(0) == 0 and Rules.dig_kept(-3) == 0
		and Rules.next_dig_power(116, 105, 92) == 336 and Rules.next_dig_power(249, 23, 180) == 501 and Rules.next_dig_power(406, 54, 40) == 581 and Rules.next_dig_power(0, 7, 0) == 7,
		"the time part is (50 x n + 80 - seconds) x 2 and never under 0; what is left counts left + left / 5; the three together give what was recorded in the original: 336, 501 and 581")
	_check(Rules.ant_hp_cap(2) == Eco.ANT_HP_MAX and Rules.ant_hp_cap(1) == Eco.ANT_HP_MAX / 2 and Rules.ant_hp_cap(2, 200) == 200 and Rules.ant_hp_cap(1, 200) == 100
		and Rules.worker_meal(10, 2, 99) == Rules.worker_meal(10, 2, 99, Eco.ANT_HP_MAX) and Rules.worker_meal(10, 2, 99, 200) > Rules.worker_meal(10, 2, 99),
		"an ant unit's HP cap is halved with one ant left, whatever cap its species has")


## ECO-029: the heroes' rules as the second original game's code has them.
func _hero_code_rules() -> void:
	_check(Eco.HERO_AS_ORIGINAL and Eco.HERO_FIGHT_MODE == 3 and Eco.HERO_KINDS[0].speed == 17 and Eco.HERO_KINDS[0].wait == 5
		and Eco.HERO_KINDS[18].speed == 7 and Eco.HERO_KINDS[18].wait == 13 and Eco.HERO_KINDS[11].wait == 0,
		"the heroes follow the original's code by default; each carries the frames of one step and the frames it waits after a blow")
	_check(Rules.damage_code(6, 2) == 5 and Rules.damage_code(13, 4) == 10 and Rules.damage_code(13, 22) == 1 and Rules.damage_code(0, 0) == 1
		and Rules.damage(6, 2) == 6 and Rules.damage(13, 22) == 2,
		"a blow takes attack - defence + 1 and never under 1; the fan wiki's + 2 stays as it was for the old setting")
	_check(Rules.hero_chase_score(13, 4) == 109 and Rules.hero_chase_score(13, 22) == 100 and Rules.hero_chase_score(13, 13) == 100
		and Rules.hero_chase_score(35, 22) == 113 and Rules.hero_chase_score(0, 0) == 0,
		"a creature scores (attack - the hero's defence) + 100 and never under 100, so only one that gets through the defence is over 100")
	# a corridor (1..8, 2) with a side shaft down from (4, 2)
	var tee: Array[String] = ["##########", "##########", "#oooooooo#", "####o#####", "####o#####", "##########"]
	var g := _grid(tee, _zeros(tee))
	var reach: Dictionary = Rules.hero_reach(Vector2i(2, 2), g, 5, Eco.HERO_ORDER)
	_check(reach.dist[Vector2i(2, 2)] == 0 and reach.dist[Vector2i(7, 2)] == 5 and not reach.dist.has(Vector2i(8, 2)) and reach.dist[Vector2i(4, 4)] == 4
		and reach.first[Vector2i(7, 2)] == Vector2i(1, 0) and reach.first[Vector2i(4, 4)] == Vector2i(1, 0) and reach.first[Vector2i(1, 2)] == Vector2i(-1, 0)
		and not reach.first.has(Vector2i(2, 2)),
		"a hero sees five steps along the tunnels, round corners, and knows the first step of the way to each cell")
	var crumb := {Vector2i(1, 2): 0, Vector2i(2, 2): 1, Vector2i(3, 2): 2, Vector2i(4, 2): 3, Vector2i(4, 3): 4}
	_check(Rules.hero_back(Vector2i(4, 3), g, crumb) == Vector2i(4, 2) and Rules.hero_back(Vector2i(4, 2), g, crumb) == Vector2i(3, 2)
		and Rules.hero_back(Vector2i(1, 2), g, crumb) == Vector2i(1, 2),
		"going back, a hero steps onto the cell beside it that it reached latest before this one; where it came in there is none")
	var other := {Vector2i(1, 2): 0, Vector2i(2, 2): 1, Vector2i(3, 2): 2, Vector2i(4, 2): 3, Vector2i(5, 2): 4, Vector2i(6, 2): 5}
	_check(Rules.hero_follow(Vector2i(4, 2), g, Eco.HERO_ORDER, [other]) == Vector2i(5, 2) and Rules.hero_follow(Vector2i(6, 2), g, Eco.HERO_ORDER, [other]) == null
		and Rules.hero_follow(Vector2i(4, 3), g, Eco.HERO_ORDER, [other]) == Vector2i(4, 2) and Rules.hero_follow(Vector2i(4, 2), g, Eco.HERO_ORDER, []) == null,
		"following, a hero steps along another's trail towards where that one got to latest, joins the trail from beside it, and stops at its end")
	# ECO-039: where a hero looks for a creature to go after, by its job and the way it faces
	var ring: Array = Rules.hero_sight("剣士", Vector2i(0, -1))
	_check(ring.size() == 8 and not ring.has(Vector2i.ZERO) and ring.has(Vector2i(1, 1)) and ring.has(Vector2i(-1, -1)) and ring.has(Vector2i(0, 1)) and not ring.has(Vector2i(2, 0))
		and Rules.hero_sight("剣士", Vector2i(-1, 0)) == ring and Rules.hero_sight("剣士", Vector2i(1, 0)) == ring and Rules.hero_sight("剣士", Vector2i(0, 1)) == ring,
		"a swordsman looks at the eight cells round it for a creature to go after, whichever way it faces")
	var fu: Array = Rules.hero_sight("戦士", Vector2i(0, -1))
	var fl: Array = Rules.hero_sight("戦士", Vector2i(-1, 0))
	_check(fu.size() == 5 and fu.has(Vector2i(0, -1)) and fu.has(Vector2i(-2, 0)) and fu.has(Vector2i(-1, 0)) and fu.has(Vector2i(1, 0)) and fu.has(Vector2i(2, 0))
		and fl.size() == 5 and fl.has(Vector2i(-1, 0)) and fl.has(Vector2i(0, -2)) and fl.has(Vector2i(0, -1)) and fl.has(Vector2i(0, 1)) and fl.has(Vector2i(0, 2)),
		"a fighter looks at the cell ahead and two to each side")
	var wu: Array = Rules.hero_sight("魔法使い", Vector2i(0, -1))
	var wl: Array = Rules.hero_sight("魔法使い", Vector2i(-1, 0))
	_check(wu.size() == 3 and wu.has(Vector2i(0, -1)) and wu.has(Vector2i(-1, 0)) and wu.has(Vector2i(1, 0))
		and wl.size() == 9 and wl.has(Vector2i(-1, 0)) and wl.has(Vector2i(0, -1)) and wl.has(Vector2i(0, 1))
		and wl.has(Vector2i(-2, -1)) and wl.has(Vector2i(-3, -1)) and wl.has(Vector2i(-4, -1)) and wl.has(Vector2i(-2, 1)) and wl.has(Vector2i(-3, 1)) and wl.has(Vector2i(-4, 1))
		and Rules.hero_sight("ハンター", Vector2i(-1, 0)) == wl and Rules.hero_sight("ハンター", Vector2i(0, -1)) == wu,
		"a wizard or a hunter looks at the cell ahead and one to each side; facing left or right also at three cells on each of the rows above and below, two to four cells ahead")
	var mirrored := true
	for job: String in ["戦士", "魔法使い"]:
		var to_left: Array = Rules.hero_sight(job, Vector2i(-1, 0))
		var to_right: Array = Rules.hero_sight(job, Vector2i(1, 0))
		var to_up: Array = Rules.hero_sight(job, Vector2i(0, -1))
		var to_down: Array = Rules.hero_sight(job, Vector2i(0, 1))
		mirrored = mirrored and to_left.size() == to_right.size() and to_up.size() == to_down.size() and not to_left.has(Vector2i.ZERO) and not to_up.has(Vector2i.ZERO)
		for c: Vector2i in to_left:
			mirrored = mirrored and to_right.has(Vector2i(-c.x, c.y))
		for c: Vector2i in to_up:
			mirrored = mirrored and to_down.has(Vector2i(c.x, -c.y))
	_check(mirrored and Rules.hero_sight("戦士", Vector2i.ZERO) == Rules.hero_sight("戦士", Vector2i(0, 1)),
		"facing right it looks as facing left, mirrored, and facing down as facing up; none of the shapes holds its own cell; a hero that faces no way looks as one facing down")


## ECO-029 in the scene: a hero sent with the default settings.
func _scene_hero_code(main: Node) -> void:
	main.load_map("small")
	var h: Node2D = main.send_hero(0)
	var came: int = main.send_wave(3)
	_run(main, Eco.HERO_WAVE_GAP + 0.2)
	var pair: Array = main.heroes.filter(func(x: Node2D) -> bool: return x.present and x != h)
	_check(h.as_original and absf(h.step_seconds - 17.0 / 30.0) < 0.0001 and absf(h.hit_seconds - (Eco.HERO_BLOW_SECONDS + 5.0 / 30.0)) < 0.0001
		and came == 2 and pair.size() == 2 and is_same(pair[0].seen, pair[1].seen) and not is_same(pair[0].seen, h.seen)
		and absf(pair[1].step_seconds - 9.0 / 30.0) < 0.0001 and main._damage(6, 2) == 5,
		"by default a hero walks a cell in its own frames (17 of 30 a second for the first) and hits at its own pace; the two heroes of a wave share one map, a hero sent alone has its own; a blow takes attack - defence + 1")
	var carried: int = pair[0].nutrient
	var before: int = main.hero_brought
	pair[0].hurt(99999)
	_check((main.hero_brought - before) * 2 <= carried and main.ledger_total() == main.initial_total,
		"a fallen hero leaves at most half of what it carried in the soil, and the books still balance")
	for x: Node2D in main.heroes.duplicate():
		if x.present:
			x.hurt(99999)
	main.load_map("small")


## ECO-033: the hunters' two traps (ours, DES-005). The numbers are the first values of eco_spec.gd.
func _scene_traps(main: Node) -> void:
	main.load_map("small")
	main.trap_counts.clear()
	var stakes: Dictionary = Eco.SKILLS.stakes[0]
	var jaw: Dictionary = Eco.SKILLS.jaw[0]
	# --- stakes: a blow for each creature that comes onto them, and they wear out
	var c := Vector2i(3, 4)
	main._set_trap("stakes", c, stakes, null)
	var put: bool = main.put_creature("ant", c)
	if not put or main.ants.size() != 1 or main.traps.size() != 1:
		_check(false, "a set of stakes and an ant unit can be put on a tunnel cell of the small map")
		return
	var a: Node2D = main.ants[0]
	var t: Dictionary = main.traps[0]
	var hp0: int = a.hp
	var blow: int = Rules.damage_parts(int(stakes.phys), Rules.level_stat("ant", a.level, "def"), 0, 0)
	_run(main, 0.05)
	var hp1: int = a.hp
	_check(hp0 - hp1 == blow and blow < hp0 and t.left == int(stakes.extra) - 1 and not main._trapped(a) and int(main.trap_counts.get("hits_stakes", 0)) == 1,
		"an ant unit on a set of stakes takes their blow once (%d of %d HP) and is not held; the stakes last one creature fewer" % [blow, hp0])
	_run(main, 0.2)
	_check(a.hp == hp1 and t.left == int(stakes.extra) - 1, "standing on them it is not struck again")
	t.left = 1
	main.put_creature("ant", c)
	_run(main, 0.05)
	_check(t.left == 0 and main.ants.size() == 2 and main.ants[1].hp < Eco.ANT_HP_INITIAL, "another unit that comes onto them takes the blow too, and the stakes' last use is gone")
	_run(main, TRAP_GONE_AFTER)
	_check(main.traps.is_empty() and int(main.trap_counts.get("used_up", 0)) == 1 and main.ledger_total() == main.initial_total,
		"used up, the stakes are gone; the books balance")
	# --- jaw trap: a heavy blow and a hold, the first creature only
	main.load_map("small")
	_check(main.traps.is_empty() and main.trap_held.is_empty(), "loading a map leaves no trap behind")
	main.trap_counts.clear()
	var j := Vector2i(9, 4)
	main._set_trap("jaw", j, jaw, null)
	main.put_creature("ant", j)
	a = main.ants[0]
	hp0 = a.hp
	blow = Rules.damage_parts(int(jaw.phys), Rules.level_stat("ant", a.level, "def"), 0, 0)
	_run(main, 0.05)
	var at: Vector2 = a.pos
	_check(hp0 - a.hp == blow and a.alive and main._trapped(a) and int(main.trap_counts.get("caught", 0)) == 1,
		"an ant unit on a jaw trap takes its blow (%d of %d HP) and is held" % [blow, hp0])
	var jaw_node: Node2D = main.traps[0].node
	_check(jaw_node.get_parent() == main._trap_front and main._trap_front.z_index >= a.z_index
		and main._trap_front.get_index() > main._units.get_index() and main._trap_front.get_index() < main._heroes.get_index()
		and main._trap_layer.get_index() < main._units.get_index() and main._trap_layer.get_index() > main._nests.get_index(),
		"a trap that is set is drawn under the creatures and over the nests; shut, the jaw trap is drawn over what it holds and under the heroes")
	main.put_creature("ant", j)
	var second: Node2D = main.ants[1]
	_run(main, float(jaw.extra) * 0.5)
	_check(a.pos == at and a.alive and main._trapped(a) and main.traps.size() == 1 and second.hp == Eco.ANT_HP_INITIAL and not main._trapped(second),
		"half its time on, the unit has not moved; a second unit on the same cell is neither struck nor held")
	_run(main, float(jaw.extra) * 0.5 + 0.2)
	_check(not main._trapped(a) and a.alive and main.trap_held.is_empty(), "its time up, the trap lets the unit go")
	_run(main, TRAP_GONE_AFTER)
	_check(main.traps.is_empty() and int(main.trap_counts.get("used_up", 0)) == 1, "and the trap is gone: it holds one creature, once")
	_run(main, 4.0)
	_check(a.pos != at or not a.alive, "the unit it let go moves again")
	# --- a tier-three creature out in the tunnel, and the player pulling a trap out
	main.load_map("small")
	main.trap_counts.clear()
	main._set_trap("jaw", j, jaw, null)
	main.put_creature("t3", j)
	var b: Node2D = main.burrowers[0] if main.burrowers.size() == 1 else null
	if b == null:
		_check(false, "a tier-three creature can be put on a tunnel cell")
		return
	hp0 = b.hp
	blow = Rules.damage_parts(int(jaw.phys), Rules.level_stat("t3", b.level, "def"), 0, 0)
	_run(main, 0.05)
	_check(hp0 - b.hp == blow and main._trapped(b), "a tier-three creature out in the tunnel is struck (%d of %d HP) and held the same way" % [blow, hp0])
	_check(not main._pull_trap(Vector2i(2, 4)), "a click on a cell without a trap pulls nothing")
	_check(main._pull_trap(j) and not main._trapped(b) and main.traps.is_empty() and int(main.trap_counts.get("pulled", 0)) == 1
		and main.ledger_total() == main.initial_total,
		"the player pulls the trap out: it is gone at once and what it held is free; the books balance")
	# --- who sets them: a hunter that knows the skill, only with the traps switched on
	var skills_were: bool = main.hero_skills
	main.hero_skills = true
	var set_on := 0
	var set_off := 0
	for on: bool in [true, false]:
		main.load_map("gen", Eco.GEN_SEED)
		main.trap_counts.clear()
		main.hero_traps = on
		main.demo_on = true
		_run(main, 30.0)
		main.send_hero(10)
		_run(main, 40.0)
		if on:
			set_on = int(main.trap_counts.get("set_stakes", 0))
		else:
			set_off = int(main.trap_counts.get("set_stakes", 0)) + main.traps.size()
		for x: Node2D in main.heroes.duplicate():
			if x.present:
				x.hurt(99999)
	main.hero_traps = Eco.HERO_TRAPS_ON
	main.hero_skills = skills_were
	main.demo_on = false
	_check(set_on >= 1 and set_off == 0, "a hunter with the stakes sets them on its way through the demo map (%d in 40 s); with the traps switched off it sets none" % set_on)
	main.load_map("small")


## ECO-031: a hero's walking as the original's thinking function has it.
func _hero_walk_code() -> void:
	var tee: Array[String] = ["##########", "##########", "#oooooooo#", "####o#####", "####o#####", "##########"]
	var g := _grid(tee, _zeros(tee))
	var crumb := {Vector2i(1, 2): 0, Vector2i(2, 2): 1, Vector2i(3, 2): 2, Vector2i(4, 2): 3, Vector2i(4, 3): 4}
	_check(Rules.hero_back_under(Vector2i(4, 3), g, crumb, 4, Eco.HERO_ORDER) == Vector2i(4, 2)
		and Rules.hero_back_under(Vector2i(4, 2), g, crumb, 3, Eco.HERO_ORDER) == Vector2i(3, 2)
		and Rules.hero_back_under(Vector2i(1, 2), g, crumb, 0, Eco.HERO_ORDER) == Vector2i(1, 2)
		and Rules.hero_back_under(Vector2i(5, 2), g, crumb, 9, Eco.HERO_ORDER) == Vector2i(4, 2),
		"a step back goes to the cell beside it with the largest number of its trail under the number of its step; where it came in there is none")
	var other := {Vector2i(1, 2): 0, Vector2i(2, 2): 1, Vector2i(3, 2): 2, Vector2i(4, 2): 3, Vector2i(5, 2): 4}
	_check(Rules.hero_follow_code(Vector2i(4, 2), g, Eco.HERO_ORDER, -1, [other]) == Vector2i(5, 2)
		and Rules.hero_follow_code(Vector2i(4, 2), g, Eco.HERO_ORDER, 4, [other]) == null
		and Rules.hero_follow_code(Vector2i(4, 2), g, Eco.HERO_ORDER, 3, [other]) == Vector2i(5, 2)
		and Rules.hero_follow_code(Vector2i(5, 2), g, Eco.HERO_ORDER, -1, [other]) == null
		and Rules.hero_follow_code(Vector2i(4, 2), g, Eco.HERO_ORDER, -1, []) == null,
		"it follows onto a cell beside it that holds another hero's number above every number on its own cell, its own number there too")
	_check(Rules.hero_crumb_number(Vector2i(4, 4), crumb, 5) == 5 and Rules.hero_crumb_number(Vector2i(5, 2), crumb, 3) == 4,
		"a new cell of the trail gets the number of the step, or one more when a cell beside it has that number already")

	# a hero alone in the tee, no creatures: it searches every arm and walks out where it came in
	var h := Node2D.new()
	h.set_script(Hero)
	h.as_original = true
	h.setup(g, 1, Vector2i(1, 2), 0)
	var out := [false]
	h.left.connect(func(_x: Node2D) -> void: out[0] = true)
	var t := 0.0
	var most := 0
	while not out[0] and t < 120.0:
		h.advance(1.0 / 60.0)
		t += 1.0 / 60.0
		most = maxi(most, h.crumb.size())
	_check(out[0] and h.cell == Vector2i(1, 2) and h.seen.size() == 10 and h.steps == 14 and h.back_steps == 7 and h.crumb.size() == 1 and most == 7,
		"alone in a tee a hero on the original's rules walks both arms and back, and its trail is only ever the way from the entrance to where it stands (%.1f s, %d steps, %d back, %d looks round)" % [t, h.steps, h.back_steps, h.looks])
	h.free()

	# a chase: after a creature back at the entrance, then the same way back to where it left off
	h = Node2D.new()
	h.set_script(Hero)
	h.as_original = true
	h.setup(g, 2, Vector2i(1, 2), 0)
	var armed := [false]
	h.chase_at = func(x: Node2D) -> Variant:
		if not armed[0] or x.cell == Vector2i(1, 2):
			return null
		var reach: Dictionary = Rules.hero_reach(x.cell, g, 99, Eco.HERO_ORDER)
		return x.cell + reach.first[Vector2i(1, 2)]
	t = 0.0
	while h.steps < 3 and t < 30.0:
		h.advance(1.0 / 60.0)
		t += 1.0 / 60.0
	armed[0] = true
	var start := Vector2i(-1, -1)
	var trail_then := {}
	while h.cell != Vector2i(1, 2) and t < 60.0:
		h.advance(1.0 / 60.0)
		t += 1.0 / 60.0
		if start.x < 0 and h.mode == Hero.Mode.CHASE:
			start = h._chase_path[0]
			trail_then = h.crumb.duplicate()
	var chased: bool = start.x > 1 and start.y == 2 and h.chase_steps == start.x - 1 and h.crumb == trail_then
	armed[0] = false
	while not (h.cell == start and h.return_steps == h.chase_steps) and t < 90.0:
		h.advance(1.0 / 60.0)
		t += 1.0 / 60.0
	_check(chased and h.cell == start and h.return_steps == h.chase_steps and h.back_steps == 0 and h.mode != Hero.Mode.CHASE,
		"a chase leaves the trail as it was; when it is over the hero walks back the way it chased to where it left off and searches on from there (%d steps out, %d back)" % [h.chase_steps, h.return_steps])
	h.free()

	# ECO-038. A chase off the trail with the overlord beyond it: it does not go for him while
	# it is after the creature; it walks the chase back first, goes to him from its trail, and
	# carrying him it is out where it came in
	h = Node2D.new()
	h.set_script(Hero)
	h.as_original = true
	h.setup(g, 3, Vector2i(1, 2), 0)
	var prey_cell := Vector2i(7, 2)
	var king := Vector2i(8, 2)
	var bait := [false]
	var king_on := [false]
	var asked_early := [false]
	var grab := [Vector2i(-1, -1), -1]
	var out_at := [Vector2i(-1, -1)]
	var is_out := [false]
	h.chase_at = func(x: Node2D) -> Variant:
		if not bait[0]:
			return null
		if x.cell == prey_cell:
			bait[0] = false                   # the creature is gone: the chase is over
			return null
		var reach: Dictionary = Rules.hero_reach(x.cell, g, 99, Eco.HERO_ORDER)
		return x.cell + reach.first[prey_cell]
	h.overlord_at = func(x: Node2D) -> Variant:
		if not king_on[0]:
			return null
		if x.mode == Hero.Mode.CHASE or x._chase_path.size() > 1:
			asked_early[0] = true
		if absi(king.x - x.cell.x) + absi(king.y - x.cell.y) <= 1:
			return x.cell
		var reach: Dictionary = Rules.hero_reach(x.cell, g, 99, Eco.HERO_ORDER)
		return x.cell + reach.first[king]
	var on_grab := func(x: Node2D) -> void:
		grab[0] = x.cell
		grab[1] = int(x.crumb.get(x.cell, -1))
	var on_took := func(x: Node2D) -> void:
		out_at[0] = x.cell
		is_out[0] = true
	h.grabbed.connect(on_grab)
	h.took.connect(on_took)
	t = 0.0
	while not is_out[0] and t < 60.0:
		h.advance(1.0 / 60.0)
		t += 1.0 / 60.0
		if h.cell == Vector2i(3, 2) and h.chase_steps == 0:
			bait[0] = true                    # it goes after the creature from the next cell, (4, 2)
		if h.mode == Hero.Mode.CHASE:
			king_on[0] = true                 # he is its to take from the first step of the chase on
	_check(not asked_early[0] and h.chase_steps == 3 and h.return_steps == 3 and grab[0] == Vector2i(7, 2) and grab[1] == 6
		and is_out[0] and out_at[0] == Vector2i(1, 2) and h.back_steps == 6,
		"a hero after a creature does not go for the overlord: it walks the chase back, goes to him from its trail, and carrying him it is out where it came in (%d steps out, %d back, taken up %d steps into its trail, out at %s)" % [h.chase_steps, h.return_steps, grab[1], out_at[0]])
	h.free()


## ECO-039 in the scene: whom a hero goes after, by its job and the way it faces. Nothing is
## run: the heroes are put where they are wanted and asked.
func _scene_hero_sight(main: Node) -> void:
	main.load_map("small")
	main._spawn(Vector2i(8, 4), 2)                     # one moss, two cells to the right of the crossroads
	main.initial_total += 2
	var moss: Node2D = main.mosses[0]
	var fighter: Node2D = main.send_hero(1)
	var sword: Node2D = main.send_hero(0)
	var wizard: Node2D = main.send_hero(3)
	for x: Node2D in [fighter, sword, wizard]:
		x.def = 0                                      # the moss gets through: it is worth going after for each of them
	fighter.cell = Vector2i(6, 4)
	fighter.dir = Vector2i(0, -1)
	var beside: bool = main._hero_chase(fighter) == Vector2i(7, 4)
	fighter.dir = Vector2i(1, 0)
	var not_ahead: bool = main._hero_chase(fighter) == null
	sword.cell = Vector2i(6, 4)
	var too_far: bool = main._hero_chase(sword) == null
	moss.cell = Vector2i(7, 4)
	sword.cell = Vector2i(6, 3)
	fighter.cell = Vector2i(6, 3)
	fighter.dir = Vector2i(0, 1)
	var corner: bool = main._hero_chase(sword) == Vector2i(6, 4) and main._hero_chase(fighter) == null
	moss.cell = Vector2i(3, 4)
	wizard.cell = Vector2i(6, 3)
	wizard.dir = Vector2i(-1, 0)
	var slant: bool = main._hero_chase(wizard) == Vector2i(6, 4)
	wizard.dir = Vector2i(1, 0)
	var behind: bool = main._hero_chase(wizard) == null and main._calm(wizard)
	main.hero_sight_job = false
	var block: bool = main._hero_chase(wizard) == Vector2i(6, 4) and not main._calm(wizard) and main._hero_chase(fighter) == Vector2i(6, 4)
	main.hero_sight_job = Eco.HERO_SIGHT_BY_JOB
	_check(Eco.HERO_SIGHT_BY_JOB and beside and not_ahead and too_far and corner and slant and behind and block,
		"a hero goes after a creature only on the cells of its job's shape for the way it faces: a fighter two cells to its side but not two cells ahead, a swordsman round a corner, a wizard on the next row three cells ahead but not behind it; switched off, anywhere in the 15 x 9 block as before (%s)" % [[beside, not_ahead, too_far, corner, slant, behind, block]])
	main.load_map("small")


## ECO-030: the overlord in the scene, with the default settings.
func _scene_overlord(main: Node) -> void:
	main.load_map("small")
	var entry: Vector2i = main.hero_entry()
	var reach: Dictionary = Rules.hero_reach(entry, main.grid, 9999, Eco.N4)
	var deep := entry
	for c: Vector2i in reach.dist:
		if int(reach.dist[c]) > int(reach.dist[deep]):
			deep = c
	var soil := Vector2i(-1, -1)
	for y: int in main.grid.rows:
		for x: int in main.grid.cols:
			if soil.x < 0 and not main.grid.is_open(Vector2i(x, y)):
				soil = Vector2i(x, y)
	_check(main.place_lord(entry) != "" and main.place_lord(soil) != "" and not main.lord_on_map()
		and main.place_lord(deep) == "" and main.lord_cell == deep and main.lord_on_map() and deep != entry,
		"the overlord goes on an open cell a hero can walk to: not on the entrance, not in the soil")
	_check(absf(main._entry_delay(0) - 0.1) < 0.0001 and absf(main._entry_delay(1) - 1.5) < 0.0001 and absf(main._entry_delay(2) - 3.0) < 0.0001,
		"the heroes of a wave come in on frames 3, 45 and 90 of 30 a second")

	var h: Node2D = main.send_hero(0)
	_check(main.place_lord(deep) != "" and main.lord_cell == deep, "with a hero in the map the overlord cannot be moved or taken away")
	var guard := 0.0
	while not main.lost and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
	_check(main.lost and h.carrying and not h.present and h.alive and h.lord_steps > 0 and main.lord_carrier == h
		and main.counts.hero_left == 0 and main.counts.hero_fell == 0,
		"a hero that sees the overlord walks up to him, takes him up and goes back the way it came; at the entrance the run is lost (%.1f s)" % guard)

	main.do_reset()
	_check(not main.lost and main.lord_cell == deep and main.lord_carrier == null and main.lord_finder == null,
		"after a reset the overlord stands where he was put, as long as that cell is open, and nobody holds him")
	h = main.send_hero(0)
	guard = 0.0
	while not h.carrying and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
	_run(main, 1.5)                                   # a few steps on the way back
	var held: bool = h.carrying and main.lord_carrier == h and h.present
	h.hurt(99999)
	var dropped: Vector2i = main.lord_cell
	_check(held and not main.lost and main.lord_carrier == null and main.lord_finder == null and main.grid.is_open(dropped) and dropped != deep and dropped != entry,
		"when the hero carrying him falls the overlord stays where he was, behind it on the way out, and is anybody's to find again")

	var second: Node2D = main.send_hero(1)
	guard = 0.0
	while not main.lost and second.alive and guard < 60.0:
		_run(main, 0.1)
		guard += 0.1
	_check(main.lost and second.carrying and main.lord_carrier == second,
		"the next hero to see him there takes him up in its turn and carries him out (%.1f s)" % guard)
	main.load_map("small")
	_check(not main.lord_on_map() and not main.lost and main.lord_carrier == null, "a newly loaded map has no overlord and is not lost")


## What a run has come to, for telling two runs apart: the counters, every soil block and
## every crawler, plant, ant unit and tier-three creature.
func _fingerprint(main: Node) -> String:
	var out := str(main.counts)
	for y: int in main.grid.rows:
		for x: int in main.grid.cols:
			out += "%d," % main.grid.nutrient(Vector2i(x, y))
	for s: Node2D in main.mosses:
		out += "m%s:%d:%d " % [s.cell, s.hp, s.carried]
	for q: Node2D in main.plants:
		out += "p%s:%d:%d " % [q.cell, q.hp, q.collected]
	for a: Node2D in main.ants:
		out += "a%s:%d:%d:%d " % [a.cell, a.hp, a.carried, a.members]
	for b: Node2D in main.burrowers:
		out += "b%s:%d:%d " % [b.cell, b.hp, b.carried]
	return out


## ECO-024 / ECO-025: digging power and upgrades in the scene. Everything is switched back at
## the end.
func _scene_dig_power(main: Node) -> void:
	# off, as it is by default: digging is free and nothing is counted
	main.load_map("small")
	var free: bool = main.do_dig(Vector2i(1, 4)) and main.do_dig(Vector2i(11, 4)) and main.do_dig(Vector2i(5, 3))
	_check(free and not main.dig_power_on and not main.upgrades_on and main.dig_power == Eco.DIG_POWER_START and main.dig_stats.dug == 0
		and main.buy_upgrade("moss") != "" and main.tribe_level.moss == 1,
		"with both switches off digging costs nothing and no upgrade can be bought")

	# on: one point a block, and nothing without it
	main.dig_power_start = 2
	main.dig_power_on = true
	main.load_map("small")
	_frame_fail = ""
	var total: int = main.initial_total
	var far: bool = not main.do_dig(Vector2i(14, 2))
	var two: bool = main.do_dig(Vector2i(1, 4)) and main.do_dig(Vector2i(11, 4))
	var held: int = main.grid.nutrient(Vector2i(5, 3))
	var third: bool = main.do_dig(Vector2i(5, 3))
	_check(far and two and not third and main.dig_power == 0 and main.dig_stats.dug == 2 and main.dig_stats.refused == 1
		and main.grid.is_soil(Vector2i(5, 3)) and main.grid.nutrient(Vector2i(5, 3)) == held and main.ledger_total() == total,
		"with digging power on every block dug costs 1; at 0 the next block stays where it is, and a block that could not be dug anyway is not counted")

	# the end of a wave pays by what is alive
	for cell: Vector2i in [Vector2i(3, 4), Vector2i(4, 4), Vector2i(8, 4), Vector2i(9, 4), Vector2i(6, 6)]:
		main._spawn(cell, 2)
		main.initial_total += 2
	main._spawn_ant(Vector2i(10, 4), 0)
	var by: Dictionary = main.army_by_tribe()
	var h: Node2D = main.send_hero(0)
	var none_yet: bool = main.dig_power == 0 and not main.between_waves()
	var quick: int = Rules.time_bonus(1, main.wave_seconds())     # ECO-028: the time part, by how long the wave has taken
	h.hurt(9999)
	var first: int = main.dig_power
	_check(none_yet and by.moss == 5 and by.ant == 35 and by.t3 == 0 and Rules.army_bonus(1, 40, 0) == 20 and quick > 0 and first == 20 + quick and main.dig_stats.earned == first
		and main.dig_stats.waves_over == 1 and main._army_start == 40 and main._wave_began == main.sim_time and main.wave_seconds() == 0
		and main.between_waves() and main.do_dig(Vector2i(5, 3)) and main.dig_power == first - 1 and main.ledger_total() == main.initial_total,
		"when the last hero of the first wave is down the wave is settled: nothing left, 20 for the army gained (5 mosses at 1 and an ant unit at 35: 31 x 10 / 15) and the time part for a quick wave; the next wave's clock starts; the player can dig again")
	var came: int = main.send_wave(3)
	_run(main, Eco.HERO_WAVE_GAP + 0.2)
	var both: Array = main.heroes.filter(func(x: Node2D) -> bool: return x.present)
	var before: int = main.dig_power
	both[0].hurt(9999)
	var not_yet: bool = main.dig_power == before and main.dig_stats.waves_over == 1
	var want: int = Rules.next_dig_power(before, Rules.army_bonus(2, main.army_total(), main._army_start), Rules.time_bonus(2, main.wave_seconds()))
	both[1].hurt(9999)
	_check(came == 2 and both.size() == 2 and not_yet and main.dig_power == want and main.dig_stats.waves_over == 2 and main.dig_stats.earned == first + want - before
		and main.ledger_total() == main.initial_total and _frame_fail == "",
		"a wave of two is over only when both are out; the second wave settles what is left times 1.2 plus the army part for what was gained since the first plus the time part (%d in all)" % want
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# upgrades (ECO-025): settled when a wave is over, and what is born afterwards is another species
	main.load_map("small")
	main.upgrades_on = true
	main._spawn(Vector2i(3, 4), 2)
	main.initial_total += 2
	var old: Node2D = main.mosses[0]
	main.dig_power = 500
	var outside: String = main.buy_upgrade("moss")        # no settlement is open
	main._upgrade_due.append("moss")                      # the stand-in player's order
	h = main.send_hero(0)
	var bonus: int = Rules.army_bonus(1, main.army_total(), 0)
	var swift: int = Rules.time_bonus(1, main.wave_seconds())
	h.hurt(9999)                                          # the wave is over: the order is bought out of what is left, then the rest is settled
	main._spawn(Vector2i(4, 4), 2)
	main.initial_total += 2
	var young: Node2D = main.mosses[1]
	var text: String = main.settlement_text()
	_check(outside != "" and main.tribe_level.moss == 2 and main.dig_power == Rules.next_dig_power(500 - 100, bonus, swift) and main.dig_stats.spent_on_upgrades == 100 and main._upgrade_due.is_empty()
		and main.settling == 0 and old.level == 1 and old.hp == Eco.HP_INITIAL and old.hp_cap == Eco.HP_MAX and old.modulate == Color(1, 1, 1)
		and young.level == 2 and young.hp == 26 and young.hp_cap == 30 and young.modulate == Eco.SPECIES_TINT[1]
		and text.contains("苔·二型 → 苔·三型") and text.contains("300") and text.contains("蚂蚁 → 蚂蚁·二型"),
		"an upgrade cannot be bought outside the upgrade screen; ordered, it is bought out of what is left when the wave is over (the rest is settled after), and from then on a moss is born as the second species (26 / 30 HP, its own tint) while the one already there stays as it was")
	main.settling = 3                                     # a settlement open, as when it is played by hand
	main.dig_power = 249
	var poor: String = main.buy_upgrade("ant")
	main.dig_power = 400
	var ants_up: String = main.buy_upgrade("ant")
	var t3_short: String = main.buy_upgrade("t3")
	main.settling = 0
	main._spawn_ant(Vector2i(10, 4), 0)
	var unit: Node2D = main.ants[0]
	_check(poor != "" and ants_up == "" and t3_short != "" and main.dig_power == 150 and main.tribe_level.ant == 2 and main.tribe_level.t3 == 1
		and unit.level == 2 and unit.hp == 100 and unit.hp_cap == 200 and unit.modulate == Eco.SPECIES_TINT[1],
		"on the settlement screen 400 pays for the ants (250) and then not for the tier-three creatures (400); the next ant unit is born as the second species with 100 of 200 HP")
	h = main.send_hero(0)                                # the first hero of the original: attack 6
	var hit_old: int = main._blow(h, old, "moss")
	young.cell = h.cell
	main._on_moss_struck(young)
	var took: int = h.hp_max - h.hp
	_check(hit_old == Rules.damage(h.atk, Eco.MOSS_DEF) and main._blow(h, young, "moss") == Rules.damage(h.atk, 2)
		and took == Rules.damage(18, h.def) and took > Rules.damage(Eco.MOSS_ATK, h.def),
		"a second-species moss hits a hero with its own 18 attack (%d a blow) and is hit against its own defence" % took)
	h.hurt(9999)

	# upgrades without digging power are free
	main.dig_power_on = false
	main.settling = 9
	var free_t3: String = main.buy_upgrade("t3")
	var top: bool = main.buy_upgrade("moss") == "" and main.buy_upgrade("moss") != "" and main.tribe_level.moss == 3
	main.settling = 0
	var t3: Node2D = main._spawn_burrower(Vector2i(9, 4), 8)
	main.initial_total += 8
	_check(free_t3 == "" and main.dig_stats.spent_on_upgrades == 350 and t3.level == 2 and t3.hp == 98 and t3.hp_cap == 154 and top
		and main.ledger_total() == main.initial_total,
		"with digging power off an upgrade is free; a second-species tier-three creature is born with 98 of 154 HP; the third species is the last")
	main.upgrades_on = false
	main._spawn(Vector2i(7, 4), 2)
	main.initial_total += 2
	_check(main.mosses[main.mosses.size() - 1].level == 1 and main.tribe_level.moss == 3,
		"with upgrades switched off again whatever is born is of the first species")
	main.do_reset()
	_check(main.tribe_level.moss == 1 and main.tribe_level.ant == 1 and main.tribe_level.t3 == 1 and main.dig_stats.upgrades == 0 and main.dig_power == main.dig_power_start,
		"a reset puts every tribe back to its first species and the digging power back to the opening sum")

	# the stand-in player waits for power instead of skipping its digs, and keeps what an order costs
	main.dig_power_start = 3
	main.dig_power_on = true
	main.load_map("small")
	main.demo_on = true
	_frame_fail = ""
	_run(main, 20.0)
	var stalled: bool = main.dig_stats.dug == 3 and main._demo_i == 3 and main.dig_stats.refused == 0 and main._demo_hold > 10.0
	main.dig_power = 50
	_run(main, 1.0)
	var one_more: bool = main.dig_stats.dug == 4
	_run(main, 3.5)
	_check(stalled and one_more and main.dig_stats.dug == 5 and _frame_fail == "",
		"out of digging power the demo's digs wait where they are; when power comes back they go on one at a time, not all at once"
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))
	main.upgrades_on = true
	main._upgrade_due.append("ant")
	main.dig_power = 251
	var spare: bool = main._player_may_dig()
	main.dig_power = 250
	var keeps: bool = not main._player_may_dig()
	main._upgrade_tick()
	var waits: bool = main.tribe_level.ant == 1          # not bought between settlements
	main.settling = 1
	main._buy_due()
	main.settling = 0
	_check(spare and keeps and waits and main.tribe_level.ant == 2 and main.dig_power == 0 and main._upgrade_due.is_empty() and not main._player_may_dig(),
		"with an upgrade ordered the stand-in player digs only what leaves its price, and the order is bought at the next settlement, not before")

	# upgrades on but nothing bought: the run is what it was; with second species about it is another run
	main.dig_power_on = false
	main.upgrades_on = false
	main.load_map("small")
	main.demo_on = true
	_frame_fail = ""
	_run(main, 150.0, 1.0 / 30.0)
	var plain := _fingerprint(main)
	main.upgrades_on = true
	main.load_map("small")
	main.demo_on = true
	_run(main, 150.0, 1.0 / 30.0)
	var same: bool = _fingerprint(main) == plain
	main.load_map("small")
	main.settling = 1
	for tribe: String in Eco.TRIBES:
		main.buy_upgrade(tribe)
	main.settling = 0
	main.demo_on = true
	_run(main, 150.0, 1.0 / 30.0)
	var second := 0
	for s: Node2D in main.mosses:
		second += 1 if s.level == 2 else 0
	_check(same and second == main.mosses.size() and second > 0 and _fingerprint(main) != plain and main.ledger_total() == main.initial_total and _frame_fail == "",
		"150 s of the demo with upgrades on and none bought end exactly as with them off; with every tribe at its second species the run goes differently (they live by their own HP) and the ledger holds"
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))

	main.upgrades_on = Eco.UPGRADES_ON
	main.dig_power_on = Eco.DIG_POWER_ON
	main.dig_power_start = Eco.DIG_POWER_START
	main.load_map("small")


## ECO-040: the turns a tunnel dug along `route` takes, counted from the open cell it starts
## beside (the one straight behind its first step, if that is open); -1 if `route` is no way a
## tunnel can be dug along: a block that is not soil, a step that is not to the block beside,
## a first block that touches no open cell.
func _route_turns(g: RefCounted, route: Array[Vector2i]) -> int:
	if route.is_empty():
		return -1
	var touches := false
	for d: Vector2i in Eco.N4:
		touches = touches or g.is_open(route[0] + d)
	if not touches:
		return -1
	var turns := 0
	for i in route.size():
		if not g.is_soil(route[i]):
			return -1
		if i == 0:
			continue
		var step: Vector2i = route[i] - route[i - 1]
		if absi(step.x) + absi(step.y) != 1:
			return -1
		if i == 1:
			turns += 0 if g.is_open(route[0] - step) else 1
		elif step != route[i - 1] - route[i - 2]:
			turns += 1
	return turns


## ECO-040: the way a press digs to a block that touches no tunnel, and the cells a drag
## passes over.
func _hand_rules() -> void:
	var field: Array[String] = ["#########", "#.......#", "#.o.....#", "#.......#", "#.......#", "#########"]
	var g := _grid(field, _zeros(field))
	var beside: Array[Vector2i] = Rules.dig_route(Vector2i(3, 2), g)
	var straight: Array[Vector2i] = Rules.dig_route(Vector2i(6, 2), g)
	var in_line := straight.size() == 4
	for i in straight.size():
		in_line = in_line and straight[i] == Vector2i(3 + i, 2)
	var bent: Array[Vector2i] = Rules.dig_route(Vector2i(5, 4), g)
	_check(beside.size() == 1 and beside[0] == Vector2i(3, 2) and in_line
		and bent.size() == 5 and bent[4] == Vector2i(5, 4) and _route_turns(g, bent) == 1,
		"the way dug to a block is the shortest from a tunnel through soil: the block alone when it is beside one, a straight line where there is one, one turn where it takes one")

	var blocked: Array[String] = ["#########", "#.......#", "#.o.#...#", "#.......#", "#.......#", "#########"]
	var gb := _grid(blocked, _zeros(blocked))
	var past_rock: Array[Vector2i] = Rules.dig_route(Vector2i(6, 2), gb)
	var gd := _grid(field, _zeros(field))
	gd.make_den(Vector2i(4, 2))
	var past_den: Array[Vector2i] = Rules.dig_route(Vector2i(6, 2), gd)
	_check(past_rock.size() == 6 and past_rock[5] == Vector2i(6, 2) and _route_turns(gb, past_rock) == 2
		and past_den.size() == 6 and past_den[5] == Vector2i(6, 2) and _route_turns(gd, past_den) == 2,
		"it goes round rock and round a den, by the shortest way round and with the fewest turns")

	var shut: Array[String] = ["#######", "#o.#.##", "####.##", "#######"]
	var gs := _grid(shut, _zeros(shut))
	_check(Rules.dig_route(Vector2i(4, 1), gs).is_empty() and Rules.dig_route(Vector2i(1, 1), gs).is_empty()
		and Rules.dig_route(Vector2i(0, 0), gs).is_empty() and Rules.dig_route(Vector2i(-3, 9), gs).is_empty()
		and Rules.dig_route(Vector2i(4, 2), gd).is_empty(),
		"there is no way to soil shut in by rock, nor to a cell that is open, rock, a den or off the map")

	var flat: Array[Vector2i] = Rules.cells_along(Vector2i(0, 0), Vector2i(3, 0))
	var slant: Array[Vector2i] = Rules.cells_along(Vector2i(0, 0), Vector2i(2, 2))
	var back: Array[Vector2i] = Rules.cells_along(Vector2i(0, 0), Vector2i(-1, -3))
	var stepwise := true
	for line: Array in [flat, slant, back]:
		var at := Vector2i(0, 0)
		for c: Vector2i in line:
			stepwise = stepwise and absi(c.x - at.x) + absi(c.y - at.y) == 1
			at = c
	_check(flat.size() == 3 and flat[2] == Vector2i(3, 0) and slant.size() == 4 and slant[3] == Vector2i(2, 2)
		and back.size() == 4 and back[3] == Vector2i(-1, -3) and stepwise
		and Rules.cells_along(Vector2i(5, 5), Vector2i(5, 5)).is_empty(),
		"the cells a drag passes over run from the one after its start to its end, each a step up, down, left or right from the one before")


## ECO-040: the new hand in the scene. The press and the stroke are called as the mouse calls
## them; the mouse itself, the lines beside it and what is drawn are not checked here.
func _scene_hand(main: Node) -> void:
	main.dig_power_start = 10
	main.dig_power_on = true
	main.load_map("small")
	_frame_fail = ""
	var total: int = main.initial_total
	# (13, 2) is five blocks from the tunnel's end at (10, 4), whichever of the two ways is taken
	var far_before: bool = main.grid.is_soil(Vector2i(13, 2)) and not main.grid.can_dig(Vector2i(13, 2))
	main._hand_begin(Vector2i(13, 2))
	var joined: bool = main.grid.is_open(Vector2i(13, 2)) and main.dig_power == 5 and main.dig_stats.dug == 5 and main._hand_tally.blocks == 5
	# a stroke goes on over the blocks the mouse passes: two more to the right
	for c: Vector2i in Rules.cells_along(Vector2i(13, 2), Vector2i(15, 2)):
		main._hand_dig_to(c)
	var along: bool = main.grid.is_open(Vector2i(14, 2)) and main.grid.is_open(Vector2i(15, 2)) and main.dig_power == 3 and main._hand_tally.blocks == 7
	# rock and open cells cost nothing and the stroke goes on over them
	main._hand_dig_to(Vector2i(16, 2))
	main._hand_dig_to(Vector2i(14, 2))
	var nothing: bool = main.dig_power == 3 and main._hand_down
	# the power runs out on the way: (2, 7) is three blocks below the tunnel, and three are left; (4, 1) after it gets none
	main._hand_begin(Vector2i(2, 7))
	var spent: bool = main.grid.is_open(Vector2i(2, 7)) and main.dig_power == 0
	main._hand_begin(Vector2i(4, 1))
	var stopped: bool = main.grid.is_soil(Vector2i(4, 1)) and main.grid.is_soil(Vector2i(4, 3)) and main.dig_power == 0 and not main._hand_down
	_check(far_before and joined and along and nothing and spent and stopped and main.ledger_total() == total,
		"a press on soil that touches no tunnel digs the way to it and pays for every block, a stroke digs on over the soil it passes, and both stop where the digging power ends; the ledger holds")
	main._hand_down = false
	main.dig_power_on = Eco.DIG_POWER_ON
	main.dig_power_start = Eco.DIG_POWER_START
	main.load_map("small")


## ECO-041. The long dungeon: time runs on in it. Upgrades are bought at any time; its first
## party comes in when its time is up, with no screen for the overlord, and he is not moved
## while heroes are in; a party over is settled there and then by the unchanged sums and the
## next party's time begins; the hand works on pause by its switch. A short dungeon beside it
## is what it was. (The heroes are struck down by the check itself.)
func _scene_long(main: Node) -> void:
	main.start_dungeon(Eco.DUNGEON_LONG)
	_frame_fail = ""
	var spec: Dictionary = Eco.DUNGEONS[Eco.DUNGEON_LONG]
	var wait: Array = spec.seconds
	var price := Rules.upgrade_cost("moss", 1)
	var opens: bool = main._dungeon_long() and main.dungeon_phase == main.DG_DIG and main.dungeon_wave == 1 and is_equal_approx(main.dungeon_left, float(wait[0])) \
		and main.dig_power == int(spec.start) and main.lord_cell.x >= 0 and main.grid.cols == int(spec.cols) and main.grid.rows == int(spec.rows)
	var bought: bool = main.buy_upgrade("moss") == "" and main.tribe_level.moss == 2 and main.dig_power == int(spec.start) - price and main._long_spent == price
	main.paused = true
	var hand_on_pause: bool = not main._pause_blocks() and main._hand_can_dig()
	main.pause_acts = false
	var look_on_pause: bool = main._pause_blocks() and not main._hand_can_dig()
	main.pause_acts = Eco.PAUSE_ACTS
	main.paused = false
	# its time runs out: the party is in, and no screen has held the game
	var held := false
	var t := 0.0
	while main.dungeon_phase == main.DG_DIG and t < 200.0:
		main.sim_advance(0.1)
		t += 0.1
		held = held or main.dungeon_holds()
	var came: bool = main.dungeon_phase == main.DG_FIGHT and not held and absf(t - float(wait[0])) < 0.25 and not main.between_waves()
	var stays: bool = main.place_lord(main.lord_cell + Vector2i(0, -1)) != ""
	# the party is struck down: settled there and then, and the second party's time has begun
	var before: int = main.dig_power
	while main.dungeon_phase == main.DG_FIGHT and t < 400.0:
		for h in main.heroes.duplicate():
			if h.present:
				h.hurt(99999)
		main.sim_advance(0.1)
		t += 0.1
		held = held or main.dungeon_holds()
	var info: Dictionary = main._dungeon_last.get("info", {})
	var settled: bool = main.dungeon_phase == main.DG_DIG and not held and main.dungeon_wave == 2 and main.settling == 0 \
		and main.dungeon_ranks.size() == 1 and main.dungeon_ranks[0] == -1 and int(info.get("kept", -1)) == before \
		and main.dig_power == Rules.next_dig_power(before, int(info.get("bonus", 0)), int(info.get("time", 0))) \
		and absf(main.dungeon_left - float(wait[1])) < 0.25 and int(main._dungeon_last.get("bought", -1)) == price and main._long_spent == 0
	_check(opens and bought and hand_on_pause and look_on_pause and came and stays and settled,
		"the long dungeon: an upgrade is bought at any time, the first party comes in with nothing held for the overlord and he is not moved while it is in, a party over is settled there and then and the next one's time begins, and the hand works on pause by its switch")
	# a short dungeon beside it: no upgrade outside a settlement, no hand on pause
	main.start_dungeon(0)
	main.paused = true
	var short_as_before: bool = not main._dungeon_long() and main.buy_upgrade("moss") != "" and main._pause_blocks() and not main._hand_can_dig()
	main.paused = false
	_check(short_as_before, "a short dungeon is what it was: upgrades only at a settlement, and no digging while it is paused")
	main.leave_dungeon()
	main.load_map("small")


## ECO-042: what a knock takes, how many kill, and which body the pointer means.
func _knock_rules() -> void:
	_check(Rules.knock_damage(Eco.HP_MAX) == 6 and Rules.knock_damage(Eco.BUD_MAX_HP) == 3 and Rules.knock_damage(Eco.FLOWER_MAX_HP) == 6
		and Rules.knock_damage(Eco.ANT_HP_MAX) == 19 and Rules.knock_damage(Rules.ant_hp_cap(1)) == 9 and Rules.knock_damage(Eco.BURROWER_HP_MAX) == 27
		and Rules.knock_damage(3) == 1,
		"a knock takes 30 in 100 of the full HP in whole numbers: 6 of a moss's 21, 3 of a bud's 10, 19 of an ant unit's 64 (9 of the 32 it has with one ant), 27 of a tier-three creature's 90; never under 1")
	_check(Rules.knocks_to_kill(Eco.HP_MAX, Eco.HP_MAX) == 4 and Rules.knocks_to_kill(Eco.BUD_MAX_HP, Eco.BUD_MAX_HP) == 4
		and Rules.knocks_to_kill(Eco.FLOWER_MAX_HP, Eco.FLOWER_MAX_HP) == 4 and Rules.knocks_to_kill(Eco.BURROWER_HP_MAX, Eco.BURROWER_HP_MAX) == 4
		and Rules.ant_knocks_to_kill(Eco.ANT_HP_MAX, 2) == 4 and Rules.ant_knocks_to_kill(Rules.ant_hp_cap(1), 1) == 4,
		"four knocks kill from full HP, as in the original")
	_check(Rules.knocks_to_kill(Eco.HP_INITIAL, Eco.HP_MAX) == 3 and Rules.knocks_to_kill(6, Eco.HP_MAX) == 1 and Rules.knocks_to_kill(7, Eco.HP_MAX) == 2
		and Rules.knocks_to_kill(0, Eco.HP_MAX) == 0 and Rules.knocks_to_kill(Eco.BURROWER_HP_INITIAL, Eco.BURROWER_HP_MAX) == 3
		and Rules.ant_knocks_to_kill(Eco.ANT_HP_INITIAL, 2) == 3 and Rules.ant_knocks_to_kill(20, 1) == 3,
		"from less HP fewer knocks kill: three for a newborn moss, ant unit or tier-three creature; an ant unit's count follows its cap as one ant dies")
	var mids := PackedVector2Array([Vector2(10, 0), Vector2(30, 0)])
	var halves := PackedVector2Array([Vector2(20, 10), Vector2(20, 10)])
	_check(Rules.knock_pick(Vector2(0, 0), mids, halves) == 0 and Rules.knock_pick(Vector2(25, 0), mids, halves) == 1
		and Rules.knock_pick(Vector2(20, 0), mids, halves) == 0 and Rules.knock_pick(Vector2(100, 0), mids, halves) == -1
		and Rules.knock_pick(Vector2(30, 0), PackedVector2Array([Vector2(10, 0)]), PackedVector2Array([Vector2(20, 10)])) == 0
		and Rules.knock_pick(Vector2(24.2, 7.1), PackedVector2Array([Vector2(10, 0)]), PackedVector2Array([Vector2(20, 10)])) == -1
		and Rules.knock_pick(Vector2(0, 0), PackedVector2Array(), PackedVector2Array()) == -1,
		"the pointer means the body it is on whose middle is nearest - of two as near the earlier - and none when it is on none; a body is an oval, not its box")


## ECO-042: the player's knock in the scene. The knock, what the pointer means (--hover's cell
## stands in for the mouse) and a right press are called as the mouse calls them; the held
## button, the ring and the lines beside the mouse are not checked here.
func _scene_knock(main: Node) -> void:
	var knock_was: bool = main.knock_new
	main.knock_new = true
	main.dig_power_start = 10
	main.dig_power_on = true
	main.load_map("small")
	_frame_fail = ""
	for c: Vector2i in [Vector2i(5, 3), Vector2i(5, 5), Vector2i(7, 5)]:
		main.do_dig(c, true)
	if main.mosses.size() != 3:
		_check(false, "three blocks of the small map dug give three mosses")
		return
	var total: int = main.initial_total
	var s: Node2D = main.mosses[0]
	var to_bud: Node2D = main.mosses[1]
	var to_flower: Node2D = main.mosses[2]
	# --- a moss
	var hp0: int = s.hp
	var one: int = Rules.knock_damage(s.hp_cap)
	var want: int = Rules.knocks_to_kill(hp0, s.hp_cap)
	var first: bool = not main.knock(s, "moss") and s.alive and s.hp == hp0 - one
	var n := 1
	while s.alive and n < 9:
		main.knock(s, "moss")
		n += 1
	_check(first and one == 6 and n == want and s.carried == 0 and main.knock_stats.moss == 1 and main.knock_stats.knocks == n
		and main.counts.slain_moss == 0 and main.counts.starved == 0 and main.ledger_total() == total,
		"a knock takes %d of a moss's %d HP, knock %d kills it, and what it carried is back in the soil; it is counted as knocked dead, not as slain or starved" % [one, hp0, want])
	# --- a bud and a flower
	main._make_bud(to_bud)
	main._make_bud(to_flower)
	var bud: Node2D = main.plants[0]
	var flower: Node2D = main.plants[1]
	flower.stage = Plant.Stage.FLOWER
	flower.hp = Eco.FLOWER_MAX_HP
	var mosses_then: int = main.mosses.size()
	var bud_knocks := 0
	while bud.alive and bud_knocks < 9:
		main.knock(bud, "plant")
		bud_knocks += 1
	var flower_knocks := 0
	while flower.alive and flower_knocks < 9:
		main.knock(flower, "plant")
		flower_knocks += 1
	_check(bud_knocks == 4 and flower_knocks == 4 and bud.collected == 0 and flower.collected == 0 and main.knock_stats.plant == 2
		and main.counts.withered == 0 and main.counts.broods == 0 and main.mosses.size() == mosses_then and main.ledger_total() == total,
		"four knocks kill a bud and a flower from full HP; what they had collected is back in the soil, and a flower knocked dead releases no brood")
	# --- an ant unit
	main.put_creature("ant", Vector2i(3, 4))
	total = main.initial_total          # put_creature brings its nutrient in from outside
	var a: Node2D = main.ants[0]
	var a_hp: int = a.hp
	var a_one: int = Rules.knock_damage(Rules.ant_hp_cap(a.members, a.hp_cap))
	var a_want: int = Rules.ant_knocks_to_kill(a.hp, a.members, a.hp_cap)
	main.knock(a, "ant")
	var a_first: bool = a.alive and a.hp == a_hp - a_one and a.members == 2
	main.knock(a, "ant")
	var a_second: bool = a.alive and a.members == 1 and main.counts.ant_lost == 1
	var a_knocks := 2
	while a.alive and a_knocks < 9:
		main.knock(a, "ant")
		a_knocks += 1
	_check(a_first and a_second and a_knocks == a_want and a_want == 3 and a.carried + a.body == 0 and main.knock_stats.ant == 1
		and main.counts.slain_ant_units == 0 and main.counts.ant_starved == 0 and main.ledger_total() == total,
		"an ant unit is knocked as one creature: %d of its %d HP at a knock, one ant dies when the HP no longer covers two, knock %d kills the unit, and what it held is back in the soil" % [a_one, a_hp, a_want])
	# --- a tier-three creature: out in a tunnel it can be knocked, in the soil it is not there to knock
	var d := Vector2i(9, 4)
	main.put_creature("t3", d)
	total = main.initial_total
	var b: Node2D = main.burrowers[0]
	var seen_out := false
	for m: Array in main._knock_bodies(d):
		seen_out = seen_out or m[0] == b
	var b_want: int = Rules.knocks_to_kill(b.hp, b.hp_cap)
	var b_knocks := 0
	while b.alive and b_knocks < 9:
		main.knock(b, "t3")
		b_knocks += 1
	main.put_creature("t3", d)
	var under: Node2D = main.burrowers[main.burrowers.size() - 1]
	under.enter_soil(Vector2i(9, 3))
	var hidden := true
	for m: Array in main._knock_bodies(d):
		hidden = hidden and m[0] != under
	_check(seen_out and b_knocks == b_want and b_want == 3 and b.carried == 0 and main.knock_stats.t3 == 1 and hidden
		and main.counts.slain_t3 == 0 and main.counts.burrower_died == 0 and main.ledger_total() == main.initial_total,
		"a tier-three creature out in a tunnel can be knocked - knock %d kills it and what it held is back in the soil - and one in the soil is not among what can be knocked" % b_want)
	_check(main.dig_power == 10 - 3 and main.dig_stats.dug == 3 and main.knock_stats.knocks == n + bud_knocks + flower_knocks + a_knocks + b_knocks,
		"no knock took digging power: after three blocks dug and %d knocks it stands at 7 of 10" % main.knock_stats.knocks)
	main.dig_power_on = Eco.DIG_POWER_ON
	main.dig_power_start = Eco.DIG_POWER_START
	# --- what the pointer means, and a right press
	main.load_map("small")
	main.do_dig(Vector2i(5, 3), true)
	var m1: Node2D = main.mosses[0]
	main._hover_fixed = m1.cell
	var aim: Dictionary = main._knock_find()
	var on_moss: bool = aim.get("kind", "") == "moss" and aim.get("node") == m1 and (aim.get("marks", []) as Array).size() == 1
	main.knock_new = false
	var old_none: bool = main._knock_find().is_empty()
	main.knock_new = true
	main._hover_fixed = Vector2i(2, 4)      # an open cell with nothing on it
	var none_on_empty: bool = main._knock_find().is_empty()
	main._hover_fixed = Vector2i(1, 1)      # soil
	var none_on_soil: bool = main._knock_find().is_empty()
	main._hover_fixed = m1.cell
	var m_hp: int = m1.hp
	main._knock_press()
	var pressed: bool = m1.hp == m_hp - Rules.knock_damage(m1.hp_cap) and main._knock_held == m1
	main._knock_frame(1.0)                  # no button is down: the press is over, and no knock follows
	var let_go: bool = main._knock_held == null and m1.hp == m_hp - Rules.knock_damage(m1.hp_cap)
	_check(on_moss and old_none and none_on_empty and none_on_soil and pressed and let_go,
		"a right press knocks the creature the pointer is on, once; on an empty cell or on soil it finds nothing, and with the mouse of before nothing anywhere")
	# --- a trap under an ant unit: the trap comes first (pulling it harms nothing), then the unit
	var tc := Vector2i(8, 4)
	main._set_trap("stakes", tc, Eco.SKILLS.stakes[0], null)
	main.put_creature("ant", tc)
	var unit: Node2D = main.ants[0]
	var unit_hp: int = unit.hp
	main._hover_fixed = tc
	var trap_first: bool = main._knock_find().get("kind", "") == "trap"
	main._knock_press()
	var pulled: bool = main.traps.is_empty() and int(main.trap_counts.get("pulled", 0)) == 1 and unit.hp == unit_hp and main._knock_held == null
	var then_unit: bool = main._knock_find().get("kind", "") == "ant" and (main._knock_find().get("marks", []) as Array).size() == unit.members
	_check(trap_first and pulled and then_unit, "with a trap and an ant unit under the pointer a right press pulls the trap out and does not touch the unit; after that the pointer means the unit, both its ants")
	# --- the entrance of a dungeon
	main.start_dungeon(0)
	main._hover_fixed = main.hero_entry()
	var entry_aim: bool = main._knock_find().get("kind", "") == "entry"
	main.paused = true
	var none_on_pause: bool = main._knock_find().is_empty()
	main.paused = false
	main.knock_new = false
	var entry_old: bool = main._knock_find().is_empty()
	main.knock_new = true
	main._knock_press()
	var called: bool = main.dungeon_phase != main.DG_DIG and main._dungeon_called
	_check(entry_aim and none_on_pause and entry_old and called,
		"in a dungeon's digging phase a right press on the entrance cell is the knock on the entrance (with nobody to answer its question the heroes come at once); not while a short dungeon is paused, and not with the mouse of before")
	main._hover_fixed = Vector2i(-1, -1)
	main.knock_new = knock_was
	main.leave_dungeon()
	main.load_map("small")


func _mapgen() -> void:
	var cols := Eco.GEN_COLS
	var rows := Eco.GEN_ROWS
	var m := MapGen.generate(cols, rows, 12345)
	var lines: Array[String] = m.layout
	var shape_ok := lines.size() == rows and lines[0].length() == cols
	for y in rows:
		for x in cols:
			var ch := lines[y][x]
			var border := x == 0 or y == 0 or x == cols - 1 or y == rows - 1
			var shaft := x == Eco.GEN_ENTRANCE_COL and y >= 1 and y <= Eco.GEN_ENTRANCE_DEPTH
			var want := "#" if border else ("o" if shaft else ".")
			shape_ok = shape_ok and ch == want
	_check(shape_ok, "generated map is %d x %d: rock border, entrance shaft from the top, soil everywhere else" % [cols, rows])

	var again := MapGen.generate(cols, rows, 12345)
	var other := MapGen.generate(cols, rows, 54321)
	_check(again.nutrient == m.nutrient and other.nutrient != m.nutrient, "the same seed gives the same nutrient, another seed a different one")

	var counts := MapGen.scaled_counts((cols - 2) * (rows - 2))
	var soil := 0
	var holding := 0
	var low := 0
	var max_v := 0
	var elevens := 0
	var values: PackedInt32Array = m.nutrient
	for y in rows:
		for x in cols:
			if lines[y][x] != ".":
				continue
			var v := values[y * cols + x]
			soil += 1
			holding += 1 if v > 0 else 0
			low += 1 if v >= 1 and v <= 3 else 0
			max_v = maxi(max_v, v)
			elevens += 1 if v == MapGen.LV2_SEED_VALUE else 0
	_check(m.clusters.size() == counts.clusters and counts.clusters == 3 and counts.lv2 == 2,
		"cluster and level-2 seed counts scale with area from the old 70 x 40 map (%d clusters, %d seeds)" % [counts.clusters, counts.lv2])
	_check(max_v <= MapGen.MAX_INITIAL and elevens == m.lv2.size() and m.lv2.size() <= counts.lv2,
		"no level 3 at the start; level 2 appears only at the seed points (max %d, %d seeds)" % [max_v, m.lv2.size()])
	var share := float(holding) / soil
	_check(share > 0.35 and share < 0.8 and low > holding / 3, "background scatter plus clusters: %d%% of soil holds nutrient, mostly low values" % roundi(share * 100.0))

	var seeds_in_clusters := true
	for p: Vector2i in m.lv2:
		var inside := false
		for c: Dictionary in m.clusters:
			if MapGen._norm_dist(p.x, p.y, c) <= 0.55:
				inside = true
		seeds_in_clusters = seeds_in_clusters and inside
	_check(seeds_in_clusters, "level-2 seed points sit in the dense middle of a cluster")

	# The demo plan can be dug in order from the entrance.
	var g := Grid.new()
	g.load_layout(m.layout)
	g.load_nutrient_values(m.nutrient)
	var plan := MapGen.demo_plan(cols, rows, m.clusters)
	var plan_ok := plan.size() > 20
	for c in plan:
		plan_ok = plan_ok and (g.is_open(c) or g.dig_out(c) >= 0)
	_check(plan_ok, "the demo dig plan (%d cells) can be dug in order from the entrance" % plan.size())

	_check(Soil.tier(0) == 0 and Soil.tier(1) == 1 and Soil.tier(9) == 1 and Soil.tier(10) == 2
		and Soil.tier(16) == 2 and Soil.tier(17) == 3, "soil look bands follow what hatches: 0 / 1-9 / 10-16 / 17+")


func _scene_generated(main: Node) -> void:
	main.load_map("gen", Eco.GEN_SEED)
	var grid: RefCounted = main.grid
	_check(grid.cols == Eco.GEN_COLS and grid.rows == Eco.GEN_ROWS and main.ledger_total() == main.initial_total and main.initial_total > 300,
		"the scene loads the generated map (%d nutrient in the soil)" % main.initial_total)
	main.demo_on = true
	_frame_fail = ""
	_run(main, 200.0)
	var n: Dictionary = main.counts
	_check(_frame_fail == "" and n.born_dug > 5 and n.buds >= 1 and n.blooms >= 1 and n.broods >= 1,
		"200 s of demo on the generated map: every invariant holds and the cycle runs (dug-born %d, buds %d, blooms %d)" % [n.born_dug, n.buds, n.blooms]
		+ ("" if _frame_fail == "" else "  -> " + _frame_fail))
	_check(n.born_ant >= 1 and n.eaten_moss >= 1 and n.eaten_bud + n.eaten_flower >= 1,
		"an ant unit hatched from the rich soil the demo digs and ate mosses (%d) and buds or flowers (%d)" % [n.eaten_moss, n.eaten_bud + n.eaten_flower])
	var waited := 200.0
	while main.counts.nests == 0 and waited < 600.0:
		_run(main, 20.0)
		waited += 20.0
	_check(_frame_fail == "" and n.nests == 1 and n.hauled >= Eco.NEST_MATURE_CARRIED and main.nests.size() == 1,
		"... and once full it settled and planted a nest (brought in %d by %.0f s)" % [n.hauled, waited])
	var before: int = main.initial_total
	main.load_map("gen", 777)
	_check(main.initial_total != before and main.mosses.is_empty() and main.plants.is_empty(), "loading another seed builds a different map and clears every creature")
	main.load_map("gen", Eco.GEN_SEED)
	_check(main.initial_total == before, "loading the default seed again gives the same map")


# ------------------------------------------------------------------ the real scene

func _on_ecology(s: Node2D, res: Dictionary) -> void:
	var last: int = _watched.get(s.uid, 0)
	_events.append({"action": res.action, "gap": s.total_moves - last, "carried": res.carried})
	_watched[s.uid] = s.total_moves
	if res.action == "release":
		for c: Vector2i in res.cells:
			if s.grid.nutrient(c) < 2:
				_frame_fail = "released onto soil that had no nutrient at %s" % c


func _on_arrived(s: Node2D) -> void:
	_visited[s.cell] = true


func _hook(main: Node) -> void:
	for s in main.mosses:
		if not s.ecology_done.is_connected(_on_ecology):
			s.ecology_done.connect(_on_ecology)
			s.arrived.connect(_on_arrived)


func _frame_checks(main: Node) -> void:
	if _frame_fail != "":
		return
	if main.ledger_total() != main.initial_total:
		_frame_fail = "nutrient not conserved at t=%.2f: %d vs %d" % [main.sim_time, main.ledger_total(), main.initial_total]
	var limit: float = main.LANE + main.BROOD_SPREAD_MAX + 0.001
	for s in main.mosses:
		if not main.grid.is_open(Spec.cell_of(s.pos)):
			_frame_fail = "moss %d logical position in a solid cell at t=%.2f" % [s.uid, main.sim_time]
		if s.visible and not main.grid.is_open(Spec.cell_of(s.visual_pos())):
			_frame_fail = "moss %d drawn inside a solid cell at t=%.2f" % [s.uid, main.sim_time]
		var off: Vector2 = (s.visual_pos() - s.pos).abs()
		if maxf(off.x, off.y) > limit:
			_frame_fail = "moss %d visual shift too large at t=%.2f" % [s.uid, main.sim_time]
		if s.carried < 0 or s.carried > Eco.NUTRIENT_CAPACITY:
			_frame_fail = "moss %d carries %d" % [s.uid, s.carried]
		if not s.alive and s.carried != 0:
			_frame_fail = "dead moss %d still carries %d" % [s.uid, s.carried]
	for a in main.ants:
		if not main.grid.is_open(Spec.cell_of(a.pos)):
			_frame_fail = "ant %d logical position in a solid cell at t=%.2f" % [a.uid, main.sim_time]
		for q: Vector2 in a.ant_points():
			if not main.grid.is_open(Spec.cell_of(q)):
				_frame_fail = "ant %d drawn inside a solid cell at t=%.2f" % [a.uid, main.sim_time]
		if a.carried < 0 or a.carried > Eco.ANT_NUTRIENT_CAPACITY:
			_frame_fail = "ant %d carries %d" % [a.uid, a.carried]
		if a.alive and (a.hp <= 0 or a.hp > Rules.ant_hp_cap(a.members) or a.members < 1):
			_frame_fail = "ant %d has hp %d with %d alive at t=%.2f" % [a.uid, a.hp, a.members, main.sim_time]
		if not a.alive and a.carried + a.body != 0:
			_frame_fail = "dead ant %d still carries %d" % [a.uid, a.carried + a.body]
		if a.nest != null and not main.nests.has(a.nest):
			_frame_fail = "ant %d belongs to a nest that is gone at t=%.2f" % [a.uid, main.sim_time]
	for n in main.nests:
		if n.store < 0 or n.store > Rules.nest_store_cap():
			_frame_fail = "nest %d stores %d at t=%.2f" % [n.uid, n.store, main.sim_time]
		if n.has_mother != (n.mother_body > 0):
			_frame_fail = "nest %d: mother %s but she holds %d" % [n.uid, n.has_mother, n.mother_body]
		if n.workers_alive() > Eco.NEST_WORKER_MAX:
			_frame_fail = "nest %d has %d units at t=%.2f" % [n.uid, n.workers_alive(), main.sim_time]
		if n.fungus.is_empty() or n.fungus[0] != n.cell or n.fungus.size() > Eco.NEST_FUNGUS_MAX:
			_frame_fail = "nest %d fungus cells %s at t=%.2f" % [n.uid, n.fungus, main.sim_time]
		for f: Vector2i in n.fungus:
			if not main.grid.is_open(f):
				_frame_fail = "nest %d has fungus in a solid cell %s" % [n.uid, f]
	for b in main.burrowers:
		if not b.alive:
			if b.carried != 0:
				_frame_fail = "dead creature %d still carries %d" % [b.uid, b.carried]
			continue
		if b.in_soil != main.grid.is_soil(b.cell) or (b.in_soil and not Rules.is_wall_cell(b.cell, main.grid)):
			_frame_fail = "creature %d in %s: in_soil %s does not match the map at t=%.2f" % [b.uid, b.cell, b.in_soil, main.sim_time]
		if b.hp <= 0 or b.hp > Eco.BURROWER_HP_MAX or b.carried < 0:
			_frame_fail = "creature %d has hp %d and carries %d at t=%.2f" % [b.uid, b.hp, b.carried, main.sim_time]
		if (b.phase == Burrower.Phase.LURK or b.phase == Burrower.Phase.BITE) and not main.grid.is_open(b.cell + b.face):
			_frame_fail = "creature %d looks out on a solid cell at t=%.2f" % [b.uid, main.sim_time]
		if b.den != null and (not main.dens.has(b.den) or b.den.keeper != b):
			_frame_fail = "creature %d keeps a den that is not its own at t=%.2f" % [b.uid, main.sim_time]
		if b.den != null and main.shared_dens:
			_frame_fail = "creature %d keeps a den while dens are shared at t=%.2f" % [b.uid, main.sim_time]
	for d in main.dens:
		if not main.grid.is_den(d.cell) or main.grid.is_soil(d.cell) or main.grid.is_open(d.cell):
			_frame_fail = "den %d at %s is not a den on the map at t=%.2f" % [d.uid, d.cell, main.sim_time]
		if Rules.den_breached(d.cell, main.grid):
			_frame_fail = "den %d at %s touches a tunnel and is still a den at t=%.2f" % [d.uid, d.cell, main.sim_time]
		if d.egg < 0 or d.egg > Eco.BURROWER_EGG_FULL or (d.egg == Eco.BURROWER_EGG_FULL and not main.shared_dens) or (d.egg > 0 and not d.has_egg):
			_frame_fail = "den %d: egg %s holds %d at t=%.2f" % [d.uid, d.has_egg, d.egg, main.sim_time]
		if d.keeper != null and (not d.keeper.alive or d.keeper.den != d):
			_frame_fail = "den %d is kept by a creature that is dead or keeps another at t=%.2f" % [d.uid, main.sim_time]
		if d.has_egg and d.keeper == null and not main.shared_dens:
			_frame_fail = "den %d has an egg and no keeper at t=%.2f" % [d.uid, main.sim_time]
		if main.shared_dens and (d.keeper != null or (d.has_egg and d.hatch_left < 0.0)):
			_frame_fail = "shared den %d has a keeper, or an egg that will not hatch, at t=%.2f" % [d.uid, main.sim_time]
	for h in main.heroes:
		if not h.present:
			continue
		if not main.grid.is_open(h.cell) or not main.grid.is_open(Spec.cell_of(h.pos)):
			_frame_fail = "hero %d in a solid cell at t=%.2f" % [h.uid, main.sim_time]
		if h.hp <= 0 or h.hp > h.hp_max:
			_frame_fail = "hero %d has hp %d of %d at t=%.2f" % [h.uid, h.hp, h.hp_max, main.sim_time]
	var taken: Dictionary = {}
	for p in main.plants:
		if not p.alive:
			if p.collected != 0:
				_frame_fail = "finished plant at %s still holds %d" % [p.cell, p.collected]
			continue
		if taken.has(p.cell):
			_frame_fail = "two buds or flowers in cell %s at t=%.2f" % [p.cell, main.sim_time]
		taken[p.cell] = true
		if not main.grid.is_open(p.cell):
			_frame_fail = "plant in a solid cell %s" % p.cell
		if p.stage == Plant.Stage.FLOWER and p.collected > Eco.FLOWER_MAX_COLLECT:
			_frame_fail = "flower at %s holds %d" % [p.cell, p.collected]


func _run(main: Node, seconds: float, step := 1.0 / 60.0) -> void:
	var t := 0.0
	while t < seconds:
		main.sim_advance(step)
		_hook(main)
		_frame_checks(main)
		t += step


func _scene(main: Node) -> void:
	# Soil holding 10 or more no longer hatches a moss (10..16 is kept for the predator).
	main.load_map("small")
	main.grid.add_nutrient(Vector2i(5, 3), 6)
	var ten: int = main.grid.nutrient(Vector2i(5, 3))
	var nine_ok: bool = Eco.SPAWN_MAX_SOIL_NUTRIENT == 9
	_check(ten == 9 and nine_ok, "mosses hatch from soil holding 1..9")
	main.grid.add_nutrient(Vector2i(5, 3), 1)
	_check(main.do_dig(Vector2i(5, 3), true) and main.mosses.is_empty(), "digging soil that holds 10 opens it without hatching a moss")

	main.load_map("small")
	var grid: RefCounted = main.grid
	var total: int = main.initial_total
	_check(total > 0 and grid.soil_total() == total, "scene starts with all nutrient in the soil (%d)" % total)

	_check(not main.do_dig(Vector2i(1, 1)) and not main.do_dig(Vector2i(0, 0)) and not main.do_dig(Vector2i(6, 3)),
		"cannot dig soil away from tunnels, rock, or an open cell")

	var plain := Vector2i(1, 4)
	_check(grid.nutrient(plain) == 0 and main.do_dig(plain) and main.mosses.is_empty() and grid.is_open(plain),
		"digging soil without nutrient opens the cell and hatches nothing")

	var rich := Vector2i(5, 2)         # 4 nutrient, next to the shaft cell (6, 2)
	var before: int = grid.nutrient(rich)
	_check(main.do_dig(rich) and main.mosses.size() == 1 and main.mosses[0].carried == 3 and before == 4
		and main.ledger_total() == total,
		"digging soil with 4 nutrient hatches one moss carrying 3; the last point is scattered, nothing lost")
	_check(main.mosses[0].cell == rich and grid.is_open(rich + main.mosses[0].dir) and main.mosses[0].hp == Eco.HP_INITIAL,
		"the newborn sits in the dug cell, faces an open way and has 16 HP")

	# The scripted demo, checked every frame, long enough for a full generation and more.
	main.do_reset()
	main.demo_on = true
	_events.clear()
	_visited.clear()
	_watched.clear()
	_run(main, 300.0)
	_check(_frame_fail == "", "300 s of demo: ledger, positions, carried amounts and one plant per cell hold every frame" + ("" if _frame_fail == "" else "  -> " + _frame_fail))
	var n: Dictionary = main.counts
	_check(n.buds >= 1 and n.blooms >= 1 and n.broods >= 1 and n.born_brood >= 1,
		"the whole cycle happens: buds %d, blooms %d, broods %d (%d newborns)" % [n.buds, n.blooms, n.broods, n.born_brood])
	_check(n.starved >= 1, "some mosses starved (%d)" % n.starved)
	var remainders := 0
	for e: Dictionary in grid.pool_entries:
		remainders += 1 if String(e.source).begins_with("flower-remainder") and not String(e.source).ends_with("no-soil-left") else 0
	_check(remainders == 0 and n.born_brood >= 2, "reproduction uses nothing up: newborns carry their share and no flower remainder goes to the floating pool")

	var absorbs := 0
	var releases := 0
	var min_gap := 99
	for e in _events:
		absorbs += 1 if e.action == "absorb" else 0
		releases += 1 if e.action == "release" else 0
		min_gap = mini(min_gap, e.gap)
	_check(absorbs > 0 and releases > 0, "mosses both absorbed (%d) and released (%d)" % [absorbs, releases])
	_check(min_gap >= Eco.ECOLOGY_COOLDOWN_MOVES, "at least %d completed moves between any two absorb / release actions (min %d)" % [Eco.ECOLOGY_COOLDOWN_MOVES, min_gap])

	var pace_ok := true
	for s in main.mosses:
		if s.alive:
			pace_ok = pace_ok and s.total_moves <= int(s.age) + 1 and s.total_moves >= int(s.age - s.start_delay) - 2
	_check(pace_ok, "pace is one cell per second for every living moss (turning is inside the step)")

	var changed := 0
	for y in grid.rows:
		for x in grid.cols:
			var c := Vector2i(x, y)
			if grid.is_soil(c) and grid.nutrient(c) != int(Eco.NUTRIENT[y][x]):
				changed += 1
	_check(changed > 0, "soil amounts changed through carrying and drawing (%d cells differ from the start)" % changed)

	# Fast-forward sized steps from a fresh start must not break anything either.
	main.do_reset()
	main.demo_on = true
	_frame_fail = ""
	_run(main, 200.0, 0.27)
	_check(_frame_fail == "" and main.counts.blooms >= 1, "fast-forward sized steps keep every invariant through the cycle" + ("" if _frame_fail == "" else "  -> " + _frame_fail))

	# Digging a new branch while the cycle runs changes where mosses go.
	var branch := Vector2i(1, 4)
	_visited.clear()
	_check(main.do_dig(branch), "can dig a new branch while mosses are moving")
	_run(main, 150.0)
	_check(_visited.has(branch) or main.count_alive() == 0, "a moss wandered into the newly dug branch (or none were left alive)")

	main.do_reset()
	var same := true
	for y in grid.rows:
		for x in grid.cols:
			var c := Vector2i(x, y)
			var want: int = Spec.ROCK if Eco.LAYOUT[y][x] == "#" else (Spec.OPEN if Eco.LAYOUT[y][x] == "o" else Spec.SOIL)
			same = same and grid.kind(c) == want and grid.nutrient(c) == (int(Eco.NUTRIENT[y][x]) if want == Spec.SOIL else 0)
	_check(same and main.mosses.is_empty() and main.plants.is_empty() and grid.pool_total == 0
		and grid.soil_total() == total, "reset restores the map and the nutrient and removes every moss, bud and flower")
