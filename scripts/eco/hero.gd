extends Node2D
## Hero, stage one (task ECO-020, a trial of the first draft of DES-003): one hero, no skills,
## no overlord to look for.
##
## It comes in at the entrance and walks the tunnels the way the heroes of the second original
## game do. It remembers every cell it has seen. Standing on a cell it has seen that cell and
## the open cells right beside it; for each of those it counts how many tunnel cells beside
## that one it has not seen yet, and goes where the count is largest (equal counts: its fixed
## order of directions). With nothing new beside it, it goes back to the cell it first came
## from; back at the entrance with nothing new, it leaves. Only cells that were open when it
## came in count as new ground, but it may step over a cell dug since.
##
## With something to fight it stands and hits instead of walking. The scene says which cell
## (`target_at`), knowing where the hero means to go next (`ahead`): in the draft that is any
## creature on its own cell or beside it, in the second round (ECO-021) only one standing on
## `ahead` or one that is fighting it. One blow lands on everything on that cell; the
## scene deals the damage when `swung` fires. At 0 HP it falls and the scene leaves what it
## carried in the soil.
##
## ECO-029 (`as_original`, the scene sets it): the five places the second original game's
## code differs in. It walks and hits at its own pace (`step_seconds`, `hit_seconds`). `seen`
## is one map the heroes of its wave share. With nothing in reach to hit it asks the scene
## for a creature to go after (`chase_at`). With nothing new beside it, it follows another
## hero's trail (`follow_at`), or else goes back along its own (`crumb`), and having started
## back follows nobody until there is new ground.
##
## ECO-030, the overlord: when the scene says he is this hero's to take (`overlord_at`) it
## walks up to him and takes him up; carrying him it only hits what is right beside it and
## goes back along its trail, and at the cell it came in on it is out with him (`took`).
## While he is on the map (`must_stay`) it does not walk out: back at the entrance with
## nothing new it stands a while and searches again from nothing.
##
## ECO-031: on the original's rules (`as_original`) its walking follows the second game's
## thinking function line by line (`_plan_code`, `mode`); see eco_spec.gd. A hero on the old
## rules keeps `_plan` as it was.
##
## ECO-038: on the original's rules it looks for the overlord only from a cell of its trail:
## not while it is after a creature, and not before it has walked the way of a chase back.
##
## ECO-032 (`skills_on`, the scene sets it; only with `as_original`): fighting spirit, MP and
## skills, see eco_spec.gd. The hero keeps the numbers - spirit, MP, cooldowns, the layers of
## the attack boost, the bomb's fuse, the disguise - and counts them down a turn at a time;
## the scene knows the map, so each turn the hero asks it to use a skill (`skill_at`) before
## it would hit, and a wizard asks it which way to shoot along a line (`bolt_at`).
##
## The look (ART-009): a job with pre-rendered sprites (`LOOKS`; the swordsman, the warrior and the hunter so far) shows
## them through hero_look.gd, posed from this script's own phase and time (ART-018: the swordsman's can be the
## H sprites, `h_swordsman`). Every other job
## keeps the placeholder drawn in code. The marks over the head (ECO-032's placeholders) are
## drawn in code for all of them; HP is not drawn over the head.

const Spec := preload("res://scripts/burrow/grid_spec.gd")
const Eco := preload("res://scripts/eco/eco_spec.gd")
const Rules := preload("res://scripts/eco/eco_rules.gd")
const HeroLook := preload("res://scripts/hero/hero_look.gd")
const HeroColors := preload("res://scripts/hero/hero_colors.gd")

## Its blow lands on cell `at`.
signal swung(h: Node2D, at: Vector2i)
## Out of HP.
signal fell(h: Node2D)
## Back at the entrance with nothing new to see: it walks out.
signal left(h: Node2D)
## The closing fade is over and the node can go.
signal gone(h: Node2D)
## ECO-030. It has taken the overlord up.
signal grabbed(h: Node2D)
## ECO-030. It is back at the entrance with the overlord and out of the map.
signal took(h: Node2D)
## ECO-032. The fuse of the barrel it set has run out.
signal fuse_out(h: Node2D)

enum Phase { ENTER, WALK, HIT, FALL, LEAVE, IDLE, CAST }
## ECO-031. What it is about, as the original's states 0, 1, 2, 3, 7, 8 and 0xB: searching;
## stepping back along its trail; following another hero; going after a creature; idling
## back to the entrance; standing at the entrance; stopped to look round before stepping back.
enum Mode { SEARCH, BACK, FOLLOW, CHASE, IDLE, ENTRANCE, LOOK }

const FADE_SECONDS := 0.9
const ENTER_SECONDS := 0.6
const C_DARK := Color("2a2233")
const C_SKIN := Color("f1c9a5")
const C_STEEL := Color("e8edf2")
const C_STEEL_DARK := Color("56606e")
const TUNIC := {"剣士": Color("5d9bd6"), "戦士": Color("c8503f"), "魔法使い": Color("9a6fd0"), "ハンター": Color("5fa56a")}
## ART-009. Job -> the exported sprites that replace the placeholder for it.
const LOOKS := {
	"剣士": preload("res://assets/spritekiln/swordsman/swordsman.tscn"),
	"戦士": preload("res://assets/spritekiln/warrior/warrior.tscn"),
	"ハンター": preload("res://assets/spritekiln/hunter/hunter.tscn"),
	"魔法使い": preload("res://assets/spritekiln/mage/mage.tscn"),
}
## ART-018. The H swordsman of ART-017 (drawn straight on the pixel grid; same rows, clips, durations and events
## as LOOKS' swordsman), shown instead of LOOKS' one while `h_swordsman` is on. A trial: the scene's [F10] turns it
## off and on, on the heroes in the map as well.
const H_SWORDSMAN := preload("res://assets/hero_h/swordsman_h/swordsman_h.tscn")
const HSwordsmanColors := preload("res://scripts/hero/swordsman_h_colors.gd")
static var h_swordsman := true
## ART-010. Job -> tier -> the sprites of that tier, where the tier changes a shape and not only a colour: the
## crest on the warrior's helm (none at tier 0, low at tier 1; LOOKS has the tier-two one, which tier 3 keeps
## until a taller one is made).
const TIER_LOOKS := {
	"戦士": {
		0: preload("res://assets/spritekiln/warrior_t0/warrior_t0.tscn"),
		1: preload("res://assets/spritekiln/warrior_t1/warrior_t1.tscn"),
	},
}
## ART-009 / ECO-033. Skill -> the job's own clip for setting that thing down, where its sprites have one (the
## hunter: a keg, a bundle of stakes, a folded jaw trap). The clip's `place` event is the first frame without the
## thing in the hands: from then on the scene shows its own object.
const PLACE_CLIPS := {"bomb": &"place", "stakes": &"place_stakes", "jaw": &"place_jaw"}
const WALK_CYCLES_PER_CELL := 2.0  ## ART-009: turns of the walk clip per cell walked. One turn carries the body half a cell (hero_base.yaml), so the feet do not slide
const FALL_DISSOLVE_FROM := 0.5    ## ART-009: seconds into the fall at which the sprite starts to dissolve
# ECO-035, the look of a fright (drawn in code; none of it is a rule)
const STUN_POP_SECONDS := 0.3      ## the start: it jumps, lines fly out round its head and a "!" stands over it
const STUN_HOP_PX := 9.0           ## how high it jumps
const STUN_END_SECONDS := 0.3      ## the end: the stars go out over this long
const STUN_RING_Y := -52.0         ## pixels: where the stars go round, above the bar and the pips
const STUN_HEAD_Y := -16.0         ## pixels: about the middle of its head
const C_STUN := Color("ffe27a")
const C_STUN_DARK := Color(0.09, 0.06, 0.06, 0.8)
const STEP := {"L": Vector2i(-1, 0), "R": Vector2i(1, 0), "U": Vector2i(0, -1), "D": Vector2i(0, 1)}

var grid: RefCounted
var uid := 0
var kind := 0
var wave := 0                      ## ECO-024: which wave of this run it came with. The scene sets it.
## func(h: Node2D) -> Variant: the cell it should hit now (Vector2i), or null.
var target_at := Callable()
## ECO-029. func(h: Node2D) -> Variant: the cell to step onto next on the way to a creature it
## goes after (Vector2i), or null.
var chase_at := Callable()
## ECO-029. func(h: Node2D) -> Variant: the cell to step onto next following another hero's
## trail (Vector2i), or null.
var follow_at := Callable()
## ECO-030. func(h: Node2D) -> Variant: null when the overlord is not this hero's to take; the
## hero's own cell when it can take him up from where it stands; else the cell to step onto
## next on the way to him.
var overlord_at := Callable()
## ECO-030. func() -> bool: the overlord is on the map, so the hero does not walk out.
var must_stay := Callable()
var as_original := false           ## ECO-029: the scene sets it before the hero's first step
## ECO-032. func(h: Node2D) -> String: the scene goes through this hero's skills, does what
## the first usable one does and returns its name; "" when it used none.
var skill_at := Callable()
## ECO-032. func(h: Node2D) -> Variant: the way a wizard shoots along a line now (Vector2i),
## or null with no line worth it.
var bolt_at := Callable()
var skills_on := false             ## ECO-032: the scene sets it before the hero's first step
var step_seconds := Eco.HERO_STEP_SECONDS
var hit_seconds := Eco.HERO_HIT_SECONDS

# --- logic state
var cell := Vector2i.ZERO
var dir := Vector2i.DOWN            ## the way it faces: the way of its last step or blow (ECO-039: where it looks for a creature to go after turns with it)
var hp := 1
var hp_max := 1
var atk := 0
var def := 0
var nutrient := 0
var job := ""
var magic := false                 ## its blow goes against magic defence (a wizard)
var alive := true
var present := true                ## in the map and able to fight: false once it has fallen or walks out
var phase: int = Phase.ENTER
var age := 0.0
var entry := Vector2i.ZERO
var order: Array[Vector2i] = Eco.HERO_ORDER
var seen := {}                     ## Vector2i -> true: cells it has looked at
var known := {}                    ## Vector2i -> true: cells that were open when it came in
var came := {}                     ## Vector2i -> Vector2i: the cell it first stepped onto this one from
var crumb := {}                    ## ECO-029. Vector2i -> int: its trail, the number of its first step onto each cell (0 where it came in)
var chase_steps := 0               ## ECO-029: steps taken going after a creature
var follow_steps := 0              ## ECO-029: steps taken along another hero's trail
var carrying := false              ## ECO-030: it has the overlord
var behind := Vector2i(-1, -1)     ## ECO-030: the cell it last stepped off (none since it took the overlord up: (-1, -1))
var lord_steps := 0                ## ECO-030: steps taken towards the overlord
var idles := 0                     ## ECO-030: times it stood at the entrance with nothing to do
var mode := Mode.SEARCH            ## ECO-031
var step_no := 0                   ## ECO-031: the number of its step (the number on the cell of its trail it stands on)
var return_steps := 0              ## ECO-031: steps taken back along the way of a chase
var looks := 0                     ## ECO-031: times it stopped to look round before stepping back
var ahead := Vector2i(-1, -1)      ## the cell it means to step onto next; its own cell when it is about to leave
var steps := 0
var back_steps := 0
var blows := 0
var kills := 0
var hurt_total := 0
# --- ECO-032
var mp := 0
var mp_max := 0
var morale := 0                    ## fighting spirit, 0 .. Eco.MORALE_CAP
var morale_plus := 0               ## its own bonus on every change of it
var skills := {}                   ## skill name -> level 1 .. 3
var cool := {}                     ## skill name -> turns until it can be used again
var boost: Array[int] = [0, 0, 0]  ## turns left on each layer of the attack boost
var stunned := 0.0                 ## ECO-035: seconds it still stands frightened: it neither moves nor hits (a tier-three creature burst out at it)
var scared := false                ## ECO-035: it has had its fright. A hero is frightened once from the time it comes in (the user, 2026-12-13); the scene asks and sets it.
var disguise := 0                 ## the level of the disguise it is in; 0: none
var safe_turns := 0                ## turns nothing hurts it (just disguised)
var bomb_turns := 0                ## turns until the barrel it set goes off; it does not hit meanwhile
var bomb_rest := 0                 ## turns until it may set another
var turns := 0
var casts := {}                    ## skill name -> times used
var torch_cell := Vector2i(-1, -1) ## the torch it stands on and has had its HP from
var last_skill := ""

# --- presentation state
var pos := Vector2.ZERO            ## cells, continuous

var _t := 0.0
var _dur := 1.0
var _next := Vector2i.ZERO
var _hit_at := Vector2i.ZERO
var _landed := false
var _clock := 0.0
var _flash := 0.0
var _fade := 0.0
var _gone := false
var _retreating := false           ## ECO-029: it has started back along its trail and follows nobody (old rules only since ECO-031)
var _chase_path: Array[Vector2i] = []   ## ECO-031: the cells of the chase it is on, from where it left off to where it stands
var _mode_before := Mode.SEARCH    ## ECO-031: what it was about when the chase began
var _rng := RandomNumberGenerator.new()
var _heal_carry := 0.0             ## ECO-032: parts of a point of HP not yet given
var _look: HeroLook                ## ART-009: its sprites (hero_look.gd); null for a job still drawn in code
var _stun_age := 0.0               ## ECO-035: seconds since the fright it is in began
var _main := -1                    ## ART-018: what `wear` was given, kept for `restyle`
var _tier := -1


func _set_look(scene: PackedScene) -> void:
	if _look != null:
		remove_child(_look)
		_look.queue_free()
	_look = HeroLook.new()
	_look.scene = scene
	_look.show_behind_parent = true       # the marks over its head stay on top
	add_child(_look)


## ART-010. Its own main colour (a number of HeroColors.MAIN for its job) and the mark of its tier (0..3), on the
## job's sprites. Called after `setup`; a job without sprites or a number out of range is left as it is.
func wear(main: int, tier: int) -> void:
	if _look == null:
		return
	_main = main
	_tier = tier
	var by_tier: Dictionary = TIER_LOOKS.get(job, {})
	if by_tier.has(tier):
		_set_look(by_tier[tier])
	var pairs: Array = []
	var mains: Array = HeroColors.MAIN.get(job, [])
	var tiers: Array = HeroColors.TIER.get(job, [])
	if _is_h_swordsman():
		mains = HSwordsmanColors.MAIN
		tiers = HSwordsmanColors.TIER
	if main >= 0 and main < mains.size():
		pairs.append_array(mains[main])
	if tier >= 0 and tier < tiers.size():
		pairs.append_array(tiers[tier])
	_look.recolor(pairs)
	_sync()


## ART-018. The sprites of its job as `h_swordsman` says now. The scene calls it on every hero in the map when
## [F10] turns the trial; a hero of another job is left as it is.
func restyle() -> void:
	if _look == null or job != "剣士":
		return
	_set_look(_job_look())
	if _main >= 0 or _tier >= 0:
		wear(_main, _tier)
	else:
		_sync()


func _job_look() -> PackedScene:
	return H_SWORDSMAN if job == "剣士" and h_swordsman else LOOKS[job]


func _is_h_swordsman() -> bool:
	return job == "剣士" and h_swordsman


## Comes in on open cell `at` as hero number `k` of Eco.HERO_KINDS.
func setup(g: RefCounted, id: int, at: Vector2i, k: int) -> void:
	grid = g
	uid = id
	kind = k
	var spec: Dictionary = Eco.HERO_KINDS[k]
	hp = spec.hp
	hp_max = spec.hp
	atk = spec.atk
	def = spec.def
	nutrient = spec.nutrient
	job = spec.get("job", "")
	magic = spec.get("magic", false)
	if k < Eco.HERO_SPIRIT.size():
		var own_spirit: Dictionary = Eco.HERO_SPIRIT[k]
		mp = own_spirit.mp
		mp_max = own_spirit.mp
		morale = own_spirit.morale
		morale_plus = own_spirit.plus
		skills = (own_spirit.skills as Dictionary).duplicate()
	if spec.has("order"):
		var own: Array[Vector2i] = []
		for ch: String in spec.order:
			own.append(STEP[ch])
		order = own
	_rng.seed = 7919 * id + 17
	cell = at
	entry = at
	pos = Spec.center(at)
	for y in grid.rows:
		for x in grid.cols:
			if grid.is_open(Vector2i(x, y)):
				known[Vector2i(x, y)] = true
	z_index = 3
	if LOOKS.has(job) and _look == null:
		_set_look(_job_look())
	phase = Phase.ENTER
	_t = 0.0
	_dur = ENTER_SECONDS
	_sync()


## A blow lands on it.
func hurt(damage: int) -> void:
	if not alive:
		return
	if skills_on:
		if safe_turns > 0:
			return                        # just disguised: nothing hurts it
		disguise = 0
	hp -= damage
	hurt_total += damage
	_flash = 1.0
	if hp > 0:
		morale_change(Eco.MORALE_HURT)
		return
	hp = 0
	alive = false
	present = false
	phase = Phase.FALL
	_fade = 0.0
	fell.emit(self)


## ECO-035. A fright: for `seconds` it stays as it is, in the middle of whatever it was doing.
func stun(seconds: float) -> void:
	if alive and present:
		_stun_age = 0.0                   # a second fright while it is in one starts the look over
		stunned = maxf(stunned, seconds)


func advance(delta: float) -> void:
	age += delta
	_clock += delta
	_flash = maxf(_flash - delta * 4.0, 0.0)
	if phase == Phase.FALL or phase == Phase.LEAVE:
		_fade += delta
		if _look == null or phase == Phase.LEAVE:       # a fallen sprite dissolves instead (_sync_look)
			modulate.a = clampf(1.0 - _fade / FADE_SECONDS, 0.0, 1.0)
		if _fade >= FADE_SECONDS and not _gone:
			_gone = true
			gone.emit(self)
		_sync()
		return
	if stunned > 0.0:
		stunned = maxf(stunned - delta, 0.0)
		_stun_age += delta
		_sync()
		return
	var left_t := delta
	var guard := 0
	while left_t > 0.0 and guard < 16 and present:
		guard += 1
		var use := minf(left_t, _dur - _t)
		_t += use
		left_t -= use
		if phase == Phase.HIT and not _landed and _t >= Eco.HERO_HIT_AT:
			_landed = true
			blows += 1
			swung.emit(self, _hit_at)
		if _t >= _dur - 0.00001:
			if phase == Phase.WALK:
				behind = cell
				cell = _next
				pos = Spec.center(cell)
				steps += 1
			_plan()
		else:
			break
	_sync()


## What it does next: hit what is in reach, else take the next step of its search.
func _plan() -> void:
	_t = 0.0
	if as_original:
		_plan_code()
		return
	if not crumb.has(cell):
		crumb[cell] = crumb.size()
	if carrying:
		_plan_carrying()
		return
	# where its search would take it next
	Rules.hero_look(cell, grid, seen)
	var choice: Dictionary = Rules.hero_choice(Rules.hero_counts(cell, grid, seen, known), order)
	var to := cell
	var back := false
	var following := false
	if choice.has("dir"):
		to = cell + choice.dir
		_retreating = false
	elif came.has(cell):
		to = came[cell]
		back = true
	ahead = to
	# something to fight comes first
	if _hits():
		return
	# ECO-030: the overlord, when he is this hero's to take
	var lord: Variant = overlord_at.call(self) if overlord_at.is_valid() else null
	if lord != null:
		if lord == cell:
			carrying = true
			behind = Vector2i(-1, -1)
			grabbed.emit(self)
			_plan_carrying()
			return
		to = lord
		ahead = to
		back = false
		following = false
		lord_steps += 1
	# ECO-029: nothing in reach, but a creature in sight that can hurt it: go after it
	elif chase_at.is_valid():
		var prey: Variant = chase_at.call(self)
		if prey != null and prey != cell:
			to = prey
			ahead = to
			back = false
			following = false
			chase_steps += 1
	if to == cell:
		if must_stay.is_valid() and must_stay.call():
			_start_over()
			return
		present = false
		phase = Phase.LEAVE
		_fade = 0.0
		left.emit(self)
		return
	if back:
		back_steps += 1
		_retreating = true
	elif to != entry and not came.has(to):
		came[to] = cell
	if following:
		follow_steps += 1
	dir = to - cell
	_next = to
	phase = Phase.WALK
	_dur = step_seconds


## Something in reach to hit: it starts a blow. False with nothing.
func _hits() -> bool:
	if not target_at.is_valid():
		return false
	if skills_on:
		if disguise > 0 or bomb_turns > 0:
			return false                  # disguised, or walking away from its barrel
		if magic and bolt_at.is_valid():
			var line: Variant = bolt_at.call(self)
			if line != null:
				dir = line
				_hit_at = cell + dir
				_landed = false
				phase = Phase.HIT
				_dur = hit_seconds
				return true
	var at: Variant = target_at.call(self)
	if at == null:
		return false
	_hit_at = at
	if _hit_at != cell:
		dir = _hit_at - cell
	_landed = false
	phase = Phase.HIT
	_dur = hit_seconds
	return true


## ECO-030. With the overlord: hit what is right beside it, else one step back along its
## trail; where the trail began it is out of the map with him.
func _plan_carrying() -> void:
	var to := Rules.hero_back_under(cell, grid, crumb, step_no, order) if as_original else Rules.hero_back(cell, grid, crumb)
	ahead = to
	if _hits():
		return
	if to == cell:
		present = false
		phase = Phase.LEAVE
		_fade = 0.0
		took.emit(self)
		return
	if as_original:
		_step_back(to)
		return
	back_steps += 1
	dir = to - cell
	_next = to
	phase = Phase.WALK
	_dur = step_seconds


# ------------------------------------------------------------------ the original's walking (ECO-031)

## What it does next on the original's rules, in the order of the second game's thinking
## function: (hit what is in reach - the trial's own place for it), the overlord (not during
## a chase, nor with the way of one still to walk back), idling, going after a creature, back
## along the chase, searching, following, stepping back.
func _plan_code() -> void:
	if crumb.is_empty():
		crumb[cell] = 0                   # where it came in
		step_no = 0
	if skills_on:
		_turn()
	if carrying:
		_plan_carrying()
		return
	var back_to := Rules.hero_back_under(cell, grid, crumb, step_no, order)
	var choice: Dictionary = Rules.hero_choice(Rules.hero_counts(cell, grid, seen, known), order)
	ahead = cell + choice.dir if choice.has("dir") else back_to
	# ECO-032: a skill comes before a blow and takes the turn
	if skills_on and skill_at.is_valid():
		var cast: String = skill_at.call(self)
		if cast != "":
			last_skill = cast
			phase = Phase.CAST
			_dur = hit_seconds
			return
	if _hits():
		return
	# The overlord, when he is this hero's to take. Not while it stands at the entrance. Not
	# while it is after a creature, nor with the way of a chase still to walk back (ECO-038,
	# as the original: its state 3 is left out of this branch, and what is left of a chase
	# comes first). So every step towards him starts from a cell of its trail, and carrying
	# him back along the trail ends where it came in. (Before, it dropped the chase where it
	# stood and numbered its trail on from there: the trail had a gap, and at the gap it was
	# "out with him".)
	if mode != Mode.ENTRANCE and mode != Mode.CHASE and _chase_path.size() <= 1 and overlord_at.is_valid():
		var lord: Variant = overlord_at.call(self)
		if lord != null:
			if lord == cell:
				carrying = true
				disguise = 0
				behind = Vector2i(-1, -1)
				grabbed.emit(self)
				_plan_carrying()
				return
			lord_steps += 1
			_step_on(lord)
			return
	if mode == Mode.IDLE:
		_plan_idle()
		return
	# a creature in sight that can hurt it: go after it, remembering the way
	var prey: Variant = chase_at.call(self) if chase_at.is_valid() else null
	if prey != null and prey != cell:
		if mode != Mode.CHASE:
			_mode_before = mode
			mode = Mode.CHASE
			_chase_path = [cell]
		var i := _chase_path.find(prey)
		if i >= 0:
			_chase_path.resize(i + 1)     # it has come round to a cell of this chase: the loop is dropped
		else:
			_chase_path.append(prey)
		chase_steps += 1
		_walk(prey)
		return
	if mode == Mode.CHASE:
		if _chase_back():
			return
	# searching
	Rules.hero_look(cell, grid, seen)
	choice = Rules.hero_choice(Rules.hero_counts(cell, grid, seen, known), order)
	if choice.has("dir"):
		mode = Mode.SEARCH
		_step_on(cell + choice.dir)
		return
	if mode != Mode.FOLLOW:
		if _follows():
			return
		if back_to != cell:
			if mode != Mode.BACK and mode != Mode.LOOK and step_no >= Eco.HERO_LOOK_FROM and _rng.randi() % 100 < Eco.HERO_LOOK_PERCENT:
				mode = Mode.LOOK
				looks += 1
				phase = Phase.IDLE
				_dur = Eco.HERO_LOOK_SECONDS
				return
			mode = Mode.BACK
			_step_back(back_to)
			return
	# it was following, or there is nowhere to step back to
	if _follows():
		return
	mode = Mode.IDLE
	_plan_idle()


## Idling: back along what is left of a chase, then back along its trail to where it came in,
## and nothing else. There it stands a while when the overlord is on the map, else walks out.
func _plan_idle() -> void:
	if _chase_back():
		mode = Mode.IDLE
		return
	var to := Rules.hero_back_under(cell, grid, crumb, step_no, order)
	if to != cell:
		_step_back(to)
		return
	if must_stay.is_valid() and must_stay.call():
		mode = Mode.ENTRANCE
		idles += 1
		phase = Phase.IDLE
		_dur = Eco.HERO_IDLE_SECONDS
		return
	present = false
	phase = Phase.LEAVE
	_fade = 0.0
	left.emit(self)


## One step back along the way of the chase it was on. False when there is none left (and
## the chase is over: it is about what it was before).
func _chase_back() -> bool:
	if _chase_path.size() > 1:
		_chase_path.pop_back()
		var to: Vector2i = _chase_path.back()
		if absi(to.x - cell.x) + absi(to.y - cell.y) == 1 and grid.is_open(to):
			if _chase_path.size() == 1:
				_chase_path.clear()
				mode = _mode_before
			return_steps += 1
			_walk(to)
			return true
	_chase_path.clear()
	if mode == Mode.CHASE:
		mode = _mode_before
	return false


## Another hero to follow: it takes the step. False with none.
func _follows() -> bool:
	if not follow_at.is_valid():
		return false
	var lead: Variant = follow_at.call(self)
	if lead == null:
		return false
	mode = Mode.FOLLOW
	follow_steps += 1
	_step_on(lead)
	return true


## A step forward onto `to`: a cell of its trail gives its number to the step, new ground
## gets the next number.
func _step_on(to: Vector2i) -> void:
	if crumb.has(to):
		step_no = crumb[to]
	else:
		step_no += 1
		crumb[to] = Rules.hero_crumb_number(to, crumb, step_no)
	_walk(to)


## A step back onto `to`: the number goes off the cell it leaves.
func _step_back(to: Vector2i) -> void:
	crumb.erase(cell)
	step_no = crumb.get(to, 0)
	back_steps += 1
	_walk(to)


func _walk(to: Vector2i) -> void:
	dir = to - cell
	_next = to
	phase = Phase.WALK
	_dur = step_seconds
	morale_change(Eco.MORALE_STEP)


# ------------------------------------------------------------------ fighting spirit and skills (ECO-032)

## A turn begins: everything that counts down in turns goes down one. The barrel's fuse
## running out tells the scene.
func _turn() -> void:
	turns += 1
	for k: String in cool:
		if cool[k] > 0:
			cool[k] -= 1
	for i in boost.size():
		if boost[i] > 0:
			boost[i] -= 1
	if safe_turns > 0:
		safe_turns -= 1
	if bomb_rest > 0:
		bomb_rest -= 1
	if bomb_turns > 0:
		bomb_turns -= 1
		if bomb_turns == 0:
			fuse_out.emit(self)


## Its spirit changes by `n` and its own bonus. Nothing without skills.
func morale_change(n: int) -> void:
	if skills_on:
		morale = Rules.morale_after(morale, n, morale_plus)


## Layers of the attack boost on it now.
func boost_layers() -> int:
	var n := 0
	for left in boost:
		n += 1 if left > 0 else 0
	return n


## One more layer of the boost. False when all of them are on.
func add_boost() -> bool:
	for i in boost.size():
		if boost[i] == 0:
			boost[i] = Eco.BOOST_TURNS
			return true
	return false


## What its blow strikes with: its attack, doubled for each layer of the boost.
func blow_power(extra := 0) -> int:
	return Rules.boosted(atk + extra, boost_layers()) if skills_on else atk + extra


## It has used skill `skill_name`: the spirit and MP it costs go, its cooldown is set.
func used(skill_name: String) -> void:
	var row: Dictionary = Eco.SKILLS[skill_name][int(skills[skill_name]) - 1]
	morale_change(-int(row.cost))
	mp = maxi(mp - int(row.mp), 0)
	cool[skill_name] = int(row.cool)
	casts[skill_name] = int(casts.get(skill_name, 0)) + 1


## HP back, `points` of it (parts of a point are kept until they make one).
func heal(points: float) -> void:
	if not alive:
		return
	_heal_carry += points
	var whole := int(_heal_carry)
	_heal_carry -= whole
	hp = mini(hp + whole, hp_max)


## ECO-031. The whole party is back at the entrance: it searches again from nothing, after
## `wait` seconds. (The scene has wiped the party's map.)
func search_again(wait: float) -> void:
	crumb.clear()
	crumb[cell] = 0
	step_no = 0
	came.clear()
	_chase_path.clear()
	known.clear()
	for y in grid.rows:
		for x in grid.cols:
			if grid.is_open(Vector2i(x, y)):
				known[Vector2i(x, y)] = true
	mode = Mode.SEARCH
	_t = 0.0
	phase = Phase.IDLE
	_dur = maxf(wait, 0.05)


## ECO-030. Back where it came in, nothing new, and the overlord still somewhere: it stands
## a while and then searches again from nothing, on a map of its own.
func _start_over() -> void:
	idles += 1
	seen = {}
	came.clear()
	crumb.clear()
	crumb[cell] = 0
	known.clear()
	for y in grid.rows:
		for x in grid.cols:
			if grid.is_open(Vector2i(x, y)):
				known[Vector2i(x, y)] = true
	_retreating = false
	phase = Phase.IDLE
	_dur = Eco.HERO_IDLE_SECONDS


## ECO-030. The hero carrying the overlord has fallen. On the old rules it looks again
## whatever it was doing; on the original's (ECO-031) it idles: back to the entrance.
func rouse() -> void:
	_retreating = false
	if as_original and not carrying:
		mode = Mode.IDLE


# ------------------------------------------------------------------ look

## The clip it shows while it uses skill `skill_name`: its own clip for setting that thing down, or `cast`.
func _cast_clip(skill_name: String) -> StringName:
	if _look != null and PLACE_CLIPS.has(skill_name) and _look.has_clip(PLACE_CLIPS[skill_name]):
		return PLACE_CLIPS[skill_name]
	return &"cast"


## ECO-033. Seconds from the start of using skill `skill_name` until the thing it sets down stands on the floor
## (the clip's `place` event, at the pace the clip is shown at); 0 for a look without such a clip.
func place_delay(skill_name: String) -> float:
	var clip := _cast_clip(skill_name)
	if clip == &"cast":
		return 0.0
	var at: float = _look.event_seconds(clip, &"place")
	if at <= 0.0:
		return 0.0
	return at / maxf(_look.clip_seconds(clip) / maxf(hit_seconds, 0.05), 1.0)


func _sync() -> void:
	if phase == Phase.WALK:
		pos = Spec.center(cell).lerp(Spec.center(_next), clampf(_t / _dur, 0.0, 1.0))
	position = pos * Spec.CELL_PX
	_sync_look()
	queue_redraw()


## ART-009. Poses the sprites from the phase it is in and the time into it.
func _sync_look() -> void:
	if _look == null:
		return
	var k := clampf(_t / _dur, 0.0, 1.0) if _dur > 0.0 else 1.0
	_look.lift = 18.0 * (1.0 - k) if phase == Phase.ENTER else 0.0      # drops in from above
	_look.flash = _flash * 0.8
	_look.modulate = Color(0.72, 1.0, 0.70) if disguise > 0 else Color.WHITE   # ECO-032: disguised (placeholder)
	if stunned > 0.0:
		# ECO-035: it jumps with the fright and then stands there, stars over its head (_draw_stun)
		_look.lift += STUN_HOP_PX * sin(PI * clampf(_stun_age / STUN_POP_SECONDS, 0.0, 1.0))
		_look.pose(&"idle", _clock)
		return
	match phase:
		Phase.WALK:
			_look.face(dir)
			_look.pose(&"walk", (steps + k) * WALK_CYCLES_PER_CELL * _look.clip_seconds(&"walk"))
		Phase.HIT:
			var to := _hit_at - cell
			_look.face(to if to != Vector2i.ZERO else dir)
			# a blow at the cell below or above has its own clip (seen from the front, a stab down past
			# the feet; from behind, a sweep up over the head), so it shows which cell it reaches into
			var clip := &"attack"
			if to.x == 0 and to.y > 0 and _look.has_clip(&"attack_down"):
				clip = &"attack_down"
			elif to.x == 0 and to.y < 0 and _look.has_clip(&"attack_up"):
				clip = &"attack_up"
			# the clip's own "hit" frame falls on the moment the blow lands; what is left of the
			# clip after it is hurried when the blow is shorter than the clip
			var at: float = _look.event_seconds(clip, &"hit")
			var into := _t
			if at >= 0.0:
				if _t < Eco.HERO_HIT_AT:
					into = maxf(_t - Eco.HERO_HIT_AT + at, 0.0)
				else:
					var rest := maxf(_dur - Eco.HERO_HIT_AT, 0.05)
					into = at + (_t - Eco.HERO_HIT_AT) * maxf((_look.clip_seconds(clip) - at) / rest, 1.0)
			_look.pose(clip, into)
		Phase.CAST:
			_look.face(dir)
			var cast_clip := _cast_clip(last_skill)
			_look.pose(cast_clip, _t * maxf(_look.clip_seconds(cast_clip) / maxf(_dur, 0.05), 1.0))
		Phase.FALL:
			_look.pose(&"down", _fade)
			_look.dissolve = (_fade - FALL_DISSOLVE_FROM) / (FADE_SECONDS - FALL_DISSOLVE_FROM)
		_:
			_look.face(dir)
			_look.pose(&"idle", _clock)


func _draw() -> void:
	var rise := 0.0
	if phase == Phase.ENTER:
		rise = -18.0 * (1.0 - clampf(_t / _dur, 0.0, 1.0))      # drops in from above
	if _look != null:
		if phase != Phase.FALL:
			_draw_marks(rise, Vector2(0, rise))
		return
	var bob := 2.0 * absf(sin(_clock * 8.0)) if phase == Phase.WALK else 0.0
	var side := -1.0 if dir.x < 0 else 1.0
	var tunic: Color = (TUNIC.get(job, Color("d9a13b")) as Color).lerp(Color.WHITE, _flash * 0.8)
	if disguise > 0:
		tunic = Color("6f8f6a").lerp(Color.WHITE, _flash * 0.8)     # ECO-032: disguised (placeholder)
	var o := Vector2(0, rise - bob)
	draw_rect(Rect2(o + Vector2(-7, 10), Vector2(5, 12)), C_DARK)
	draw_rect(Rect2(o + Vector2(2, 10), Vector2(5, 12)), C_DARK)
	draw_rect(Rect2(o + Vector2(-10, -8), Vector2(20, 20)), C_DARK)
	draw_rect(Rect2(o + Vector2(-8, -6), Vector2(16, 16)), tunic)
	draw_circle(o + Vector2(0, -16), 9.0, C_DARK)
	draw_circle(o + Vector2(0, -16), 7.5, C_SKIN)
	draw_rect(Rect2(o + Vector2(-9, -26), Vector2(18, 7)), C_DARK)
	draw_rect(Rect2(o + Vector2(-8, -25), Vector2(16, 5)), tunic.darkened(0.3))
	draw_circle(o + Vector2(3.0 * side, -15), 1.4, C_DARK)
	# the sword: held up at rest, thrown at the cell it hits
	var hand := o + Vector2(11.0 * side, 2)
	var aim := Vector2(0.55 * side, -0.83)
	var length := 20.0
	if phase == Phase.HIT:
		var swing := clampf(_t / Eco.HERO_HIT_AT, 0.0, 1.0) if _t < Eco.HERO_HIT_AT else maxf(1.0 - (_t - Eco.HERO_HIT_AT) / 0.3, 0.0)
		var to := Vector2(_hit_at - cell)
		if to == Vector2.ZERO:
			to = Vector2(side, 0.6)
		aim = aim.lerp(to.normalized(), swing).normalized()
		length = 20.0 + 14.0 * swing
	draw_line(hand, hand + aim * length, C_STEEL_DARK, 6.0)
	draw_line(hand, hand + aim * length, C_STEEL, 3.0)
	_draw_marks(rise, o)


## The marks over its head; `o` is where the body is drawn from. HP is not shown here (user,
## 2026-12-08: no HP hung over a character's head); the debug overlay of the scene lists it.
func _draw_marks(rise: float, o: Vector2) -> void:
	var w := 36.0
	if stunned > 0.0:
		_draw_stun(o)
	if skills_on:
		# ECO-032 (placeholders): a bar for fighting spirit, a pip for each layer of the
		# boost, a ring while disguised, a spark while it uses a skill
		draw_rect(Rect2(Vector2(-w * 0.5, -32.0 + rise), Vector2(w, 4)), Color(0, 0, 0, 0.65))
		draw_rect(Rect2(Vector2(-w * 0.5 + 1.0, -31.0 + rise), Vector2((w - 2.0) * morale / float(Eco.MORALE_CAP), 2)), Color("f2c14e"))
		for i in boost_layers():
			draw_rect(Rect2(Vector2(-w * 0.5 + 6.0 * i, -42.0 + rise), Vector2(4, 4)), Color("ff8a3d"))
		if disguise > 0:
			draw_arc(o + Vector2(0, -2), 21.0, 0.0, TAU, 24, Color(0.55, 0.8, 0.5, 0.8), 2.0)
		if phase == Phase.CAST:
			var glow := 1.0 - clampf(_t / _dur, 0.0, 1.0)
			draw_circle(o + Vector2(0, -34), 4.0 + 5.0 * glow, Color(1.0, 0.92, 0.5, 0.35 + 0.5 * glow))


## ECO-035. Frightened (drawn in code). First it jumps: short lines fly out round its head and a
## "!" stands over it. Then three stars go round over its head, those at the back smaller and
## dimmer, until the fright is over, when they go out. `o` is where the body is drawn from.
func _draw_stun(o: Vector2) -> void:
	var pop := clampf(_stun_age / STUN_POP_SECONDS, 0.0, 1.0)
	var hop := Vector2(0, -STUN_HOP_PX * sin(PI * pop))
	if pop < 1.0:
		var head := o + hop + Vector2(0, STUN_HEAD_Y)
		var fade := 1.0 - pop
		for i in 7:
			var a := PI + PI * (i + 0.5) / 7.0             # the upper half round its head
			var way := Vector2(cos(a), sin(a))
			var from := 15.0 + 12.0 * pop
			var reach := 7.0 if i % 2 == 0 else 4.0
			draw_line(head + way * from, head + way * (from + reach), Color(C_STUN_DARK, C_STUN_DARK.a * fade), 4.0)
			draw_line(head + way * from, head + way * (from + reach), Color(C_STUN, fade), 2.0)
	# the "!": it shoots up large and settles, and is gone as the stars come
	var bang := clampf(_stun_age / (STUN_POP_SECONDS * 1.6), 0.0, 1.0)
	if bang < 1.0:
		var size := 1.0 + 0.6 * (1.0 - clampf(_stun_age / (STUN_POP_SECONDS * 0.5), 0.0, 1.0))
		var see := clampf((1.0 - bang) * 4.0, 0.0, 1.0)
		var at := o + hop + Vector2(0, STUN_RING_Y - 4.0)
		draw_rect(Rect2(at + Vector2(-3.0, -9.0) * size, Vector2(6.0, 11.0) * size), Color(C_STUN_DARK, C_STUN_DARK.a * see))
		draw_rect(Rect2(at + Vector2(-3.0, 4.0) * size, Vector2(6.0, 6.0) * size), Color(C_STUN_DARK, C_STUN_DARK.a * see))
		draw_rect(Rect2(at + Vector2(-1.5, -7.5) * size, Vector2(3.0, 8.0) * size), Color(C_STUN, see))
		draw_rect(Rect2(at + Vector2(-1.5, 5.5) * size, Vector2(3.0, 3.0) * size), Color(C_STUN, see))
	# the stars
	var grow := clampf((_stun_age - STUN_POP_SECONDS) / 0.2, 0.0, 1.0) * clampf(stunned / STUN_END_SECONDS, 0.0, 1.0)
	if grow <= 0.0:
		return
	var mid := o + Vector2(0, STUN_RING_Y)
	var turn := _stun_age * 5.5
	for back in [true, false]:                             # the far side first, so the near ones lie over it
		for i in 3:
			var a := turn + TAU * i / 3.0
			var near := sin(a)                               # 1: nearest to the eye, and lowest
			if (near < 0.0) != back:
				continue
			var at := mid + Vector2(cos(a) * 16.0, near * 5.0)
			var r := 5.0 * (0.8 + 0.2 * near) * grow
			_draw_star(at, r + 1.6, _stun_age * 3.0 + i, C_STUN_DARK)
			_draw_star(at, r, _stun_age * 3.0 + i, C_STUN.darkened(0.25 * (0.5 - 0.5 * near)))


## A star of four points, `r` pixels from its middle to a point, turned by `turn`.
func _draw_star(at: Vector2, r: float, turn: float, color: Color) -> void:
	if r < 1.0:
		return
	var pts := PackedVector2Array()
	for i in 8:
		var a := turn + TAU * i / 8.0
		pts.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.42))
	draw_colored_polygon(pts, color)
