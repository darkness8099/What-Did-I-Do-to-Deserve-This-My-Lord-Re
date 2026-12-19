extends RefCounted
## Pure rules of the ecology test. No nodes, no drawing, no time: every function
## takes what it needs and returns what happened, so the self-test can call them directly.

const Eco := preload("res://scripts/eco/eco_spec.gd")
const Spec := preload("res://scripts/burrow/grid_spec.gd")


## One movement decision. `can_enter` is terrain only: other creatures never block.
##   straight if open; otherwise a free side (random if both are free);
##   otherwise back; otherwise stay.
## Returns {"moved": bool, "pos": Vector2i, "dir": Vector2i}.
static func next_step(pos: Vector2i, dir: Vector2i, can_enter: Callable, rng: RandomNumberGenerator) -> Dictionary:
	if can_enter.call(pos + dir):
		return {"moved": true, "pos": pos + dir, "dir": dir}
	var left := Vector2i(dir.y, -dir.x)
	var right := Vector2i(-dir.y, dir.x)
	var l_open: bool = can_enter.call(pos + left)
	var r_open: bool = can_enter.call(pos + right)
	if l_open and r_open:
		var pick := left if rng.randf() < 0.5 else right
		return {"moved": true, "pos": pos + pick, "dir": pick}
	if l_open:
		return {"moved": true, "pos": pos + left, "dir": left}
	if r_open:
		return {"moved": true, "pos": pos + right, "dir": right}
	if can_enter.call(pos - dir):
		return {"moved": true, "pos": pos - dir, "dir": -dir}
	return {"moved": false, "pos": pos, "dir": dir}


## One absorb / release check for a moss standing on `pos` carrying `carried`.
## Changes the grid. Returns {"action": "absorb" | "release" | "none", "carried": int,
## "cells": Array[Vector2i]} where cells is the soil taken from, or one entry per point given.
static func resolve_ecology(carried: int, pos: Vector2i, grid: RefCounted, rng: RandomNumberGenerator) -> Dictionary:
	var cells: Array[Vector2i] = []
	if carried <= Eco.ABSORB_AT_OR_BELOW:
		for d in Eco.N4:
			var c: Vector2i = pos + d
			if grid.has_nutrient(c):
				grid.add_nutrient(c, -1)
				cells.append(c)
				return {"action": "absorb", "carried": carried + 1, "cells": cells}
		return {"action": "none", "carried": carried, "cells": cells}
	if carried >= Eco.RELEASE_AT_OR_ABOVE:
		var surplus := carried - Eco.KEEP_ON_RELEASE
		var candidates: Array[Vector2i] = []
		for d in Eco.N4:
			if grid.has_nutrient(pos + d):
				candidates.append(pos + d)
		if surplus <= 0 or candidates.is_empty():
			return {"action": "none", "carried": carried, "cells": cells}
		for i in surplus:
			var c := candidates[rng.randi_range(0, candidates.size() - 1)]
			if grid.room(c) <= 0:
				# full block (Eco.SOIL_NUTRIENT_MAX): try the others, keep the point if all are full
				var open: Array[Vector2i] = []
				for o in candidates:
					if grid.room(o) > 0:
						open.append(o)
				if open.is_empty():
					break
				c = open[rng.randi_range(0, open.size() - 1)]
			grid.add_nutrient(c, 1)
			cells.append(c)
		if cells.is_empty():
			return {"action": "none", "carried": carried, "cells": cells}
		return {"action": "release", "carried": carried - cells.size(), "cells": cells}
	return {"action": "none", "carried": carried, "cells": cells}


## Spread dig leftovers evenly over the nearest ring that has any soil (rings include
## diagonals). Nothing within reach: the amount goes to the floating pool.
## Returns the cells that received something, one entry per point.
static func scatter(origin: Vector2i, amount: int, grid: RefCounted, source: String) -> Array[Vector2i]:
	var got: Array[Vector2i] = []
	if amount <= 0:
		return got
	for ring in range(1, Eco.SCATTER_MAX_RING + 1):
		var soil: Array[Vector2i] = []
		for dx in range(-ring, ring + 1):
			for dy in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var c := origin + Vector2i(dx, dy)
				if grid.is_soil(c):
					soil.append(c)
		if soil.is_empty():
			continue
		var share := amount / soil.size()
		var rest := amount - share * soil.size()
		var over := 0                 # what full blocks could not take goes on to the next ring
		for i in soil.size():
			var want := share + (1 if i < rest else 0)
			var give := mini(want, grid.room(soil[i]))
			over += want - give
			if give > 0:
				grid.add_nutrient(soil[i], give)
				for j in give:
					got.append(soil[i])
		amount = over
		if amount <= 0:
			return got
	grid.pool_deposit(amount, source)
	return got


## HP after one completed move. `moves` counts completed moves since the last HP cost.
## Returns {"hp": int, "moves": int}.
static func move_hp(hp: int, moves: int) -> Dictionary:
	moves += 1
	if moves >= Eco.HP_COST_EVERY_MOVES:
		return {"hp": hp - Eco.HP_COST, "moves": 0}
	return {"hp": hp, "moves": moves}


## What a crawler becomes after a completed move: "bud", "starve" or "live".
## `cell_has_plant`: only one bud or flower per cell; a weak moss on a taken cell keeps
## crawling and may bud on a free cell later (or starve if its HP runs out first).
static func crawler_fate(hp: int, carried: int, cell_has_plant: bool) -> String:
	if hp <= Eco.BUD_HP_THRESHOLD and carried >= Eco.BUD_REQUIRED_NUTRIENT and not cell_has_plant:
		return "bud"
	if hp <= 0:
		return "starve"
	return "live"


## Bud / flower: take 1 nutrient from the nearest soil holding some, ring by ring out to
## `radius` (Chebyshev). Rich soil (Eco.PLANT_SKIPS_SOIL_FROM or more) is left alone, as in
## the original game, so soil can stay rich enough to hatch higher creatures. Returns the cell drawn from, or (-1, -1) if there was none.
static func plant_draw(pos: Vector2i, radius: int, grid: RefCounted) -> Vector2i:
	for r in range(1, radius + 1):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := pos + Vector2i(dx, dy)
				if grid.has_nutrient(c) and grid.nutrient(c) < Eco.PLANT_SKIPS_SOIL_FROM:
					grid.add_nutrient(c, -1)
					return c
	return Vector2i(-1, -1)


# --- ant unit (stage one)

## One movement decision of an ant unit (ECO-013), after the insects of the original game:
## it never turns back while another way is open. One way on: take it (straight along a
## corridor, round a corner). Several: any of them at random. None: back; walled in: stay.
## Returns the same as `next_step`.
static func ant_step(pos: Vector2i, dir: Vector2i, can_enter: Callable, rng: RandomNumberGenerator) -> Dictionary:
	if not Eco.ANT_TURNS_AT_JUNCTIONS:
		return next_step(pos, dir, can_enter, rng)
	return wander_step(pos, dir, can_enter, rng)


## Never back while another way is open; one way on: take it; several: any at random; none:
## back; walled in: stay. Returns the same as `next_step`.
static func wander_step(pos: Vector2i, dir: Vector2i, can_enter: Callable, rng: RandomNumberGenerator) -> Dictionary:
	var ways: Array[Vector2i] = []
	for d: Vector2i in [dir, Vector2i(dir.y, -dir.x), Vector2i(-dir.y, dir.x)]:
		if can_enter.call(pos + d):
			ways.append(d)
	if ways.is_empty():
		if can_enter.call(pos - dir):
			return {"moved": true, "pos": pos - dir, "dir": -dir}
		return {"moved": false, "pos": pos, "dir": dir}
	var pick := ways[0] if ways.size() == 1 else ways[rng.randi_range(0, ways.size() - 1)]
	return {"moved": true, "pos": pos + pick, "dir": pick}


## Hungry: under the eating line, which is halved along with the HP cap when one ant is left.
static func ant_wants_food(hp: int, members: int = Eco.ANT_MEMBERS) -> bool:
	return hp < Eco.ANT_EAT_BELOW_HP * members / Eco.ANT_MEMBERS


## A worker that is not hungry takes prey for its nest (ECO-012), until it has a load to
## bring home. `homing`: it is already walking home with one.
static func worker_gathers(is_worker: bool, homing: bool, carried: int) -> bool:
	return is_worker and not homing and carried < Eco.WORKER_HAUL


## Which prey such a worker takes (Eco.WORKER_GATHER_LEVEL).
static func worker_takes(kind: String) -> bool:
	match Eco.WORKER_GATHER_LEVEL:
		0: return false
		1: return kind == "flower"
		2: return kind != "moss"
	return true


## A worker left with one ant gets the second back on its nest cell (ECO-012): once it has
## come home `visits` times since, from a nest with a mother that can pay and keep its reserve.
static func worker_refill(members: int, visits: int, has_mother: bool, store: int) -> bool:
	return members == Eco.ANT_MEMBERS - 1 and visits >= Eco.WORKER_REFILL_VISITS and has_mother \
		and store >= Eco.WORKER_REFILL_COST + Eco.NEST_WORKER_RESERVE


## Ants left alive in a unit of `members` whose total HP is `hp`. It only ever goes down:
## healing does not bring a dead ant back.
static func ant_members_after(hp: int, members: int) -> int:
	if hp <= 0:
		return 0
	if members > 1 and hp < Eco.ANT_MEMBER_HP * (members - 1):
		return ant_members_after(hp, members - 1)
	return members


## `cap`: the unit's cap with both ants alive (a unit of a later species has a larger one).
static func ant_hp_cap(members: int, cap: int = Eco.ANT_HP_MAX) -> int:
	return cap * members / Eco.ANT_MEMBERS


static func ant_bite_damage(members: int) -> int:
	return Eco.ANT_BITE_DAMAGE * members


static func ant_bite_heal(members: int) -> int:
	return Eco.ANT_BITE_HEAL * members


## HP after completing move number `moves` (counted from 1).
static func ant_move_hp(hp: int, moves: int) -> int:
	return hp - (Eco.ANT_HP_COST if moves % Eco.ANT_HP_COST_EVERY_MOVES == 0 else 0)


## A worker this weak walks home to eat from the store.
static func worker_goes_home_to_eat(hp: int, members: int) -> bool:
	return hp < Eco.WORKER_HOME_BELOW_HP * members / Eco.ANT_MEMBERS


## Points a unit with `hp` takes from a store holding `store` to fill itself up; 0 when it
## is not hungry.
static func worker_meal(hp: int, members: int, store: int, cap: int = Eco.ANT_HP_MAX) -> int:
	if not ant_wants_food(hp, members):
		return 0
	return clampi(ceili(float(ant_hp_cap(members, cap) - hp) / Eco.WORKER_STORE_HEAL), 0, store)


## Nutrient of a dead prey moves onto the unit up to its capacity.
## Returns {"carried": int, "gained": int, "overflow": int}.
static func ant_take(carried: int, amount: int) -> Dictionary:
	var gained := clampi(amount, 0, Eco.ANT_NUTRIENT_CAPACITY - carried)
	return {"carried": carried + gained, "gained": gained, "overflow": amount - gained}


## What one ant of a unit of `members` holds of the unit's load and of what its nest paid
## for it: all of it for the last ant, an equal share (rounded down) otherwise.
## Returns {"carried": int, "body": int}.
static func ant_share(carried: int, body: int, members: int) -> Dictionary:
	if members <= 1:
		return {"carried": carried, "body": body}
	return {"carried": carried / members, "body": body / members}


# --- tier-three creature, stage one (ECO-014)

## A soil block the creature can be in: one that touches an open cell, corners included.
static func is_wall_cell(c: Vector2i, grid: RefCounted) -> bool:
	if not grid.is_soil(c):
		return false
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if grid.is_open(c + Vector2i(dx, dy)):
				return true
	return false


## Its move inside the soil, from block to block along the tunnels: the ant's way of
## walking (never back while another way is open), over wall blocks instead of open cells.
static func burrower_step(pos: Vector2i, dir: Vector2i, grid: RefCounted, rng: RandomNumberGenerator) -> Dictionary:
	return wander_step(pos, dir, func(c: Vector2i) -> bool: return is_wall_cell(c, grid), rng)


## Directions from a block to the open cells right beside it (not at its corners): where it
## can put its head out, or come out.
static func burrower_windows(c: Vector2i, grid: RefCounted) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in Eco.N4:
		if grid.is_open(c + d):
			out.append(d)
	return out


static func burrower_hungry(hp: int) -> bool:
	return hp < Eco.BURROWER_EAT_BELOW_HP


## HP after completing move number `moves` (counted from 1).
static func burrower_move_hp(hp: int, moves: int) -> int:
	return hp - (Eco.BURROWER_HP_COST if moves % Eco.BURROWER_HP_COST_EVERY_MOVES == 0 else 0)


## Leaving a soil block with `room` left in it: it drops 1 point there while it carries more
## than it keeps.
static func burrower_drops(carried: int, room: int) -> bool:
	return carried > Eco.BURROWER_KEEP and room > 0


## Open cells within `steps` tunnel steps of the open cell `from` (itself included), as a set.
static func cells_within(from: Vector2i, steps: int, grid: RefCounted) -> Dictionary:
	var seen := {}
	if not grid.is_open(from):
		return seen
	seen[from] = 0
	var edge: Array[Vector2i] = [from]
	for i in steps:
		var next: Array[Vector2i] = []
		for c in edge:
			for d: Vector2i in Eco.N4:
				var n := c + d
				if grid.is_open(n) and not seen.has(n):
					seen[n] = i + 1
					next.append(n)
		edge = next
	return seen


# --- tier-three creature, stage two (ECO-016): den and egg. A trial of the second draft of
# DES-002; see eco_spec.gd.

## A block a den can be dug in: soil that touches no tunnel, not even at a corner.
static func den_block(c: Vector2i, grid: RefCounted) -> bool:
	return grid.is_soil(c) and not is_wall_cell(c, grid)


## No den is dug nearer than Eco.BURROWER_DEN_SPACING to another one, kept or empty (the
## larger of the two offsets counts).
static func den_far_enough(c: Vector2i, dens: Array[Vector2i]) -> bool:
	for o in dens:
		if maxi(absi(o.x - c.x), absi(o.y - c.y)) < Eco.BURROWER_DEN_SPACING:
			return false
	return true


## Where a creature in wall block `c` could dig its den: a den block right beside it that
## keeps its distance from the dens there are. (-1, -1) for none.
static func den_site(c: Vector2i, grid: RefCounted, dens: Array[Vector2i]) -> Vector2i:
	for d: Vector2i in Eco.N4:
		if den_block(c + d, grid) and den_far_enough(c + d, dens):
			return c + d
	return Vector2i(-1, -1)


## The doors of a den: the wall blocks right beside it. Its keeper stands in one to lay and
## to feed the egg.
static func den_doors(den: Vector2i, grid: RefCounted) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in Eco.N4:
		if is_wall_cell(den + d, grid):
			out.append(den + d)
	return out


## Steps, from wall block to wall block, from a den's doors (0) to every wall block that can
## be reached from them; with `limit`, only to those within that many steps.
static func den_field(den: Vector2i, grid: RefCounted, limit := -1) -> Dictionary:
	var dist := {}
	var queue: Array[Vector2i] = den_doors(den, grid)
	for c in queue:
		dist[c] = 0
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		if limit >= 0 and int(dist[c]) >= limit:
			continue
		for d: Vector2i in Eco.N4:
			var n := c + d
			if not dist.has(n) and is_wall_cell(n, grid):
				dist[n] = int(dist[c]) + 1
				queue.append(n)
	return dist


## A den is open, and no den any more, once a tunnel is right beside it.
static func den_breached(den: Vector2i, grid: RefCounted) -> bool:
	for d: Vector2i in Eco.N4:
		if grid.is_open(den + d):
			return true
	return false


## ECO-040. The soil blocks to dig, in order, so that a tunnel comes to the soil block `target`
## (the last of them): the shortest way to it from any open cell through soil alone - never
## through rock or a den - and of the shortest ways one with the fewest turns, counted from
## the open cell it starts beside. What is still equal goes by the order of Eco.N4, so the
## same map and the same block always give the same blocks. Just [target] when it touches an
## open cell already; empty when it is not soil or no way leads to it.
static func dig_route(target: Vector2i, grid: RefCounted) -> Array[Vector2i]:
	var route: Array[Vector2i] = []
	if not grid.in_bounds(target) or not grid.is_soil(target):
		return route
	var cols: int = grid.cols
	var rows: int = grid.rows
	var blocks: int = cols * rows
	# DEV-002: the cells are read from one array of bytes and by their numbers; the search
	# itself, and so the way it gives, is as before.
	var kinds: PackedByteArray = grid.search_cells()
	var step_x := PackedInt32Array([Eco.N4[0].x, Eco.N4[1].x, Eco.N4[2].x, Eco.N4[3].x])
	var step_y := PackedInt32Array([Eco.N4[0].y, Eco.N4[1].y, Eco.N4[2].y, Eco.N4[3].y])
	# A state is "the way comes into this block going this way" (block * 4 + which of N4). The
	# search goes back from the target one layer of blocks at a time, and a layer's states are
	# final before the next is made: the first layer with a block entered from an open cell
	# holds the starts of all the shortest ways, each with its fewest turns.
	var layer_of := PackedInt32Array()   # block -> the layer it is in (-1: not met)
	layer_of.resize(blocks)
	layer_of.fill(-1)
	var turns := PackedInt32Array()      # state -> the fewest turns from there to the target (-1: not met)
	turns.resize(blocks * 4)
	turns.fill(-1)
	var onward := PackedInt32Array()     # state -> the state after it on that way (-1: it is the target)
	onward.resize(blocks * 4)
	onward.fill(-1)
	var goal := target.y * cols + target.x
	layer_of[goal] = 0
	var layer := PackedInt32Array()
	for way in 4:
		turns[goal * 4 + way] = 0
		layer.append(goal * 4 + way)
	var depth := 0
	while not layer.is_empty():
		var start := -1                   # a state of this layer whose block is entered from an open cell
		var soil_s := PackedInt32Array()  # the states of this layer entered from a soil block, in order,
		var soil_p := PackedInt32Array()  # and that block
		for s in layer:
			var way := s & 3
			var b := s >> 2
			var px := b % cols - step_x[way]
			@warning_ignore("integer_division")
			var py := b / cols - step_y[way]
			if px < 0 or py < 0 or px >= cols or py >= rows:
				continue
			var pi := py * cols + px
			var kind := kinds[pi]
			if kind == Spec.OPEN:
				if start < 0 or turns[s] < turns[start]:
					start = s
			elif kind == Spec.SOIL:
				soil_s.append(s)
				soil_p.append(pi)
		if start >= 0:
			var at := start
			while at >= 0:
				route.append(Vector2i((at / 4) % cols, (at / 4) / cols))
				at = onward[at]
			return route
		var before := PackedInt32Array()  # the layer of the blocks one step farther from the target
		for n in soil_s.size():
			var s := soil_s[n]
			var way := s & 3
			var pi := soil_p[n]
			if layer_of[pi] >= 0 and layer_of[pi] != depth + 1:
				continue                  # met sooner: no shortest way goes on through it from here
			layer_of[pi] = depth + 1
			for came in 4:
				var ps := pi * 4 + came
				var cost := turns[s] + (0 if came == way else 1)
				if turns[ps] < 0:
					before.append(ps)
				if turns[ps] < 0 or cost < turns[ps]:
					turns[ps] = cost
					onward[ps] = s
		layer = before
		depth += 1
	return route


## ECO-040. The cells a mouse dragged from `a` to `b` has passed over, in order, without `a` and
## with `b`: each a step up, down, left or right from the one before, along the straight line
## between the two (a slanting line comes out as stairs).
static func cells_along(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var nx := absi(b.x - a.x)
	var ny := absi(b.y - a.y)
	var sx := 1 if b.x > a.x else -1
	var sy := 1 if b.y > a.y else -1
	var c := a
	var ix := 0
	var iy := 0
	while ix < nx or iy < ny:
		# the next step is the one whose middle comes first along the line
		if iy >= ny or (ix < nx and (1 + 2 * ix) * ny < (1 + 2 * iy) * nx):
			c.x += sx
			ix += 1
		else:
			c.y += sy
			iy += 1
		cells.append(c)
	return cells


## ECO-042. What one knock of the player takes from a creature whose full HP is `cap`: as the
## second original game's general handler, full HP x 30 / 100 in whole numbers. Never under 1
## (ours: the original's sum comes to 0 for a full HP under 4, which no creature here has).
static func knock_damage(cap: int) -> int:
	@warning_ignore("integer_division")
	return maxi(cap * Eco.KNOCK_PERCENT / 100, 1)


## ECO-042. How many knocks from now kill a creature with `hp` left of a full `cap`.
static func knocks_to_kill(hp: int, cap: int) -> int:
	if hp <= 0:
		return 0
	var one := knock_damage(cap)
	@warning_ignore("integer_division")
	return (hp + one - 1) / one


## ECO-042. The same for an ant unit of `members` whose cap with both ants alive is `cap`: a
## knock takes its share of the cap the unit has at that moment, and the cap halves when the
## HP no longer covers two ants.
static func ant_knocks_to_kill(hp: int, members: int, cap: int = Eco.ANT_HP_MAX) -> int:
	var n := 0
	while hp > 0 and members > 0 and n < 99:
		hp -= knock_damage(ant_hp_cap(members, cap))
		members = ant_members_after(hp, members)
		n += 1
	return n


## ECO-042. Which of the bodies the pointer at `at` means: one it is on - inside the oval of
## that body's half size round its middle - and of several, the one whose middle is nearest,
## measured in that body's own half sizes; of two as near, the earlier in the list. -1 when it
## is on none. `mids` and `halves` are in the units of `at`.
static func knock_pick(at: Vector2, mids: PackedVector2Array, halves: PackedVector2Array) -> int:
	var best := -1
	var least := 1.0
	for i in mids.size():
		var k := ((at - mids[i]) / halves[i]).length()
		if k <= 1.0 and (best < 0 or k < least):
			best = i
			least = k
	return best


## It settles (digs a den, or takes an empty one) only once it has spread what it had to
## spare.
static func burrower_settles(carried: int) -> bool:
	return carried <= Eco.BURROWER_KEEP


## It lays only when it is not hungry.
static func burrower_may_lay(hp: int) -> bool:
	return not burrower_hungry(hp)


## Too weak to keep a den: it gives it up and roams again.
static func burrower_leaves_den(hp: int) -> bool:
	return hp < Eco.BURROWER_DEN_LEAVE_HP


## Another creature this near a den keeps its keeper from laying.
static func den_crowded(den: Vector2i, others: Array[Vector2i]) -> bool:
	for o in others:
		if maxi(absi(o.x - den.x), absi(o.y - den.y)) <= Eco.BURROWER_LAY_CLEAR:
			return true
	return false


## It has something to do at its den: an egg to feed with what it carries to spare, or, with
## no egg there, an egg to lay now that it is not hungry.
static func burrower_goes_home(has_egg: bool, carried: int, hp: int) -> bool:
	return carried > Eco.BURROWER_KEEP if has_egg else burrower_may_lay(hp)


## What it gives its egg at the door: all it carries above what it keeps, up to what the egg
## still needs to hatch.
static func egg_feed(carried: int, egg: int) -> int:
	return clampi(carried - Eco.BURROWER_KEEP, 0, maxi(Eco.BURROWER_EGG_FULL - egg, 0))


## Its move while it keeps a den and stays by it (the first trial, ECO-016); `field` is that
## den's den_field and it stands on it. Heading home, or further out than it stays, it goes
## one block nearer the door. Otherwise it wanders as before, but only over the blocks within
## Eco.BURROWER_DEN_RANGE of the door. Returns the same as `next_step`.
static func burrower_step_home(pos: Vector2i, dir: Vector2i, field: Dictionary, rng: RandomNumberGenerator, go_home: bool) -> Dictionary:
	var here := int(field.get(pos, -1))
	if here > 0 and (go_home or here > Eco.BURROWER_DEN_RANGE):
		var d := step_home(pos, dir, field)
		return {"moved": true, "pos": pos + d, "dir": d}
	return wander_step(pos, dir, func(c: Vector2i) -> bool: return int(field.get(c, 99999)) <= Eco.BURROWER_DEN_RANGE, rng)


## Its move while it has a den but does not stay by it (the second trial, ECO-017): heading
## home, one block nearer the door; otherwise {} - it roams as a creature without a den does.
static func burrower_step_roaming(pos: Vector2i, dir: Vector2i, field: Dictionary, go_home: bool) -> Dictionary:
	if go_home and int(field.get(pos, -1)) > 0:
		var d := step_home(pos, dir, field)
		return {"moved": true, "pos": pos + d, "dir": d}
	return {}


# --- tier-three creature, stage two, third trial (ECO-018): dens are shared and an egg
# hatches by itself. See eco_spec.gd.

## Ready to lay: it has eaten since it was born or last laid, is not hungry and carries more
## than it keeps.
static func burrower_ready(fed: bool, hp: int, carried: int) -> bool:
	return fed and not burrower_hungry(hp) and carried > Eco.BURROWER_KEEP


## What the egg takes from its parent: what it carries above what it keeps, up to
## Eco.BURROWER_EGG_FULL (what tier-three soil starts at). The parent keeps the rest and
## drops it block by block as before.
static func egg_takes(carried: int) -> int:
	return clampi(carried - Eco.BURROWER_KEEP, 0, Eco.BURROWER_EGG_FULL)


## The nearest of `dens` (cells) from wall block `pos`, counted from wall block to wall block
## to its door and no further than `limit`: {"den": cell, "steps": n, "field": the steps to
## that den's door from the blocks within `limit`}, or {} when none is that near. The earlier
## one in the list wins among equals.
static func den_nearest(pos: Vector2i, grid: RefCounted, dens: Array[Vector2i], limit: int) -> Dictionary:
	var best := {}
	for den in dens:
		var field := den_field(den, grid, limit)
		var steps := int(field.get(pos, -1))
		if steps >= 0 and (best.is_empty() or steps < int(best.steps)):
			best = {"den": den, "steps": steps, "field": field}
	return best


## What a creature that is ready to lay does from wall block `pos`:
##   {"lay": den}   it stands at the door of an empty den and no other creature is near it;
##   {"step": move} one block nearer the nearest empty den within Eco.BURROWER_DEN_REACH;
##   {"dig": cell}  no empty den is that near, and right behind it there is room for a new
##                  one (not while another creature is near that spot);
##   {}             otherwise: it wanders on, still ready.
## `dens` are all the dens, `empty` those without an egg, `others` the other living creatures.
static func den_plan(pos: Vector2i, dir: Vector2i, grid: RefCounted, dens: Array[Vector2i], empty: Array[Vector2i], others: Array[Vector2i]) -> Dictionary:
	var near := den_nearest(pos, grid, empty, Eco.BURROWER_DEN_REACH)
	if not near.is_empty():
		if int(near.steps) == 0:
			return {} if den_crowded(near.den, others) else {"lay": near.den}
		var d := step_home(pos, dir, near.field)
		return {"step": {"moved": true, "pos": pos + d, "dir": d}} if d != Vector2i.ZERO else {}
	var site := den_site(pos, grid, dens)
	if site.x >= 0 and not den_crowded(site, others):
		return {"dig": site}
	return {}


# --- tier-three creature, stage two, fourth trial (ECO-019): the young one comes out.

## Where the young one of an egg in `den` comes out: {"door": the wall block it breaks
## through, "out": the tunnel cell right beside that block}. The door `first` (the block the
## den was dug from) when a tunnel cell is right beside it, otherwise another door that has
## one; {} when no door has (the young one then starts in the soil).
static func den_exit(den: Vector2i, first: Vector2i, grid: RefCounted) -> Dictionary:
	var doors := den_doors(den, grid)
	if doors.has(first):
		doors.erase(first)
		doors.push_front(first)
	for door in doors:
		var windows := burrower_windows(door, grid)
		if not windows.is_empty():
			return {"door": door, "out": door + windows[0]}
	return {}


# --- ant nest (stage two)

## A wild unit is ready to settle: full load, both ants alive, fed not long ago.
static func ant_mature(carried: int, members: int, moves_since_meal: int) -> bool:
	return carried >= Eco.NEST_MATURE_CARRIED and members >= Eco.ANT_MEMBERS and moves_since_meal <= Eco.NEST_MATURE_FED_WITHIN


## Chance that a mature unit settles on the cell it just reached. `ways`: open neighbours of
## that cell; `units`: living ant units on the whole map.
static func nest_chance(ways: int, units: int) -> float:
	var base := Eco.NEST_CHANCE_JUNCTION
	if ways <= 1:
		base = Eco.NEST_CHANCE_DEAD_END
	elif ways == 2:
		base = Eco.NEST_CHANCE_CORRIDOR
	return base * clampf(1.0 - float(units) / Eco.NEST_UNIT_CAP, 0.0, 1.0)


static func nest_store_cap() -> int:
	return Eco.NEST_FUNGUS_MAX * Eco.NEST_FUNGUS_HOLDS


## Fungus cells a nest with `store` shows: at least the one it was founded on.
static func nest_fungus_cells(store: int) -> int:
	return clampi(ceili(float(store) / Eco.NEST_FUNGUS_HOLDS), 1, Eco.NEST_FUNGUS_MAX)


## Nutrient leaving a nest goes into the ring of soil right around it (8 cells), one point at
## a time to the poorest cell, so the whole ring grows richer together. With no soil in that
## ring it falls back to the death rule (7x7, then the floating pool).
static func seep(origin: Vector2i, amount: int, grid: RefCounted, source: String) -> void:
	var ring: Array[Vector2i] = []
	for dy in [1, 0, -1]:
		for dx in [0, -1, 1]:
			var c := origin + Vector2i(dx, dy)
			if c != origin and grid.is_soil(c):
				ring.append(c)
	if ring.is_empty():
		death_scatter(origin, amount, grid, source)
		return
	for i in amount:
		var best := ring[0]
		for c in ring:
			if grid.nutrient(c) < grid.nutrient(best):
				best = c
		if grid.room(best) <= 0:
			# even the poorest block of the ring is full
			death_scatter(origin, amount - i, grid, source)
			return
		grid.add_nutrient(best, 1)


## Corridor steps from `origin` to every open cell that can be reached from it.
static func step_field(origin: Vector2i, grid: RefCounted) -> Dictionary:
	var dist := {origin: 0}
	var queue: Array[Vector2i] = [origin]
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		for d: Vector2i in Eco.N4:
			var n := c + d
			if not dist.has(n) and grid.is_open(n):
				dist[n] = int(dist[c]) + 1
				queue.append(n)
	return dist


## The neighbour of `from` one step nearer the origin of `field`, keeping straight on (`dir`)
## when that is one of them. Vector2i.ZERO at the origin or off the field.
static func step_home(from: Vector2i, dir: Vector2i, field: Dictionary) -> Vector2i:
	if not field.has(from) or int(field[from]) == 0:
		return Vector2i.ZERO
	var want := int(field[from]) - 1
	if int(field.get(from + dir, -1)) == want:
		return dir
	for d: Vector2i in Eco.N4:
		if int(field.get(from + d, -1)) == want:
			return d
	return Vector2i.ZERO


## Newborns from a flower that collected `collected`. Each carries `each` of it; `left` is
## what the newborns do not take, and returns to the soil. Nothing is used up (ECO-009).
static func offspring(collected: int) -> Dictionary:
	var count := mini(Eco.SPAWN_MAX, collected / Eco.NUTRIENT_PER_SPAWN)
	return {"count": count, "each": Eco.NUTRIENT_PER_SPAWN, "left": collected - count * Eco.NUTRIENT_PER_SPAWN}


## Nutrient of a creature that starved or withered returns to the soil around it, as in the
## original game: within DEATH_SCATTER_RING (7x7), each soil cell takes at most 1 point,
## nearest ring first and, inside a ring, cells below before cells beside before cells
## above. What finds no soil is lost: it goes to the floating pool with its source.
## (The original's exact fill order beyond the first ring is not documented; this follows
## its first-ring order outwards.) Returns the cells that received a point.
static func death_scatter(origin: Vector2i, amount: int, grid: RefCounted, source: String) -> Array[Vector2i]:
	var got := _death_pass(origin, amount, grid)
	if got.size() < amount:
		grid.pool_deposit(amount - got.size(), source + ":no-soil-left")
	return got


## The death rule repeated until everything has landed: one point per block per pass, so a
## creature holding more than the 7x7 has blocks still returns all of it to the soil. Only
## what finds no soil with room goes to the floating pool. Used for the tier-three stand-in
## (ECO-011), which holds far more than the creatures the death rule was made for.
static func death_scatter_all(origin: Vector2i, amount: int, grid: RefCounted, source: String) -> void:
	var left := amount
	while left > 0:
		var placed := _death_pass(origin, left, grid).size()
		if placed <= 0:
			grid.pool_deposit(left, source + ":no-soil-left")
			return
		left -= placed


## One pass of the death rule: up to `amount` points, one per soil block with room.
static func _death_pass(origin: Vector2i, amount: int, grid: RefCounted) -> Array[Vector2i]:
	var got: Array[Vector2i] = []
	var left := amount
	for ring in range(1, Eco.DEATH_SCATTER_RING + 1):
		if left <= 0:
			break
		var cells: Array[Vector2i] = []
		for dy in range(ring, -ring - 1, -1):
			var xs: Array[int] = [0]
			for k in range(1, ring + 1):
				xs.append(-k)
				xs.append(k)
			for dx in xs:
				if maxi(absi(dx), absi(dy)) == ring:
					cells.append(origin + Vector2i(dx, dy))
		for c in cells:
			if left <= 0:
				break
			if grid.room(c) > 0:
				grid.add_nutrient(c, 1)
				got.append(c)
				left -= 1
	return got


# ------------------------------------------------------------------ hero (ECO-020)

## What one blow takes: (attack - defence) + 2, and 2 when the defence is the larger (the
## second original game).
static func damage(atk: int, def: int) -> int:
	return maxi(atk - def, 0) + 2


## ECO-029. What one blow takes as the second original game's code has it: attack - defence
## + 1, never under 1.
static func damage_code(atk: int, def: int) -> int:
	return maxi(atk - def, 0) + Eco.DAMAGE_PLUS_CODE


## ECO-029. What a creature with attack `atk` scores for a hero with defence `def`: (attack -
## defence) + 100, never under 100, and 0 for one that does not attack. A hero goes after it
## only when this is over Eco.HERO_CHASE_BASE.
static func hero_chase_score(atk: int, def: int) -> int:
	if atk <= 0:
		return 0
	return maxi(atk - def, 0) + Eco.HERO_CHASE_BASE


## ECO-039. The cells a hero of `job` looks at for a creature to go after while it faces
## `faces` (the way of its last step or blow), as offsets from its own cell: the shape the
## second game's sight function takes for that job and that way (Eco.HERO_SIGHT_SHAPES).
## Anything that is not one of the four ways counts as down, as in the original. A job the
## table does not name looks as a swordsman does (none of Eco.HERO_KINDS is one).
static func hero_sight(job: String, faces: Vector2i) -> Array:
	var shapes: Dictionary = Eco.HERO_SIGHT_SHAPES[int(Eco.HERO_SIGHT_GROUP.get(job, 0))]
	return shapes.get(faces, shapes[Vector2i(0, 1)])


## ECO-029. Where a hero on `at` can walk to within `steps` steps along open cells:
## {"dist": cell -> steps (`at` itself is 0), "first": cell -> the direction of the first step
## of a shortest way there}. Directions are tried in `order`.
static func hero_reach(at: Vector2i, grid: RefCounted, steps: int, order: Array[Vector2i]) -> Dictionary:
	var dist := {at: 0}
	var first := {}
	var queue: Array[Vector2i] = [at]
	var i := 0
	while i < queue.size():
		var c: Vector2i = queue[i]
		i += 1
		if int(dist[c]) >= steps:
			continue
		for d in order:
			var n: Vector2i = c + d
			if dist.has(n) or not grid.is_open(n):
				continue
			dist[n] = int(dist[c]) + 1
			first[n] = d if c == at else first[c]
			queue.append(n)
	return {"dist": dist, "first": first}


## ECO-029. Going back along its own trail: the open cell beside `at` that the hero reached
## latest among those it reached before `at` (`crumb`: cell -> the number of the hero's
## first step onto it). `at` itself when there is none: it is back where it came in.
static func hero_back(at: Vector2i, grid: RefCounted, crumb: Dictionary) -> Vector2i:
	var mine: int = crumb.get(at, 0)
	var best := -1
	var to := at
	for d in Eco.N4:
		var n: Vector2i = at + d
		if not grid.is_open(n) or not crumb.has(n):
			continue
		var k: int = crumb[n]
		if k < mine and k > best:
			best = k
			to = n
	return to


## ECO-031. One step back as the original's code has it: the open cell beside `at` with the
## largest number of the hero's trail under `under` (the number of the hero's step), looked
## for in `order`. `at` itself when there is none.
static func hero_back_under(at: Vector2i, grid: RefCounted, crumb: Dictionary, under: int, order: Array[Vector2i]) -> Vector2i:
	var best := -1
	var to := at
	for d in order:
		var n: Vector2i = at + d
		if not grid.is_open(n) or not crumb.has(n):
			continue
		var k: int = crumb[n]
		if k < under and k > best:
			best = k
			to = n
	return to


## ECO-031. Following as the original's code has it: the open cell beside `at` holding the
## largest number of another hero's trail (`trails`), when that is above every number on
## `at` itself - the others' and the hero's own (`mine`, -1 with none). null with none.
static func hero_follow_code(at: Vector2i, grid: RefCounted, order: Array[Vector2i], mine: int, trails: Array) -> Variant:
	var best := mine
	for trail: Dictionary in trails:
		best = maxi(best, int(trail.get(at, -1)))
	var to: Variant = null
	for trail: Dictionary in trails:
		for d in order:
			var n: Vector2i = at + d
			if not grid.is_open(n):
				continue
			var k: int = trail.get(n, -1)
			if k > best:
				best = k
				to = n
	return to


## ECO-031. The number a hero writes on `to` for step `step` of its trail: `step`, or one
## more when a cell beside `to` holds `step` already.
static func hero_crumb_number(to: Vector2i, crumb: Dictionary, step: int) -> int:
	for d in Eco.N4:
		if int(crumb.get(to + d, -1)) == step:
			return step + 1
	return step


## ECO-029. Following the others of its party: the open cell beside `at` that one of them
## (`trails`: their crumbs) reached latest, when that is later than that one reached `at`
## (never, when it was not there). null with nobody to follow.
static func hero_follow(at: Vector2i, grid: RefCounted, order: Array[Vector2i], trails: Array) -> Variant:
	var best := -1
	var to: Variant = null
	for trail: Dictionary in trails:
		var here: int = trail.get(at, -1)
		for d in order:
			var n: Vector2i = at + d
			if not grid.is_open(n):
				continue
			var k: int = trail.get(n, -1)
			if k > here and k > best:
				best = k
				to = n
	return to


## A hero standing on `at` has seen that cell and the open cells right beside it.
static func hero_look(at: Vector2i, grid: RefCounted, seen: Dictionary) -> void:
	seen[at] = true
	for d in Eco.N4:
		if grid.is_open(at + d):
			seen[at + d] = true


## For each open cell beside `at` (keyed by the direction to it): how many tunnel cells beside
## that one the hero has not seen yet. Only cells in `known`, the ones that were open when it
## came in, count as new ground; the cell beside it may itself have been dug since.
static func hero_counts(at: Vector2i, grid: RefCounted, seen: Dictionary, known: Dictionary) -> Dictionary:
	var out := {}
	for d in Eco.N4:
		var n: Vector2i = at + d
		if not grid.is_open(n):
			continue
		var k := 0
		for e in Eco.N4:
			var m: Vector2i = n + e
			if grid.is_open(m) and known.has(m) and not seen.has(m):
				k += 1
		out[d] = k
	return out


## Where the hero goes from there: {"dir": d} towards the largest count, the first in `order`
## among equals; {"back": true} when nothing new lies beside it.
static func hero_choice(counts: Dictionary, order: Array[Vector2i]) -> Dictionary:
	var best := 0
	var pick := Vector2i.ZERO
	for d in order:
		var k: int = counts.get(d, 0)
		if k > best:
			best = k
			pick = d
	return {"dir": pick} if best > 0 else {"back": true}


## Stage three of DES-002: what a creature in soil block `c` does about heroes standing on
## `foes`. Its 1x3 is the tunnel cell beside it and the open cells beside that one. A hero on
## one of the ends: {"face": f, "strike": true}, it bursts out onto the middle cell. A hero
## on the middle cell itself: {"face": f, "strike": false}, it only bites from the wall.
## {} with no hero there.
static func ambush(c: Vector2i, grid: RefCounted, foes: Array[Vector2i]) -> Dictionary:
	var snap := {}
	for f in Eco.N4:
		var mid: Vector2i = c + f
		if not grid.is_open(mid):
			continue
		if foes.has(mid):
			if snap.is_empty():
				snap = {"face": f, "strike": false}
			continue
		for e in Eco.N4:
			var end: Vector2i = mid + e
			if end != c and grid.is_open(end) and foes.has(end):
				return {"face": f, "strike": true}
	return snap


## A fallen hero's nutrient: one pass of the death rule around it. Returns how much found a
## block; the rest never enters the map.
static func hero_scatter(origin: Vector2i, amount: int, grid: RefCounted) -> int:
	return _death_pass(origin, amount, grid).size()


# ------------------------------------------------------------------ digging power and upgrades (ECO-024)

## Levels a tribe has (Eco.LEVELS).
static func level_max(tribe: String) -> int:
	return (Eco.LEVELS[tribe] as Array).size()


## One number of the `level`-th species of a tribe (1 is the first): "hp", "cap", "atk", "def" or "res".
static func level_stat(tribe: String, level: int, key: String) -> int:
	var rows: Array = Eco.LEVELS[tribe]
	return int(rows[clampi(level, 1, rows.size()) - 1][key])


## Digging power that takes a tribe from `level` to the next; -1 when there is none.
static func upgrade_cost(tribe: String, level: int) -> int:
	var costs: Array = Eco.UPGRADE_COST[tribe]
	if level < 1 or level > costs.size() or level >= level_max(tribe):
		return -1
	return int(costs[level - 1])


## Army value of one creature of the `level`-th species of a tribe (one unit for "ant").
static func army_power(tribe: String, level: int) -> int:
	var row: Array = Eco.ARMY_POWER[tribe]
	return int(row[clampi(level, 1, row.size()) - 1])


## ECO-028: the three parts of a wave's settlement are the second original game's, as its code
## has them (whole numbers, every division rounded down).
## The army part of what the end of wave number `wave` pays (1 is the first of the run):
## (32 - n) x (army gained since the wave began / 4) / (15 x n); nothing for a loss, nothing
## from wave 32 on. As a rate on the gain: about 0.517, 0.25, 0.161, 0.117, 0.09, 0.072, ...
static func army_bonus(wave: int, army_now: int, army_at_start: int) -> int:
	var n := maxi(wave, 1)
	if n >= Eco.ARMY_BONUS_WAVE_CAP:
		return 0
	@warning_ignore("integer_division")
	var quarters := maxi(army_now - army_at_start, 0) / Eco.ARMY_BONUS_STEP
	@warning_ignore("integer_division")
	var bonus := (Eco.ARMY_BONUS_WAVE_CAP - n) * quarters / (Eco.ARMY_BONUS_DIVISOR * n)
	return bonus


## The time part: (50 x n + 80 - seconds the wave took) x 2, never under 0.
static func time_bonus(wave: int, seconds: int) -> int:
	return maxi((Eco.TIME_BONUS_PER_WAVE * maxi(wave, 1) + Eco.TIME_BONUS_BASE - seconds) * Eco.TIME_BONUS_RATE, 0)


## What is left of the digging power is worth in the next wave: left + left / 5 ("x 1.2").
static func dig_kept(left: int) -> int:
	var l := maxi(left, 0)
	@warning_ignore("integer_division")
	var fifth := l / Eco.DIG_KEEP_DIVISOR
	return l + fifth


## Digging power after the end of a wave is settled: it BECOMES what was left "x 1.2" plus the
## army part plus the time part. Upgrades have been bought out of `left` before this, so what
## they cost is not multiplied (the second original game's order; ECO-027).
static func next_dig_power(left: int, army_part: int, time_part: int) -> int:
	return dig_kept(left) + army_part + time_part


## ECO-037. The rank of a wave whose settlement came to `total`, 0 .. 4 (shown D C B A S), as the
## second original game's code has it: with d = (high - low) / 3 in whole numbers, one step for
## each of low, low + d, low + 2d, low + 3d that `total` is OVER.
static func wave_rank(total: int, low: int, high: int) -> int:
	@warning_ignore("integer_division")
	var d := (high - low) / Eco.DUNGEON_RANK_STEPS
	var rank := 0
	for i in Eco.DUNGEON_RANK_STEPS + 1:
		if total > low + d * i:
			rank += 1
	return rank


## The amounts a wave's settlement has to be over, lowest first (for the screen).
static func wave_rank_marks(low: int, high: int) -> Array[int]:
	@warning_ignore("integer_division")
	var d := (high - low) / Eco.DUNGEON_RANK_STEPS
	var marks: Array[int] = []
	for i in Eco.DUNGEON_RANK_STEPS + 1:
		marks.append(low + d * i)
	return marks


## ECO-037. The rank of a dungeon: its waves' ranks added up, divided by how many waves were
## settled - a wave lost to the heroes is one of them, with rank 0 - in whole numbers.
static func dungeon_rank(ranks: Array[int]) -> int:
	if ranks.is_empty():
		return 0
	var sum := 0
	for r in ranks:
		sum += r
	@warning_ignore("integer_division")
	var rank := sum / ranks.size()
	return rank


## ECO-037. A dungeon's score: the army at the end, plus what is left of the digging power x 10.
static func dungeon_score(army: int, power: int) -> int:
	return army + maxi(power, 0) * Eco.DUNGEON_SCORE_RATE


# ------------------------------------------------------------------ fighting spirit and skills (ECO-032)

## A blow with a physical and a magic part as the original's general damage function has
## it: each part is nothing when 0, else (part - that defence, never under 0) + 1.
static func damage_parts(phys: int, def: int, magic: int, res: int) -> int:
	var out := 0
	if phys > 0:
		out += damage_code(phys, def)
	if magic > 0:
		out += damage_code(magic, res)
	return out


## Fighting spirit after a change: the hero's own bonus `plus` comes on top every time, and
## it stays between 0 and Eco.MORALE_CAP.
static func morale_after(morale: int, change: int, plus: int) -> int:
	return clampi(morale + change + plus, 0, Eco.MORALE_CAP)


## A hero's attack with `layers` of the boost on it: doubled for each.
static func boosted(atk: int, layers: int) -> int:
	return atk << clampi(layers, 0, Eco.BOOST_LAYERS)


## ECO-034, the skill pool: what a hero of `job` and `tier` (0 .. 3) knows, skill -> level.
## Tier 0 is the torch alone; a job that is not in the pool knows nothing.
static func hero_pool_skills(job: String, tier: int) -> Dictionary:
	var out := {}
	if Eco.HERO_POOL_TORCH.has(job):
		out["torch"] = 1
	if tier < 1 or not Eco.HERO_POOL.has(job):
		return out
	var t: int = mini(tier, (Eco.HERO_POOL[job] as Array).size())
	for s: String in Eco.HERO_POOL[job][t - 1]:
		out[s] = 1 if Eco.HERO_POOL_LEVEL_ONE.has(s) else t
	return out


## Skill `skill_name` at `level` (1 .. 3) can be used as far as the hero itself goes: off
## cooldown, the MP, the spirit on the right side of what it needs, and spirit + bonus
## covering what it costs. (Its own condition in the map is the scene's to check.)
static func hero_skill_ready(skill_name: String, level: int, morale: int, plus: int, mp: int, cooldown: int) -> bool:
	if level < 1 or cooldown > 0 or not Eco.SKILLS.has(skill_name):
		return false
	var row: Dictionary = Eco.SKILLS[skill_name][level - 1]
	if mp < int(row.mp):
		return false
	if Eco.SKILL_LOW.has(skill_name):
		if morale > int(row.need):
			return false
	elif morale < int(row.need):
		return false
	return morale + plus >= int(row.cost)


## The way a wizard shoots along a line: of the hero's directions (in its own `order`) the
## one with the most creatures on the open cells in a straight line from `at`, up to
## Eco.BOLT_REACH cells and no further than the first cell that is not open - when that is
## Eco.BOLT_NEED or more (of equal lines the last in `order`). `count_at`: func(cell) -> int.
## null with no such line.
static func hero_bolt_line(at: Vector2i, grid: RefCounted, order: Array[Vector2i], count_at: Callable) -> Variant:
	var best := Eco.BOLT_NEED
	var out: Variant = null
	for d in order:
		var n := 0
		var c := at
		for i in Eco.BOLT_REACH:
			c += d
			if not grid.is_open(c):
				break
			n += int(count_at.call(c))
		if n >= best:                      # on a tie the later direction, as the original's loop has it
			best = n
			out = d
	return out


## The cells a fire on `at` burning towards `d` lights next: the cell ahead and the two
## beside that one, each only when open, and none at all when the cell ahead is not open.
static func fire_spread(at: Vector2i, d: Vector2i, grid: RefCounted) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var front := at + d
	if not grid.is_open(front):
		return out
	var side := Vector2i(d.y, d.x)
	for c: Vector2i in [front - side, front, front + side]:
		if grid.is_open(c):
			out.append(c)
	return out


## A whirl at its start: on `at`, going Eco.DIR4 number `d`, for `limit` steps.
static func tornado_new(at: Vector2i, d: int, limit: int) -> Dictionary:
	return {"cell": at, "dir": d, "count": 0, "limit": limit, "turn_at": 1, "inc": 1, "flag": true, "wall": false}


## One step of a whirl (it changes `w`). False when it has nowhere to go: it is over and
## did not move. Else it stands on its next cell (strike there), and `w.count` reaching
## `w.limit` means that was its last step.
## In the open it turns right after 1, 1, 2, 2, 3, 3 ... steps; the first time the cell
## ahead is not open it stops doing that for good and takes the first open one of the three
## ways Eco.TORNADO_ASIDE gives for the way it was going.
static func tornado_step(w: Dictionary, grid: RefCounted) -> bool:
	var to: Vector2i = w.cell + Eco.DIR4[w.dir]
	if not grid.is_open(to):
		w.wall = true
		var found := false
		for d: int in Eco.TORNADO_ASIDE[w.dir]:
			if grid.is_open(w.cell + Eco.DIR4[d]):
				w.dir = d
				to = w.cell + Eco.DIR4[d]
				found = true
				break
		if not found:
			return false
	w.cell = to
	w.count += 1
	if w.count < w.limit and not w.wall and w.count == w.turn_at:
		w.dir = Eco.TORNADO_TURN[w.dir]
		w.turn_at += w.inc
		if w.flag:
			w.inc += 1
		w.flag = not w.flag
	return true
