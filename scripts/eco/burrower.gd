extends Node2D
## Tier-three creature, stage one (task ECO-014, design DES-002): one creature, no breeding.
##
## It lives in the soil blocks that touch a tunnel (corners count) and moves from block to
## block there without opening anything. Leaving a block, it drops 1 point of what it
## carries into it, down to Eco.BURROWER_KEEP: it spreads out what the mosses gathered.
##   - Hatched by digging rich soil, or dug out by the player: it sits stunned in the open
##     cell, walks a few cells (straight until blocked, as the moss does), then goes into
##     the wall beside it.
##   - Hungry and with an ant unit near the tunnel cell it looks out on, it stops and puts
##     its head out. When a unit stands on that cell it takes one ant, draws back and moves
##     on: one ant per ambush. With nobody coming it gives up after a while and moves on.
##   - Every few moves cost 1 HP, in the soil or in the open; waiting costs nothing. At 0 HP
##     it dies and the scene returns what it held to the soil.
## Coming right out of the soil to strike belongs to stage three (heroes) and is not here.
##
## Stage two (task ECO-016, a trial of the second draft of DES-002): den and egg.
##   - Once it has spread what it had to spare, it digs a den in the thick soil right behind
##     its block (or takes an empty den it passes) and from then on keeps to the wall near
##     the den's door. Too weak, or cut off from the den, it gives it up and roams again.
##   - Not hungry and standing at the door of its empty den, it lays one egg. It does not
##     move and loses no HP while it digs or lays.
##   - With food to spare for the egg, or ready to lay, it walks home by the shortest way.
##     At the door the scene moves what it has to spare into the egg and hatches the egg
##     when it is full.
## ECO-017, the second trial: with `stays_by_den` false it does not keep to the wall near
## its den. It roams exactly as a creature without a den does and only walks home, from
## wherever it is, when it has an egg to feed or to lay. Everything else is the same.
## ECO-018, the third trial (`shared_dens` true): nobody keeps a den. A creature that has
## eaten since it was born or last laid, is not hungry and carries something to spare is
## ready to lay: it walks to the nearest empty den, or digs one behind its block when none is
## near, and lays at the door. The egg takes what it has to spare and hatches by itself.
## ECO-019, the fourth trial: the scene may start a hatched one out in the tunnel with `young`
## set. It then sits stunned and walks like one dug out, and until it is in the soil for the
## first time a hungry ant unit can catch it (`catchable`, `hold`, `bitten`, `release`).
##
## ECO-020, stage three of DES-002 (a trial; the details are the AI's): heroes. Its 1x3 is the
## tunnel cell beside it and the open cells beside that one. A hero on one of the ends: it
## bursts out of the wall onto the middle cell with a heavy blow (STRIKE) and then stands
## there hitting the hero (FIGHT) until none is in reach, when it goes back into a wall. A
## hero on the middle cell itself: it only bites from the wall (SNAP). Out in a tunnel, or
## with its head out, a hero's blow reaches it (`reach_cell`, `hurt`).
##
## ECO-035, a trial (`hunter` true; the numbers are in eco_spec.gd): the soil is its ground. It
## is slow in a tunnel and quick in the soil, and notices a hero while it is moving from block to
## block too. A hero anywhere in its 1x3 brings it right out of the wall (it does not bite at a
## hero from the block as it bites at ants): onto the middle cell, also when the hero stands
## there. The blow it comes out with frightens the hero it lands on (the scene stuns that hero).
## Then it stands in the tunnel and fights as before. Walking in a tunnel it stops and hits as
## soon as a hero is beside it, not only when the cell is walked.
## Round three (the user, 2026-12-12): out in a tunnel, grown and hungry, with an ant unit on its
## cell or on a cell beside it, it stops and bites: one ant a bite, as from a block, and again
## for as long as it is hungry and a unit is in reach. Heroes come first.
##
## ECO-036, a trial (`alert` true; the numbers are in eco_spec.gd): it watches for heroes as it
## lies in wait for ants. In a block, with a hero within sight of an open cell beside it, hungry
## or not: it stops, draws its back in and puts its head out on the side the hero is nearest
## (WATCH). A hero in its 1x3 brings it out as before. With the hero out of sight for a while
## it draws its head in and goes on. It watches for as long as a hero is in sight, and bites no
## ant meanwhile. A hero comes before an ant it was waiting for, and before a den it was
## digging (it digs again later); laying is not broken off.
##
## The scene supplies `sense` and `prey_at` and settles what the signals report; this node
## changes neither the grid nor the ants.
##
## The look (task ART-012): sprites pre-rendered with SpriteKiln, the grown one and the young one
## (art_src/specs/characters/burrower and burrower_young), played by the heroes' sprite player
## hero_look.gd. Out in a tunnel it is the whole animal. Going into a block, coming out of one,
## and with its head out of one, the sprite is cut off at the face of the block, so what is
## inside the soil does not show.
##
## Inside a block (task ART-013, the user's choice of 2026-12-13, "its back out of the soil"): the
## same sprite, lying in the soil along the face of the block towards the tunnel, so that only
## the dome of plates on its back stands out of that face into the open cell (the user,
## 2026-12-14: out of the face beside the open cell, not out of the middle of a block). The
## picture is turned so that its back points at the open cell: upright in a floor, upside down
## in a ceiling, on its side in a wall.
## The third version (the user, 2026-12-14, after looking at it: the move looked poor, there
## were black lines, and corners and blocks that stick out went wrong). With `soil_over` set the
## scene draws the soil and its lips over this sprite (the map in two layers, the sprite between
## them), so the soil itself hides what is inside it: nothing is cut off along a straight line,
## and no crack or trail is drawn. What follows from that:
##   - along a straight wall its back glides on without stopping, a little quicker in the
##     middle of each block (the drawn place only; the rules count the move evenly);
##   - where the tunnel turns away from it (a block that touches the tunnel only by a corner)
##     its back slides in behind the soil of the corner and comes out along the other wall;
##   - round a block that sticks out (open on two sides) it turns down into the soil, so its
##     back sinks under the face it leaves, and then comes up out of the face it goes along;
##   - behind a block that sticks out of the wall it passes hidden.
## Digging a den it shakes and throws dust; laying it lies low and still.
## Half way through a move, where its back stands out into an open cell, `stirred` tells the
## scene, which throws dust out of that face.

const Spec := preload("res://scripts/burrow/grid_spec.gd")
const Eco := preload("res://scripts/eco/eco_spec.gd")
const Rules := preload("res://scripts/eco/eco_rules.gd")
const HeroLook := preload("res://scripts/hero/hero_look.gd")      # a sprite player; nothing in it is about heroes
const LOOK_GROWN := preload("res://assets/spritekiln/burrower/burrower.tscn")
const LOOK_YOUNG := preload("res://assets/spritekiln/burrower_young/burrower_young.tscn")

## It moved out of soil block `from` into the next one.
signal moved(b: Node2D, from: Vector2i)
## Its jaws close on `unit`.
signal bit(b: Node2D, unit: Node2D)
## It went into, or came out of, the soil at `at` (pixels). For effects only.
signal broke_soil(b: Node2D, at: Vector2)
## Out of HP. `had` is the nutrient it held; the scene returns it to the soil.
signal died(b: Node2D, had: int)
## The closing fade is over and the node can go.
signal gone(b: Node2D)
## It stands in a block right beside its den: the scene feeds the egg and hatches it when full.
signal home(b: Node2D)
## It has finished digging at `at`: the scene hollows the block out and makes it the keeper.
signal dug_den(b: Node2D, at: Vector2i)
## It has finished laying: the scene puts the egg in its den and takes the HP.
signal laid(b: Node2D)
## It gives its den up (`why`): the scene empties the den.
signal left_den(b: Node2D, why: String)
## ECO-019. Ants have eaten it while it was out as a young one; what it held went to them.
signal taken(b: Node2D)
## ECO-019. A young one has gone into the soil for the first time: it is young no longer.
signal settled(b: Node2D)
## ECO-020. It hits a hero: `times` its attack (more than 1 for the blow it bursts out with).
signal struck(b: Node2D, times: int)
## ART-013. In the soil it shakes the face its back stands out of, at `at` (pixels); `out` is
## the way to the open cell. For effects only.
signal stirred(b: Node2D, at: Vector2, out: Vector2i)

enum Phase { DAZE, WALK, DIVE, TUNNEL, LURK, BITE, EMERGE, STUCK, DEAD, DIG, LAY, HELD, STRIKE, FIGHT, SNAP, WATCH }

const FADE_SECONDS := 0.9
const SOIL_SHOW_PX := 18.0           ## ART-013: how much of its back stands out of the face of the block (the dome of plates is the top 22 px of the sprite)
const SOIL_LAY_PX := 9.0             ## ... while it lays
const SOIL_HEAVE_PX := 2.0           ## ... and how much more in the middle of a block, where it moves quickest
const SOIL_SURGE := 0.05             ## how uneven its glide is: 0 even; the speed goes from 1 - TAU * this to 1 + TAU * this
const SOIL_SINK_PART := 0.34         ## turning down into the soil away from the face its back is out of: the part of the move it still lies as it lay (its back is under by then)
const SOIL_DIG_PUFF_SECONDS := 0.7   ## digging a den: dust out of the face this often
const SOIL_TOP_Y := -18.0            ## the top of the dome in the sprite, from the cell centre the sprite is placed on
const SOIL_RISE_PER_SECOND := 3.0    ## how fast the back comes up once it is in a block
const SOIL_STIR_AT := 0.45           ## the part of a move at which it shakes the face of the block it comes into
const HUNTER_STREAK_PX := 46.0       ## ECO-035: the longest of the lines beside it as it bursts out
const C_STREAK := Color(0.93, 0.86, 0.72, 0.8)
const WALK_CYCLES_PER_CELL := 2.0    ## turns of the walk clip a cell. The clip is drawn for 4 (a quarter cell a turn); at 2 the legs go at about the clip's own pace and the feet slide a little
const PEEK_OUT_PX := 26.0            ## head out of a block: how far the sprite stands from the block's centre, towards the tunnel (22 px of it show past the soil's lip)
const BITE_LUNGE_PX := 10.0          ## biting from the block: how much further it comes out at the height of the bite
const BODY_MID_PX := 23.0            ## the middle of the grown one's body above the ground under it: what it is turned about
const STRIKE_HIT_AT := 0.6           ## bursting out: the part of the phase at which the clip's blow comes down
const FIGHT_HIT_AT := 0.85           ## hitting out in the tunnel: the same
const FADE_FROM := 0.6               ## dead: the part of FADE_SECONDS it stays whole for (the clip of it sinking down plays meanwhile)
const CLIP_SPAN := 640.0             ## pixels: the side of the square the sprites show in
const C_STAR := Color("ffe27a")

var grid: RefCounted
var rng: RandomNumberGenerator
var uid := 0
## func(b: Node2D) -> Vector2i: direction of the open cell beside it near which an ant unit
## is, or Vector2i.ZERO.
var sense := Callable()
## func(cell: Vector2i) -> Node2D: a living ant unit standing on `cell`, or null.
var prey_at := Callable()
## func(b: Node2D) -> Dictionary, asked when it has nothing to spare and no den: {"dig": cell}
## for a block beside it where it can dig one, {} for nothing. The scene may instead make it
## the keeper of an empty den beside it during the call (`den` is set when it returns).
var den_site := Callable()
## func(b: Node2D) -> bool: nothing but its own state stands in the way of laying (the scene
## looks for other creatures near the den).
var may_lay := Callable()
## ECO-018. func(b: Node2D) -> Dictionary, asked when it is ready to lay and dens are shared:
## {"dig": cell}, {"lay": den cell}, {"step": move} or {} (see Rules.den_plan).
var den_plan := Callable()
## ECO-020. func(b: Node2D) -> Dictionary: Rules.ambush for the block it is in.
var foe := Callable()
## ECO-020. func(b: Node2D) -> bool: a hero stands on its cell or right beside it.
var foe_near := Callable()
## ECO-036. func(b: Node2D) -> Vector2i: the way to the open cell beside its block that a hero is
## within sight of (the nearest hero's, with several), or Vector2i.ZERO.
var foe_sense := Callable()

# --- logic state
var cell := Vector2i.ZERO
var dir := Vector2i.RIGHT
var in_soil := false               ## its cell is a soil block
var face := Vector2i.ZERO          ## while waiting or biting: the way to the tunnel cell it looks out on
var carried := 0
var hp := Eco.BURROWER_HP_INITIAL
var alive := true
var phase: int = Phase.DAZE
var age := 0.0
var total_moves := 0
var bites := 0
var waits := 0                     ## times it put its head out
var den: Node2D                    ## the den it keeps (den.gd), or null. The scene sets it.
var stays_by_den := Eco.BURROWER_STAYS_BY_DEN   ## true: the first trial (ECO-016). The scene sets it.
var shared_dens := Eco.BURROWER_SHARED_DENS     ## true: the third trial (ECO-018), where nobody keeps a den. The scene sets it.
var fed := false                   ## it has eaten since it was born or last laid (ECO-018). The scene sets it.
var lay_at := Vector2i(-1, -1)     ## the shared den it is laying in, or last laid in (ECO-018)
var young := false                 ## ECO-019: hatched out in the tunnel and not yet inside the soil. The scene sets it.
var held := false                  ## ECO-019: an ant unit has caught it
var slain := false                 ## ECO-020: a hero killed it (the scene tells that from starving)
var strikes := 0                   ## ECO-020: times it burst out of the wall at a hero
var alert := false                 ## ECO-036: the trial is on. The scene sets it (Eco.BURROWER_ALERT_ON); off, it is as before.
var watches := 0                   ## ECO-036: times it put its head out to watch a hero
var level := 1                     ## which species of its tribe it is, fixed at birth (ECO-025). The scene sets it.
var hp_cap := Eco.BURROWER_HP_MAX    ## its species' cap. The scene sets it.
var hunter := false                ## ECO-035: the trial is on. The scene sets it (Eco.BURROWER_HUNTER_ON); off, it is as before.

# --- presentation state
var pos := Vector2.ZERO            ## cells, continuous

var _t := 0.0
var _dur := 1.0
var _next := Vector2i.ZERO
var _next_dir := Vector2i.RIGHT
var _open_left := 0                ## cells still to walk in the open before it goes into a wall
var _gap_left := 0                 ## blocks to move on before it may lie in wait again
var _target: Node2D
var _hit := false
var _bite_way := Vector2.RIGHT     ## ECO-035: biting out in a tunnel, the way to the unit (cells, length 1)
var _clock := 0.0
var _fade := 0.0
var _gone := false
var _dig_at := Vector2i(-1, -1)    ## the block it is hollowing out
var _flinch := 0.0                 ## 1 right after an ant's bite, fading
var _clip: Control                 ## ART-012: the sprites show only inside its rectangle
var soil_over := false             ## ART-013: the scene draws the soil over what is at z -1 and under z 0 (see the header)
var _calm := 0.0                   ## ECO-036: seconds it has watched with no hero in sight
var _duck := 0.0                   ## ART-013: 0..1, its back drawn in because somebody stands on the open cell it would stand out into
var _dome := 0.0                   ## ART-013: 0..1, how far its back has come up out of the soil
var _stirred := false              ## ART-013: this move has shaken the block's face already
var _soil_back := Vector2i.UP      ## ART-013: lying in a block, the way its back points (at the open cell)
var _soil_head := Vector2i.RIGHT   ## ... and the way it is heading along that face
var _puff := 0.0                   ## ART-013: seconds until the next dust while it digs
var _grown: HeroLook
var _kid: HeroLook


## Hatched in the open cell `at`, holding `nutrient`.
func setup(g: RefCounted, r: RandomNumberGenerator, id: int, at: Vector2i, nutrient: int) -> void:
	grid = g
	rng = r
	uid = id
	cell = at
	carried = nutrient
	z_index = 2
	_stun()


## The soil block it was in has been dug away: it is left sitting in the open.
func expose() -> void:
	if alive:
		_stun()


## Put it straight into soil block `c` (after a dive; also used by tests).
func enter_soil(c: Vector2i) -> void:
	cell = c
	in_soil = true
	face = Vector2i.ZERO
	pos = Spec.center(cell)
	if young:
		young = false
		settled.emit(self)
	_plan_soil()


## ECO-019: a young one out in a tunnel can be caught by ants; not once it is going into a wall.
func catchable() -> bool:
	return alive and young and not in_soil and not held and (phase == Phase.DAZE or phase == Phase.WALK or phase == Phase.STUCK)


## An ant unit standing at `at` (cells) has caught it: it is held there until it is eaten or
## let go.
func hold(at: Vector2) -> void:
	held = true
	cell = Spec.cell_of(at)
	pos = at
	phase = Phase.HELD
	_t = 0.0
	_dur = 1.0


## The unit holding it is gone before it finished: it carries on from where it is.
func release() -> void:
	if not held or not alive:
		return
	held = false
	_plan_open()


## An ant's jaws close on it (visual only).
func flinch() -> void:
	_flinch = 1.0


## Bitten for `damage`. Returns -1 while it lives; once dead, the nutrient it held (the caller
## owns it from now on).
func bitten(damage: int) -> int:
	if not alive:
		return -1
	hp -= damage
	if hp > 0:
		return -1
	var had := carried
	carried = 0
	hp = 0
	alive = false
	held = false
	face = Vector2i.ZERO
	phase = Phase.DEAD
	taken.emit(self)
	return had


## ECO-020. Where a hero's blow reaches it: its own cell when it is out in a tunnel, the
## tunnel cell its head is out on while it waits or bites, null inside the soil.
func reach_cell() -> Variant:
	if not alive:
		return null
	if not in_soil:
		return null if phase == Phase.DIVE else cell
	if face != Vector2i.ZERO and (phase == Phase.LURK or phase == Phase.BITE or phase == Phase.SNAP or phase == Phase.WATCH):
		return cell + face
	return null


## ECO-020. A hero's blow lands on it. At 0 HP it is dead and the scene returns what it held
## to the soil.
func hurt(damage: int) -> void:
	if not alive:
		return
	hp -= damage
	_flinch = 1.0
	if hp > 0:
		return
	hp = 0
	alive = false
	slain = true
	held = false
	face = Vector2i.ZERO
	var had := carried
	carried = 0
	phase = Phase.DEAD
	died.emit(self, had)


func _step_open() -> float:
	return Eco.BURROWER_HUNTER_STEP_OPEN if hunter else Eco.BURROWER_STEP_OPEN


func _step_soil() -> float:
	return Eco.BURROWER_HUNTER_STEP_SOIL if hunter else Eco.BURROWER_STEP_SOIL


func _stun() -> void:
	in_soil = false
	face = Vector2i.ZERO
	_target = null
	pos = Spec.center(cell)
	_open_left = Eco.BURROWER_OPEN_WALK
	var ways: Array[Vector2i] = []
	for d in Spec.DIRS:
		if grid.is_open(cell + d):
			ways.append(d)
	if not ways.is_empty():
		dir = ways[rng.randi_range(0, ways.size() - 1)]
	phase = Phase.DAZE
	_t = 0.0
	_dur = Eco.BURROWER_DAZE


func advance(delta: float) -> void:
	age += delta
	_clock += delta
	_flinch = maxf(_flinch - delta * 3.0, 0.0)
	if phase == Phase.DEAD:
		_fade += delta
		modulate.a = clampf((FADE_SECONDS - _fade) / (FADE_SECONDS * (1.0 - FADE_FROM)), 0.0, 1.0)
		_sync_look()
		if _fade >= FADE_SECONDS and not _gone:
			_gone = true
			gone.emit(self)
		return
	if _under():
		_dome = minf(_dome + delta * SOIL_RISE_PER_SECOND, 1.0)
		# an ant unit or a hero on the open cell its back would stand out into: it draws its back in (the look only)
		var busy: bool = (prey_at.is_valid() and prey_at.call(Spec.cell_of(pos) + _soil_back) != null) \
				or (foe_near.is_valid() and foe_near.call(self))
		_duck = move_toward(_duck, 1.0 if busy else 0.0, delta * 6.0)
		if phase == Phase.DIG:
			_puff -= delta
			if _puff <= 0.0:
				_puff = SOIL_DIG_PUFF_SECONDS
				_stir()
	else:
		_dome = 0.0
		_puff = 0.0
	if hunter and (phase == Phase.FIGHT or (phase == Phase.BITE and not in_soil)):
		pos = pos.move_toward(Spec.center(cell), delta * 1.5)      # it stopped part of the way to a cell
	var left := delta
	var guard := 0
	while left > 0.0 and guard < 64 and phase != Phase.DEAD:
		guard += 1
		var use := minf(left, _dur - _t)
		_t += use
		left -= use
		if phase == Phase.LURK:
			_watch()
		elif phase == Phase.WATCH:
			_watch_foe(use)
		elif phase == Phase.DIG and alert:
			_notice()                          # ECO-036: a hero in sight breaks the digging off
		elif phase == Phase.TUNNEL and hunter and _t < _dur - 0.00001:
			_watch_moving()
		elif phase == Phase.WALK and hunter and not held and _t < _dur - 0.00001:
			_watch_walking()
		elif phase == Phase.SNAP and not _hit and _t >= Eco.BURROWER_BITE_HIT_AT:
			_hit = true
			struck.emit(self, 1)
		elif phase == Phase.BITE and not _hit and _t >= Eco.BURROWER_BITE_HIT_AT:
			_hit = true
			if is_instance_valid(_target) and _target.alive:
				bites += 1
				bit.emit(self, _target)
		if phase == Phase.TUNNEL and not _stirred and _f() >= SOIL_STIR_AT:
			_stirred = true
			_stir()
		if _t >= _dur - 0.00001:
			_finish_phase()
		else:
			break
	_sync()


## ECO-035. Moving from one block to the next, with a hero in the 1x3 of either: in the first
## half of the move it stays in the block it was leaving and deals with the hero from there (the
## move does not count); in the second half it is in the next block at once and does so there.
func _watch_moving() -> void:
	if not foe.is_valid():
		return
	if _f() < 0.5:
		if _ambush():
			pos = Spec.center(cell)
		return
	var here := cell
	cell = _next
	var a: Dictionary = foe.call(self)
	cell = here
	if not a.is_empty():
		_t = _dur                          # the move is over now; _plan_soil finds the hero


## ECO-035. Walking in a tunnel with a hero beside it: it stops where it is and hits. With no
## hero, hungry and with an ant unit beside it: it stops and bites. It counts as standing on the
## cell it is nearer to; in the second half of the step that is the next one.
func _watch_walking() -> void:
	var here := cell
	var over := _f() >= 0.5
	if over:
		cell = _next
	var fight: bool = foe_near.is_valid() and foe_near.call(self)
	var prey: Node2D = null if fight else _prey_near()
	if not fight and prey == null:
		cell = here
		return
	if over:
		dir = _next_dir
		_open_left -= 1
	_t = 0.0
	if fight:
		phase = Phase.FIGHT
		_dur = Eco.BURROWER_HIT_SECONDS
	else:
		_bite_open(prey)


## ECO-035. Out in a tunnel, grown and hungry: a living ant unit on its cell, on the cell ahead
## or on another cell beside it, in that order. Null for none, and always with the trial off.
func _prey_near() -> Node2D:
	if not hunter or young or held or in_soil or not prey_at.is_valid() or not Rules.burrower_hungry(hp):
		return null
	var u: Node2D = prey_at.call(cell)
	if u == null:
		u = prey_at.call(cell + dir)
	for d in Spec.DIRS:
		if u == null and d != dir:
			u = prey_at.call(cell + d)
	return u


## ECO-035. It turns to ant unit `u` and bites, standing in the tunnel.
func _bite_open(u: Node2D) -> void:
	_target = u
	_hit = false
	face = u.cell - cell                   # ZERO: the unit stands on its own cell
	if face != Vector2i.ZERO:
		dir = face
	var to: Vector2 = u.pos - pos
	_bite_way = to.normalized() if to.length() > 0.05 else Vector2(dir)
	phase = Phase.BITE
	_t = 0.0
	_dur = Eco.BURROWER_BITE_SECONDS


## ECO-036. A hero within sight of an open cell beside its block: it puts its head out on that
## side and watches. False with none, and always with the trial off.
func _notice() -> bool:
	if not alert or not foe_sense.is_valid():
		return false
	var f: Vector2i = foe_sense.call(self)
	if f == Vector2i.ZERO:
		return false
	face = f
	_target = null
	_calm = 0.0
	watches += 1
	phase = Phase.WATCH
	_t = 0.0
	_dur = 3600.0                          # it watches until something ends it
	broke_soil.emit(self, (Spec.center(cell) + Vector2(face) * 0.5) * Spec.CELL_PX)
	return true


## ECO-036. Watching: a hero in its 1x3 brings it out; a hero nearer another side turns it to
## that side; with none in sight for Eco.BURROWER_ALERT_HOLD it draws its head in and goes on.
func _watch_foe(seconds: float) -> void:
	if _ambush():
		return
	var f: Vector2i = foe_sense.call(self) if alert and foe_sense.is_valid() else Vector2i.ZERO
	if f == Vector2i.ZERO:
		_calm += seconds
		if _calm >= Eco.BURROWER_ALERT_HOLD:
			face = Vector2i.ZERO
			_plan_soil()
		return
	_calm = 0.0
	if f != face:
		face = f
		broke_soil.emit(self, (Spec.center(cell) + Vector2(face) * 0.5) * Spec.CELL_PX)


## Head out: an ant unit on the tunnel cell it looks out on is taken.
func _watch() -> void:
	if _ambush():
		return
	if _notice():
		return                             # ECO-036: a hero comes before the ant it was waiting for
	if not prey_at.is_valid():
		return
	var u: Node2D = prey_at.call(cell + face)
	if u == null:
		return
	_target = u
	_hit = false
	phase = Phase.BITE
	_t = 0.0
	_dur = Eco.BURROWER_BITE_SECONDS


func _finish_phase() -> void:
	match phase:
		Phase.DAZE:
			_plan_open()
		Phase.WALK:
			cell = _next
			dir = _next_dir
			pos = Spec.center(cell)
			_open_left -= 1
			if _step_cost():
				_plan_open()
		Phase.DIVE:
			if grid.is_open(_next):
				# the block was dug away while it was going in: it is simply in the open there
				cell = _next
				pos = Spec.center(cell)
				_plan_open()
			else:
				enter_soil(_next)
		Phase.TUNNEL:
			var from := cell
			cell = _next
			dir = _next_dir
			pos = Spec.center(cell)
			_gap_left = maxi(_gap_left - 1, 0)
			moved.emit(self, from)
			if not _step_cost():
				return
			if grid.is_open(cell):
				# the block it was heading for was dug away under it
				_stun()
			else:
				_plan_soil()
		Phase.LURK:
			# nobody came
			face = Vector2i.ZERO
			_gap_left = Eco.BURROWER_LURK_GAP
			_plan_soil()
		Phase.BITE:
			# one ant per ambush: it draws back with its catch and moves on, however hungry
			_target = null
			face = Vector2i.ZERO
			if not in_soil:
				_plan_open()                   # ECO-035, bitten out in a tunnel: still hungry and a unit still in reach, it bites again
				return
			_gap_left = Eco.BURROWER_LURK_GAP
			_plan_soil()
		Phase.EMERGE:
			cell = _next
			in_soil = false
			pos = Spec.center(cell)
			_open_left = Eco.BURROWER_OPEN_WALK
			_plan_open()
		Phase.DIG:
			dug_den.emit(self, _dig_at)        # the scene hollows the block out, if it still can
			_plan_soil()
		Phase.LAY:
			if den != null or shared_dens:
				laid.emit(self)
			_plan_soil()
		Phase.HELD:
			_t = 0.0                           # held by ants: it stays until it is eaten or let go
		Phase.WATCH:
			_t = 0.0                           # ECO-036: still watching (_watch_foe ends it)
		Phase.STRIKE:
			cell = _next
			in_soil = false
			face = Vector2i.ZERO
			pos = Spec.center(cell)
			strikes += 1
			struck.emit(self, Eco.BURROWER_STRIKE_TIMES)
			_fight_on()
		Phase.FIGHT:
			struck.emit(self, 1)
			_fight_on()
		Phase.SNAP:
			face = Vector2i.ZERO
			_plan_soil()                       # it bites again for as long as the hero stands there
		Phase.STUCK:
			# nowhere to go counts as a move, so that it cannot sit there for ever
			if _step_cost():
				if in_soil:
					_plan_soil()
				else:
					_plan_open()


## One completed move: counts it and takes the HP it costs. False when that killed it.
func _step_cost() -> bool:
	total_moves += 1
	hp = Rules.burrower_move_hp(hp, total_moves)
	if hp > 0:
		return true
	hp = 0
	alive = false
	face = Vector2i.ZERO
	var had := carried
	carried = 0
	phase = Phase.DEAD
	died.emit(self, had)
	return false


## ECO-020. A hero in its 1x3: on an end cell, it bursts out onto the middle one; on the
## middle cell, it bites from the wall. False with no hero there.
func _ambush() -> bool:
	if not foe.is_valid():
		return false
	var a: Dictionary = foe.call(self)
	if a.is_empty():
		return false
	face = a.face
	_target = null
	_hit = false
	_t = 0.0
	if a.strike or hunter:                 # ECO-035: a hero on the middle cell brings it out too
		_next = cell + face
		dir = face
		phase = Phase.STRIKE
		_dur = Eco.BURROWER_STRIKE_SECONDS
	else:
		phase = Phase.SNAP
		_dur = Eco.BURROWER_BITE_SECONDS
	broke_soil.emit(self, (Spec.center(cell) + Vector2(face) * 0.5) * Spec.CELL_PX)
	return true


## ECO-020. Out in the tunnel: with a hero in reach it keeps hitting; with none it goes back
## into a wall.
func _fight_on() -> void:
	_t = 0.0
	if not alive:
		return
	if foe_near.is_valid() and foe_near.call(self):
		phase = Phase.FIGHT
		_dur = Eco.BURROWER_HIT_SECONDS
		return
	_open_left = 0
	_plan_open()


## In a tunnel: walk on, or go into the wall once it has walked far enough.
func _plan_open() -> void:
	_t = 0.0
	if not held and foe_near.is_valid() and foe_near.call(self):
		phase = Phase.FIGHT                # a hero right beside it: it stands and hits back
		_dur = Eco.BURROWER_HIT_SECONDS
		return
	var prey := _prey_near()
	if prey != null:
		_bite_open(prey)                   # ECO-035: hungry, and an ant unit is in reach
		return
	var step: Dictionary = Rules.next_step(cell, dir, grid.is_open, rng)
	if _open_left <= 0 or not step.moved:
		var walls: Array[Vector2i] = []
		for d in Spec.DIRS:
			if grid.is_soil(cell + d):
				walls.append(d)
		if not walls.is_empty():
			dir = walls[rng.randi_range(0, walls.size() - 1)]
			_next = cell + dir
			phase = Phase.DIVE
			_dur = Eco.BURROWER_HUNTER_DIVE if hunter else Eco.BURROWER_DIVE
			broke_soil.emit(self, (Spec.center(cell) + Vector2(dir) * 0.5) * Spec.CELL_PX)
			return
	if not step.moved:
		phase = Phase.STUCK
		_dur = _step_open()
		return
	_next = step.pos
	_next_dir = step.dir
	phase = Phase.WALK
	_dur = _step_open()


## In the soil: lie in wait if it is hungry and an ant unit is near; otherwise see to its
## den (stage two) and move on.
func _plan_soil() -> void:
	_t = 0.0
	if _ambush():
		return
	if _notice():
		return
	if Rules.burrower_hungry(hp) and _gap_left <= 0 and sense.is_valid():
		var f: Vector2i = sense.call(self)
		if f != Vector2i.ZERO:
			face = f
			waits += 1
			phase = Phase.LURK
			_dur = Eco.BURROWER_PATIENCE
			broke_soil.emit(self, (Spec.center(cell) + Vector2(face) * 0.5) * Spec.CELL_PX)
			return
	var step: Dictionary = _den_business()
	if step.has("busy"):
		return
	if step.is_empty():
		step = Rules.burrower_step(cell, dir, grid, rng)
	if step.moved:
		_next = step.pos
		_next_dir = step.dir
		phase = Phase.TUNNEL
		_dur = _step_soil()
		_stirred = false
		return
	# no block to move on to: come out and look for another wall (a keeper that stays by its
	# den does not)
	var windows: Array[Vector2i] = Rules.burrower_windows(cell, grid)
	if windows.is_empty() or (den != null and stays_by_den):
		phase = Phase.STUCK
		_dur = _step_soil()
		return
	dir = windows[rng.randi_range(0, windows.size() - 1)]
	_next = cell + dir
	phase = Phase.EMERGE
	_dur = Eco.BURROWER_DIVE
	broke_soil.emit(self, (Spec.center(cell) + Vector2(dir) * 0.5) * Spec.CELL_PX)


## Stage two (ECO-016). With a den: give it up when too weak or cut off from it; at its
## door let the scene feed the egg, and lay when it may. Without one and with nothing left
## to spare: take an empty den beside it or start digging one.
## Returns {"busy": true} when it stays where it is for a while, its next move when its den
## decides that, and {} otherwise (the caller lets it wander): that is with no den, and, when
## it does not stay by its den (ECO-017), whenever it has nothing to do there.
func _den_business() -> Dictionary:
	if shared_dens:
		return _shared_den_business()
	if den != null and Rules.burrower_leaves_den(hp):
		_leave_den("too weak")
	var field := {}
	if den != null:
		field = Rules.den_field(den.cell, grid)
		if not field.has(cell):
			_leave_den("cut off")
	if den == null:
		if not den_site.is_valid() or not Rules.burrower_settles(carried) or Rules.burrower_leaves_den(hp):
			return {}
		var found: Dictionary = den_site.call(self)
		if found.has("dig"):
			_dig_at = found.dig
			phase = Phase.DIG
			_dur = Eco.BURROWER_DEN_SECONDS
			broke_soil.emit(self, (Spec.center(cell) + Vector2(_dig_at - cell) * 0.5) * Spec.CELL_PX)
			return {"busy": true}
		if den == null:
			return {}
		field = Rules.den_field(den.cell, grid)
	var at_door := int(field.get(cell, -1)) == 0
	if at_door:
		home.emit(self)
		if den != null and not den.has_egg and Rules.burrower_may_lay(hp) and (not may_lay.is_valid() or may_lay.call(self)):
			phase = Phase.LAY
			_dur = Eco.BURROWER_LAY_SECONDS
			return {"busy": true}
	if den == null:
		return {}
	var go_home: bool = Rules.burrower_goes_home(den.has_egg, carried, hp) and not at_door
	if stays_by_den:
		return Rules.burrower_step_home(cell, dir, field, rng, go_home)
	return Rules.burrower_step_roaming(cell, dir, field, go_home)


func _leave_den(why: String) -> void:
	left_den.emit(self, why)
	den = null


## The third trial (ECO-018): dens are shared and it keeps none. Ready to lay, it asks the
## scene what to do: dig a den behind its block, lay in the empty den it stands beside, or
## take a step towards the nearest empty one. Returns as `_den_business` does; {} (not
## ready, or nothing to do about it here) lets the caller move it on as it wanders.
func _shared_den_business() -> Dictionary:
	if not den_plan.is_valid() or not Rules.burrower_ready(fed, hp, carried):
		return {}
	var plan: Dictionary = den_plan.call(self)
	if plan.has("dig"):
		_dig_at = plan.dig
		phase = Phase.DIG
		_dur = Eco.BURROWER_DEN_SECONDS
		broke_soil.emit(self, (Spec.center(cell) + Vector2(_dig_at - cell) * 0.5) * Spec.CELL_PX)
		return {"busy": true}
	if plan.has("lay"):
		lay_at = plan.lay
		phase = Phase.LAY
		_dur = Eco.BURROWER_LAY_SECONDS
		return {"busy": true}
	return plan.get("step", {})


# ------------------------------------------------------------------ look

func _f() -> float:
	return clampf(_t / _dur, 0.0, 1.0)


func _sync() -> void:
	if phase == Phase.TUNNEL:
		var f := _f()
		pos = Spec.center(cell).lerp(Spec.center(_next), f - SOIL_SURGE * sin(TAU * f))      # ART-013: an uneven glide, with no stop between blocks
	elif phase == Phase.WALK or phase == Phase.DIVE or phase == Phase.EMERGE or phase == Phase.STRIKE:
		pos = Spec.center(cell).lerp(Spec.center(_next), _f())
	position = pos * Spec.CELL_PX
	_sync_look()
	queue_redraw()


## ART-013. It is inside a block with its back out of the soil (not with its head out of the face).
func _under() -> bool:
	return in_soil and (phase == Phase.TUNNEL or phase == Phase.STUCK or phase == Phase.DIG or phase == Phase.LAY)


## ART-013. Dust out of the face its back stands out of, a little ahead of it, where that face
## is beside an open cell.
func _stir() -> void:
	if grid.is_open(Spec.cell_of(pos) + _soil_back):
		stirred.emit(self, (pos + Vector2(_soil_back) * 0.5) * Spec.CELL_PX + Vector2(_soil_head) * 14.0, _soil_back)


## ART-013. How it lies in the soil now: [the way it heads, the way its back points].
## Its back points across the way it heads, at an open cell beside the block it is in or the
## one it is moving to, and stays on the side it was on while that still holds. Standing in a
## block whose only open side is ahead of it or behind it, it lies along that face instead.
## With no open cell on either side its back stays as it was (and the soil hides all of it).
func _soil_lie() -> Array:
	var head := dir
	var to := cell
	if phase == Phase.TUNNEL and _next != cell:
		head = _next - cell
		to = _next
	if head.x != 0:
		head = Vector2i(signi(head.x), 0)
	elif head.y != 0:
		head = Vector2i(0, signi(head.y))
	else:
		head = _soil_head
	var side := Vector2i(-head.y, head.x)
	var back := Vector2i.ZERO
	for b: Vector2i in [_soil_back, side, -side]:
		if b.x * head.x + b.y * head.y == 0 and (grid.is_open(cell + b) or grid.is_open(to + b)):
			back = b
			break
	if back == Vector2i.ZERO and to == cell:
		for b: Vector2i in [-head, head]:
			if grid.is_open(cell + b):
				back = b
				head = _soil_head if _soil_head.x * b.x + _soil_head.y * b.y == 0 else Vector2i(-b.y, b.x)
				break
	if back == Vector2i.ZERO:
		back = _soil_back if _soil_back.x * head.x + _soil_back.y * head.y == 0 else side
	return [head, back]


## How far it is in the soil: 0 out in the tunnel .. 1 right inside a block.
func depth() -> float:
	match phase:
		Phase.DIVE: return _f()
		Phase.EMERGE: return 1.0 - _f()
		Phase.STRIKE: return 1.0 - _f()
	return 1.0 if in_soil else 0.0


func _make_look() -> void:
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_grown = HeroLook.new()
	_grown.scene = LOOK_GROWN
	_clip.add_child(_grown)
	_kid = HeroLook.new()
	_kid.scene = LOOK_YOUNG
	_clip.add_child(_kid)


## Seconds into `clip` so that its "hit" frame falls `hit_at` seconds into the phase; what is
## left of the clip after it is hurried when the phase is shorter (as the heroes' blows are).
func _paced(look: HeroLook, clip: StringName, hit_at: float) -> float:
	var at: float = look.event_seconds(clip, &"hit")
	if at < 0.0:
		return _t
	if _t < hit_at:
		return maxf(_t - hit_at + at, 0.0)
	var rest := maxf(_dur - hit_at, 0.05)
	return at + (_t - hit_at) * maxf((look.clip_seconds(clip) - at) / rest, 1.0)


## The point in the middle of the face of soil block `soil` towards the cell `out` of it, from this node (pixels).
## The face as it is drawn: the soil's lip reaches Spec.WALL_RIM into the open cell.
func _face_mid(soil: Vector2i, out: Vector2i) -> Vector2:
	return (Spec.center(soil) + Vector2(out) * (0.5 + Spec.WALL_RIM)) * Spec.CELL_PX - position


## ART-012. Poses the sprites from the phase it is in and the time into it, and cuts them off at
## the face of the block it is going into, coming out of or looking out of.
func _sync_look() -> void:
	if not is_inside_tree():
		return
	if _clip == null:
		_make_look()
	var look: HeroLook = _kid if young else _grown
	_kid.visible = young
	_grown.visible = not young
	look.flash = _flinch * 0.8
	var shown := true
	var at := Vector2.ZERO           # where the sprite's cell centre is, from this node
	var turn := 0.0
	var out := Vector2i.ZERO         # with a block's face in the way: the way out of that block
	var edge := Vector2.ZERO         # and the middle of that face
	var deep := false                # ART-013: drawn behind the soil
	var way := _next - cell
	match phase:
		Phase.DAZE:
			look.face(dir)
			look.pose(&"idle", _clock)
		Phase.WALK:
			look.face(way if way != Vector2i.ZERO else dir)
			look.pose(&"walk", (total_moves + _f()) * WALK_CYCLES_PER_CELL * look.clip_seconds(&"walk"))
		Phase.DIVE:
			look.face(way)
			look.pose(&"walk", (total_moves + _f()) * WALK_CYCLES_PER_CELL * look.clip_seconds(&"walk"))
			out = -way
			edge = _face_mid(_next, out)
		Phase.EMERGE:
			look.face(way)
			look.pose(&"walk", (total_moves + _f()) * WALK_CYCLES_PER_CELL * look.clip_seconds(&"walk"))
			out = way
			edge = _face_mid(cell, out)
		Phase.STRIKE:
			look.face(way)
			look.pose(&"strike", _paced(look, &"strike", _dur * STRIKE_HIT_AT))
			out = way
			edge = _face_mid(cell, out)
		Phase.FIGHT:
			look.face(dir)
			look.pose(&"attack", _paced(look, &"attack", _dur * FIGHT_HIT_AT))
		Phase.BITE when not in_soil:
			# ECO-035: biting an ant unit out in a tunnel. The whole animal, lunging at the unit.
			if absf(_bite_way.x) >= absf(_bite_way.y):
				look.face(Vector2i(1 if _bite_way.x >= 0.0 else -1, 0))
			else:
				look.face(Vector2i(0, 1 if _bite_way.y >= 0.0 else -1))
			look.pose(&"bite", _paced(look, &"bite", Eco.BURROWER_BITE_HIT_AT))
			at = _bite_way * BITE_LUNGE_PX * sin(PI * _f())
		Phase.LURK, Phase.BITE, Phase.SNAP, Phase.WATCH:
			# The side view, pushed out of the block. In a block over or under the tunnel cell the
			# same picture is turned a quarter, head down or head up.
			var reach := PEEK_OUT_PX
			if phase == Phase.LURK or phase == Phase.WATCH:
				look.pose(&"peek", _t)
			else:
				look.pose(&"bite", _paced(look, &"bite", Eco.BURROWER_BITE_HIT_AT))
				reach += BITE_LUNGE_PX * sin(PI * _f())
			at = Vector2(face) * reach
			if face.x != 0:
				look.face(face)
			else:
				look.face(Vector2i.RIGHT)
				turn = PI * 0.5 * face.y
				at -= Vector2(0, HeroLook.FLOOR_Y * Spec.CELL_PX - BODY_MID_PX).rotated(turn)
			out = face
			edge = _face_mid(cell, out)
		Phase.HELD:
			look.face(dir)
			look.pose(&"idle", _clock)
			at.x = (1.0 + 2.0 * _flinch) * sin(_clock * 24.0)      # struggling
		Phase.TUNNEL, Phase.STUCK, Phase.DIG, Phase.LAY when in_soil:
			# ART-013: it lies in the soil along the face of the block towards the tunnel; only the
			# dome of its back stands out of that face, into the open cell
			var lie := _soil_lie()
			var head: Vector2i = lie[0]
			var back: Vector2i = lie[1]
			var sinking := false
			if back != _soil_back:
				if phase == Phase.TUNNEL and _f() < SOIL_SINK_PART and _soil_back == cell - _next and grid.is_open(cell + _soil_back):
					# it turns down into the soil, away from the face its back stands out of: it
					# lies as it lay until its back has gone under that face
					sinking = true
					back = _soil_back
					head = _soil_head
				else:
					_dome = 0.0                    # its back comes up out of the other face
					_stirred = false               # ... with dust
			var high := SOIL_SHOW_PX
			if phase == Phase.TUNNEL:
				look.pose(&"walk", (total_moves + _f()) * WALK_CYCLES_PER_CELL * look.clip_seconds(&"walk"))
				if not sinking:
					high += SOIL_HEAVE_PX * (0.5 - 0.5 * cos(TAU * _f()))
			else:
				look.pose(&"idle", _clock)
				if phase == Phase.LAY:
					high = SOIL_LAY_PX + 1.5 * sin(_clock * 2.6)      # low, slow and heavy
			high *= _dome * (1.0 - _duck)
			# the side view turned so that its back points at the open cell and its head the way it goes
			turn = Vector2(back).angle() + PI * 0.5
			look.face(Vector2i(1 if head.x * cos(turn) + head.y * sin(turn) >= 0.0 else -1, 0))
			# the top of its back is `high` out of a line half way into the soil's lip (the lip is
			# uneven; at 0 nothing of it shows)
			var line := Vector2(back) * (0.5 + Spec.WALL_RIM * 0.5) * Spec.CELL_PX
			if phase == Phase.DIG:
				line += Vector2(head) * 1.5 * sin(_clock * 34.0)      # scrabbling at the block beside it
			at = line - Vector2(0, SOIL_TOP_Y + high).rotated(turn)
			if soil_over:
				deep = true                        # the soil is drawn over it: no cut is needed
			else:
				out = back
				edge = line
			_soil_back = back
			_soil_head = head
		Phase.DEAD:
			shown = not in_soil
			look.pose(&"down", _fade)
		_:
			shown = not in_soil       # in a block: only the swelling shows
			look.face(dir)
			look.pose(&"idle", _clock)
	_clip.visible = shown
	var span := Vector2(CLIP_SPAN, CLIP_SPAN)
	var corner := -span * 0.5
	if out != Vector2i.ZERO:
		corner = edge + Vector2(out) * CLIP_SPAN * 0.5 - span * 0.5      # only what is on the open side of the face
	_clip.position = corner
	_clip.size = span
	look.rotation = turn
	look.position = at - corner
	_clip.z_as_relative = not deep
	_clip.z_index = -1 if deep else 0


func _draw() -> void:
	if hunter and phase == Phase.STRIKE:
		# bursting out: lines beside it, from the face of the block to where it is now
		var way := Vector2(_next - cell)
		var side := Vector2(-way.y, way.x)
		var from: Vector2 = _face_mid(cell, _next - cell)
		var k := 1.0 - _f() * 0.5
		for i in 3:
			var off := side * (-20.0 + 20.0 * i) + (Vector2(0, -12) if way.y == 0.0 else Vector2.ZERO)
			var reach := minf(HUNTER_STREAK_PX * (0.6 + 0.2 * i), maxf((-from).dot(way), 0.0) + 10.0)
			draw_line(from + off, from + off + way * reach, Color(C_STREAK, C_STREAK.a * k), 2.0)
	if phase == Phase.DAZE:
		# stunned: stars going round over its head
		var top := -14.0 if young else -27.0
		for i in 3:
			var a := _clock * 4.0 + TAU * i / 3.0
			draw_circle(Vector2(cos(a) * 16.0, top + sin(a) * 5.0), 2.6, C_STAR)
