extends Node2D
## Ecology test (tasks ECO-001, ECO-002): dig nutrient soil, mosses hatch, wander by rule,
## carry nutrient between soil blocks, weaken, bud, bloom and release a new brood.
## ECO-006: richer soil (10..16) hatches an ant unit that eats mosses, buds and flowers.
## ECO-007: a mature ant unit settles and plants a nest; workers bring nutrient home, the
## store raises a mother and more workers, and what the nest cannot hold seeps into the soil.
## ECO-010: hungry workers eat from the store; what they eat passes into the soil.
## ECO-014: soil richer than that (17 or more) hatches the tier-three creature (stage one:
## no breeding). It lives in the soil along the tunnels, spreads what it carries into the
## blocks it passes through, and takes ants one at a time from the wall. See burrower.gd.
## ECO-016 (a trial of the second draft of DES-002, built so that the user can watch it): the
## creature digs a den behind the wall it lives in, lays an egg there and feeds it until it
## hatches; digging a block right beside a den opens it and breaks the egg. See den.gd and
## the stage-two numbers in eco_spec.gd.
## ECO-017 (the second trial): the creature no longer keeps to the wall near its den; `K`,
## `--stay-by-den` or Eco.BURROWER_STAYS_BY_DEN give the first trial back.
## ECO-018 (the third trial, the one that runs by default): dens are shared. A creature that
## is ready to lay walks to the nearest empty den or digs one behind its block, lays what it
## has to spare as an egg, and the egg hatches by itself. `J`, `--owned-dens` or
## Eco.BURROWER_SHARED_DENS give the first two trials back.
## ECO-019 (the fourth trial, on top of the third): when an egg hatches the young one breaks
## out of the wall into the tunnel, sits stunned, walks a few cells and goes into a wall; while
## it is out a hungry ant unit that meets it eats it. `H`, `--young-in-soil` or
## Eco.BURROWER_YOUNG_COMES_OUT give the third trial back.
## ECO-024 (a trial of the first draft of DES-004; both parts are switches and both are off by
## default, and with them off a run is what it was before, line for line): digging power - a
## dungeon starts with a sum, every block dug costs 1, at 0 nothing can be dug, and the end of
## a wave of heroes pays some back by what is alive - upgrades are bought before that (ECO-027).
## ECO-025 (the user's corrections): an upgrade is settled when a wave is over - the game
## stands still on a settlement screen that shows each tribe's numbers now and after - and
## what is born afterwards is another species (own numbers, placeholder name and tint); the
## creatures already there do not change. `L`, `U`, --dig-power, --upgrades.
## ECO-037 (a trial; off until a dungeon is started, and until then the scene is what it was): one
## dungeon played wave after wave as the second original game runs one - a digging phase with a
## countdown, the heroes called early by a knock on the entrance, the overlord put down when they
## have come, the fight, the upgrade screen, the settlement with the wave's rank, and after the
## last wave the dungeon's score and rank. F1 .. F3, --dungeon. Generated maps of other sizes
## (the "medium dungeon" among them): Tab, --map-size.
## See eco_spec.gd for the rules and numbers.
##
## Nutrient ledger, checked by the self-test every frame:
##   soil + carried by crawlers and ants (what a nest stores, its mother and the cost of
##   its workers count as carried, and so does what an egg holds) + collected by buds and
##   flowers + floating pool
##   = the amount the map started with.
## ECO-009: reproduction uses nothing up. Every newborn moss carries its share of what the
## flower collected and the remainder returns to the soil, so nutrient only ever moves.
##
## Maps: by default a generated 40 x 24 map (eco_mapgen.gd, task MAP-001); `--map=small`
## loads the fixed 17 x 9 test map the earlier tasks used. ECO-037: Tab or --map-size give the
## generated map in another size (Eco.MAP_SIZES).
##
## Mouse: left click a soil block next to a tunnel to dig it; right drag pans; wheel zooms.
## Keys:  WASD / arrows pan, Space demo digs, R reset, N new generated map, F fast-forward,
##        P pause, G numbers and cells, Z view size (64 / 48 / 83 px per cell / whole map),
##        J whether dens are shared (the third trial, ECO-018) or every creature keeps its own,
##        K with dens of their own: whether a creature stays by its den (ECO-016 / 017),
##        H with shared dens: whether a young one comes out into the tunnel when its egg
##        hatches, where ants can eat it (the fourth trial, ECO-019), or starts in the soil,
##        1 .. 9, 0 and - send in the heroes of a wave of the second original game's first three
##        dungeons, in order: 1-1 1-2 1-3 2-1 2-2 2-3 3-1 3-2 3-3 3-4 3-5 (ECO-023),
##        M who fights whom when a hero is about (ECO-021): everything in reach, only what
##        is in the way, or mosses taking no part,
##        L digging power on / off (ECO-024; turning it on starts from the opening sum),
##        U upgrades on / off; with them on, the upgrade screen comes up when a wave is
##        over: there Q, E, C buy the next species for the mosses, the ants, the tier-three
##        creatures, and Enter or Space settles the wave and goes on,
##        F1, F2, F3 play the first, second, third dungeon of the second original game wave after
##        wave (ECO-037; digging power and upgrades are on in it). In a dungeon: left click the
##        entrance cell to call the heroes before their time (Enter calls, Backspace does not);
##        when they have come, left click an open cell to put the overlord there and Enter to
##        begin the fight; Enter again on the wave's settlement. F4 goes back to free play,
##        Tab the next size of generated map (40 x 24, 60 x 32, 60 x 40, 60 x 44; in free play),
##        V the tier-three creature as a hunter of the soil (ECO-035, a trial: slow in a tunnel,
##        quick in the soil, right out of the wall at a hero, who gets a fright, and soil flying
##        where it breaks through) or as before,
##        X the tier-three creature watching for heroes with its head out (ECO-036, a trial) or not,
##        F5 where a hero looks for a creature to go after (ECO-039): the cells of its job's shape
##        for the way it faces, a cell or two round it, or the whole 15 x 9 block as before,
##        Esc quit. For trying things out (they bring nutrient in from nowhere and raise the
##        ledger's starting total by as much): T puts a tier-three creature holding 30 on the
##        tunnel cell under the mouse, Y an ant unit holding 12.
## CLI (after `--`): --map=small|gen, --map-seed=<n>, --cam=<x>,<y> (cells), --view=<0..3>,
##        --map-size=<cols>x<rows> (ECO-037: the generated map in that size, e.g. 60x44),
##        --dungeon=<1|2|3> (ECO-037: start in that dungeon. A run that is not played by hand
##        does not stop at its screens: the overlord stays where he stands, or goes where
##        --overlord says once the heroes have come, and the run ends with the dungeon's result.
##        With --shots each screen stays up a few frames, is saved as screen_NN.png, and is
##        passed as Enter would pass it),
##        --dungeon-knock=<s> (with --dungeon: a stand-in player knocks on the entrance when a
##        digging phase has run s seconds, and calls the heroes),
##        --demo, --grid, --small, --zoom, --seed=<n>, --selftest, --log,
##        --heroes=<s>:<who>,... (heroes come in at those times: w1 .. w11 is a whole wave of
##        the first original game's story, a plain number one hero of Eco.HERO_KINDS),
##        --hero-traps=<0|1> (ECO-033: the hunters' own traps, see Eco.HERO_TRAPS_ON),
##        --hero-sight=<job|block> (ECO-039: where a hero looks for a creature to go after, see
##        Eco.HERO_SIGHT_BY_JOB; block: the 15 x 9 block as before),
##        --hero-pool=<0|1> (ECO-034: the heroes' skills by job and tier, see Eco.HERO_POOL_ON;
##        0: each hero's own row of the second game's table),
##        --hero-colors=<0|1> (ART-010: every hero in its own main colour with the mark of its tier,
##        see Eco.HERO_COLORS_ON; 0: the job's sheet as it is),
##        --t3-hunter=<0|1> (ECO-035: the tier-three creature as a hunter of the soil, see
##        Eco.BURROWER_HUNTER_ON; 0: as before. The self-test runs with it off),
##        --t3-alert=<0|1> (ECO-036: the tier-three creature watches for heroes, see
##        Eco.BURROWER_ALERT_ON; 0: as before. The self-test runs with it off),
##        --traps=<kind>:<x>:<y>,... (ECO-033, for staging: a level-1 `stakes` or `jaw` trap
##        stands on that cell as soon as it is open; nobody set it),
##        --fight-mode=<0|1|2> (ECO-021, see Eco.HERO_FIGHT_MODE; --moss-ignores-heroes is 2),
##        --dig-power[=<n>] (ECO-024: digging power on, starting with n; default
##        Eco.DIG_POWER_START),
##        --upgrades[=<when>:<tribe>,...] (ECO-024: upgrades on; each entry orders one level
##        for `moss`, `ant` or `t3`, at <when> seconds or, written w<k>, when the k-th wave of
##        the run is over. An order is bought at the first settlement at which it is due and
##        the power is there; until then the stand-in players leave that much power alone.
##        A run that is not played by hand - --quit-after, the self-test - does not stop at a
##        settlement),
##        --owned-dens (the first two den trials: every creature keeps a den of its own),
##        --young-in-soil (the third den trial, ECO-018: a young one starts in the soil),
##        --stay-by-den (with --owned-dens, the first trial, ECO-016: the keeper stays near its den),
##        --quit-after=<s> (run the demo for s seconds of simulation, print the ledger, quit),
##        --soil-stats (with --quit-after: also print how often soil changes look band),
##        --shots=<dir> (run the demo, save stills, quit; optional --shots-from=<s>,
##        --shots-step=<s>, --shots-count=<n>; default one per second for 30 s).
## Measuring (none of these is a rule of the game; all are off by default):
##        --trace=<s>        print where the nutrient is every s seconds of simulation, and a
##                           [mark] line the first time each tier-three event happens,
##        --exp-dig=<s>      experiment: after the demo's own digs, extend a tunnel by one
##                           cell every s seconds, the way a player who keeps digging would,
##        --exp-dig-rich=<s> experiment: after the demo's own digs, every s seconds dig the
##                           richest soil block beside a tunnel that holds 10 or more, the
##                           way a player who harvests the soil the mosses built up would,
##        --exp-dig-any=<s>  experiment: after the demo's own digs, every s seconds dig one
##                           block at random among those beside a tunnel holding 10 or more,
##                           the way a player who digs whatever would hatch something bigger
##                           than a moss would, without choosing,
##        --exp-tend=<s>[,<n>[,<m>]]  experiment: after the demo's own digs, look at the map
##                           every s seconds the way a player who looks after the food chain
##                           would: while there are fewer than n ant units (default 3) for
##                           every tier-three creature, counting the one the next rich block
##                           would add, dig ant soil (10..16) if any is there - but, when m
##                           is given, only while there are m crawling mosses for every ant
##                           unit, counting the new one; with enough ant units, dig the
##                           richest block holding 17 or more; otherwise dig nothing,
##        --exp-no-ants      experiment (control group): soil that would hatch an ant unit
##                           hatches nothing and its nutrient scatters,
##        --exp-put=<kind>,<x>,<y>[,<s>]  put a creature on an open cell s seconds into the
##                           demo (default 1): kind `t3` (holding 30) or `ant` (holding 12);
##                           may be given several times,
##        --warp=<n>         run n simulation steps per drawn frame (for long headless runs),
##        --fast             start with fast-forward on (the F key).

const Spec := preload("res://scripts/burrow/grid_spec.gd")
const Eco := preload("res://scripts/eco/eco_spec.gd")
const Rules := preload("res://scripts/eco/eco_rules.gd")
const Grid := preload("res://scripts/eco/eco_grid.gd")
const MapScript := preload("res://scripts/burrow/burrow_map.gd")
const SoilScript := preload("res://scripts/eco/eco_soil.gd")
const FxScript := preload("res://scripts/eco/eco_fx.gd")
const Moss := preload("res://scripts/eco/moss.gd")
const Plant := preload("res://scripts/eco/plant.gd")
const Ant := preload("res://scripts/eco/ant_unit.gd")
const Nest := preload("res://scripts/eco/ant_nest.gd")
const Burrower := preload("res://scripts/eco/burrower.gd")
const Den := preload("res://scripts/eco/den.gd")
const Hero := preload("res://scripts/eco/hero.gd")
const SelfTest := preload("res://scripts/eco/eco_selftest.gd")
const MapGen := preload("res://scripts/eco/eco_mapgen.gd")
## ECO-033: the traps' own sprites (art_src/specs/characters/trap_stakes, trap_jaw).
const TRAP_SCENES := {
	"stakes": preload("res://assets/spritekiln/trap_stakes/trap_stakes.tscn"),
	"jaw": preload("res://assets/spritekiln/trap_jaw/trap_jaw.tscn"),
}
const TRAP_NAMES := {"stakes": "尖桩", "jaw": "兽夹"}
## ART-009: the torch a hero plants and the keg a hunter sets down, standing on the floor like the traps
## (art_src/specs/characters/torch, barrel). Each plays one loop: its clip and the seconds one turn takes.
const FLOOR_SCENES := {
	"torch": preload("res://assets/spritekiln/torch/torch.tscn"),
	"barrel": preload("res://assets/spritekiln/barrel/barrel.tscn"),
}
const FLOOR_LOOPS := {"torch": [&"burn", 0.6], "barrel": [&"fuse", 0.36]}
const TRAP_FLOOR_Y := 0.43          ## cells below the cell centre: the floor a trap stands on (as the heroes' sprites)
const TRAP_CLIP_SECONDS := {"hit": 0.18, "worn_hit": 0.18, "spring": 0.30}   ## how long a trap's own clips take (their specs)

const VIEW_ZOOM: Array[float] = [1.0, 0.75, 1.3, 0.0]   ## 0: fit the whole map
const VIEW_NAME: Array[String] = ["默认 64 px/格", "小一档 48 px/格", "放大 83 px/格", "全图"]
const PAN_SPEED := 900.0           ## screen pixels per second
const HUD_TOP := 34.0              ## screen pixels covered by the top bar
const HUD_BOTTOM := 104.0          ## ... and by the bottom bar
const FAST := 4.0
const LANE := 0.12                 ## cells; sideways visual shift when two mosses overlap
const BROOD_SPREAD_MAX := 0.44     ## cells; how far a newborn may sit from its cell centre
const C_SOIL_CHIP := Color("7a5a40")

var grid: RefCounted
var rng := RandomNumberGenerator.new()
var mosses: Array[Node2D] = []      ## crawlers, including ones still dissolving after starving
var plants: Array[Node2D] = []      ## buds and flowers, including ones still playing their end
var ants: Array[Node2D] = []        ## ant units, including ones still dissolving after starving
var nests: Array[Node2D] = []       ## ant nests still standing
var burrowers: Array[Node2D] = []   ## tier-three creatures (ECO-014), including ones still fading
var dens: Array[Node2D] = []        ## their dens (ECO-016), kept or empty
var heroes: Array[Node2D] = []      ## ECO-020: heroes in the map, including ones still fading
var fight_mode := Eco.HERO_FIGHT_MODE ## ECO-021: 0 everything in reach (the draft), 1 only what is in the way, 2 mosses take no part; ECO-029: 3 the original's (hit what is in reach, go after what can hurt)
var hero_orig := Eco.HERO_AS_ORIGINAL ## ECO-029: speed, damage, the shared map and half the nutrient as the original's code has them (`O`, --hero-rules=wiki|code)
var _skill_layer: Node2D            ## ECO-032
var _party_seen := {}               ## ECO-029: wave of this run -> the map its heroes share (cell -> true)
var lord_cell := Vector2i(-1, -1)   ## ECO-030: the cell the overlord is on; (-1, -1) with none placed (`B`, --overlord=x,y)
var lord_home := Vector2i(-1, -1)   ## ECO-030: where the player put him; a reset takes him back there
var lord_carrier: Node2D = null     ## ECO-030: the hero carrying him off
var lord_finder: Node2D = null      ## ECO-030: the hero that saw him first; only that one goes for him
var lost := false                   ## ECO-030: a hero has carried the overlord out, this run is over
var hero_skills := Eco.HERO_SKILLS_ON ## ECO-032: heroes on the original's rules have fighting spirit, MP and skills (`I`, --hero-skills=0|1); for heroes that come in from then on
var torches: Array[Vector2i] = []   ## ECO-032: cells with a torch a hero planted
var fires: Array = []               ## ECO-032: volcano fires burning: {cell, dir, steps, magic, owner, age, hits, spread, lit}
var whirls: Array = []              ## ECO-032: tornado whirls on their way: {w (Rules.tornado_new), magic, owner, wait}
var bolts: Array = []               ## ECO-032: wizards' bolts flying: {cell, dir, magic, owner, wait, fresh}
var barrels: Array = []             ## ECO-032: barrels set down: {cell, owner, phys, magic}
var skill_counts := {}              ## ECO-032: skill name -> times used in this run
var hero_traps := Eco.HERO_TRAPS_ON ## ECO-033: the hunters set their own traps (--hero-traps=0|1)
var hero_sight_job := Eco.HERO_SIGHT_BY_JOB ## ECO-039: a hero on the original's rules looks for a creature to go after only on the cells of its job's shape for the way it faces (F5, --hero-sight=job|block); at once, for every hero
var hero_colors := Eco.HERO_COLORS_ON   ## ART-010: every hero in its own main colour, with the mark of its tier (--hero-colors=0|1); for heroes that come in after
var alert := Eco.BURROWER_ALERT_ON    ## ECO-036: the tier-three creature watches for heroes with its head out (`X`, --t3-alert=0|1)
var hunter := Eco.BURROWER_HUNTER_ON  ## ECO-035: the tier-three creature as a hunter of the soil, and the soil flying where it breaks through (`V`, --t3-hunter=0|1)
var hero_pool := Eco.HERO_POOL_ON   ## ECO-034: a hero's skills come from its job and tier (--hero-pool=0|1); for heroes that come in after
## ECO-033: traps standing in the map: {kind, cell, owner, phys, left, hold, caught, hold_left, inside, node, clip, t, shown_at, fade}
var traps: Array = []
var trap_held := {}                 ## ECO-033: instance id of a creature a jaw trap holds -> true; the scene does not advance it
var trap_counts := {}               ## ECO-033: set / hits / caught / slain / pulled / used_up in this run
var _trap_layer: Node2D
var _torch_nodes := {}              ## cell -> the torch's sprite
var _barrel_nodes: Array = []       ## [the barrel's record, its sprite]
var _trap_front: Node2D              ## a jaw trap that has shut is drawn here, over what it holds
var _trap_plan: Array = []          ## --traps: [kind, cell]
var _trap_pending: Array = []       ## those of the plan not yet standing
var _lord: Node2D                   ## his placeholder look
var _lord_want := Vector2i(-1, -1)  ## --overlord=x,y: he is put there as soon as that cell is open and no hero is in
var _lose_panel: ColorRect
var hero_brought := 0               ## nutrient fallen heroes left in the soil; it came from outside the map
var hero_damage := {}               ## what hurt the heroes: source -> points
# ECO-024: digging power and upgrades (a trial; see eco_spec.gd). Both are off by default.
var dig_power_on := Eco.DIG_POWER_ON:
	set(v):
		dig_power_on = v
		_refresh_view_label()
var dig_power_start := Eco.DIG_POWER_START
var dig_power := Eco.DIG_POWER_START   ## what is left
var upgrades_on := Eco.UPGRADES_ON:
	set(v):
		upgrades_on = v
		_refresh_view_label()
var settling := 0                   ## ECO-025: the wave whose settlement is open (upgrades can be bought), or 0. While it is up on screen the simulation stands still.
var _settle_info := {}              ## the settlement in hand: wave, by (army by tribe), army, start (army when the wave began), bonus (the army part), seconds (the wave took), time (the time part), left (digging power when the wave ended), spent (on upgrades out of it), kept (what was left after them), next (kept "x 1.2" + bonus + time, once settled; -1 before)
var _army_start := 0                ## ECO-026: the army when the wave now running began
var _wave_began := 0.0              ## ECO-028: sim_time when the wave now running began (the start of the run, or the last settlement)
var _settle_panel: ColorRect
var _settle_label: Label
var tribe_level := {"moss": 1, "ant": 1, "t3": 1}
const DIG_STATS := {"dug": 0, "refused": 0, "earned": 0, "waves_over": 0, "upgrades": 0, "spent_on_upgrades": 0, "born_moss": 0, "born_ant": 0, "born_t3": 0}
var dig_stats := DIG_STATS.duplicate() ## kept apart from `counts`, whose printout must not change while the switches are off; born_* = creatures born above level one
var upgrade_log: Array = []         ## [seconds, tribe, new level, power left]
var _waves := {}                    ## wave number of this run -> heroes of it still to come in or in the map
var _wave_seq := 0
var _upgrade_plan: Array = []       ## --upgrades: [when, tribe]; when < 0 is minus the wave whose end it waits for
var _upgrade_pending: Array = []    ## the entries of the plan whose moment has not come yet
var _upgrade_due: Array[String] = [] ## tribes ordered and not bought yet, in order
var _demo_hold := 0.0               ## seconds the demo's digs have been put off for want of digging power
var breeding := Eco.BURROWER_BREEDS ## false: no dens and no eggs (stage one)
## true: a creature with a den stays near it (the first trial, ECO-016); false: it roams and
## only walks home to lay or to feed its egg (the second, ECO-017).
var stay_by_den := Eco.BURROWER_STAYS_BY_DEN:
	set(v):
		stay_by_den = v
		for b in burrowers:
			b.stays_by_den = v
		_refresh_view_label()
## true: dens are shared and eggs hatch by themselves (the third trial, ECO-018); false: every
## creature keeps a den of its own and feeds its egg (the first two).
var shared_dens := Eco.BURROWER_SHARED_DENS:
	set(v):
		if v == shared_dens:
			return
		shared_dens = v
		_convert_dens()
		for b in burrowers:
			b.shared_dens = v
		_refresh_view_label()
var _marked := {}                   ## --trace: the firsts already printed
## true: a young one comes out of the wall when its egg hatches and ants can eat it there (the
## fourth trial, ECO-019); false: it starts in the soil at the den's door (the third).
var young_out := Eco.BURROWER_YOUNG_COMES_OUT:
	set(v):
		young_out = v
		_refresh_view_label()
var ants_eat_young := Eco.ANT_EATS_YOUNG   ## measuring only: false = the ants leave a young one alone
var counts :={"born_dug": 0, "born_brood": 0, "buds": 0, "blooms": 0, "broods": 0, "starved": 0, "withered": 0,
	"born_ant": 0, "eaten_moss": 0, "eaten_bud": 0, "eaten_flower": 0, "ant_lost": 0, "ant_starved": 0,
	"nests": 0, "nest_died": 0, "joined": 0, "born_worker": 0, "mothers": 0, "mother_died": 0, "hauled": 0, "seeped": 0, "fed": 0, "gathered": 0, "refilled": 0, "spilled": 0,
	"born_burrower": 0, "burrower_died": 0, "burrower_bites": 0, "ant_eaten": 0, "spread": 0, "dug_out": 0,
	"den_dug": 0, "den_taken": 0, "den_left": 0, "den_breached": 0, "egg_laid": 0, "egg_fed": 0, "egg_hatched": 0, "egg_broken": 0, "egg_lost": 0,
	"young_out": 0, "young_safe": 0, "eaten_young": 0,
	"hero_in": 0, "hero_fell": 0, "hero_left": 0, "slain_moss": 0, "slain_ant_units": 0, "slain_ants": 0, "slain_t3": 0, "t3_strikes": 0}
var sim_time := 0.0
var initial_total := 0
var show_grid := false
var paused := false
var fast := false
var view := 0
var demo_on := false
var seed_value := 20261117         ## randomness of the simulation (movement, release targets)
var map_kind := "gen"              ## "gen" or "small"
var map_seed := Eco.GEN_SEED
var map_info: Dictionary = {}      ## generator output for "gen" maps (clusters, level-2 seeds)
var map_size := Vector2i(Eco.GEN_COLS, Eco.GEN_ROWS)   ## ECO-037: the generated map's size, rock border and all (Tab, --map-size)
var map_entrance_col := Eco.GEN_ENTRANCE_COL          ## ... and the column its entrance shaft comes down: the middle one
# ECO-037: one dungeon played wave after wave (a trial; the rules are in eco_spec.gd).
enum { DG_OFF, DG_DIG, DG_KNOCK, DG_PLACE, DG_FIGHT, DG_SETTLED, DG_RESULT }
var dungeon := -1                   ## the dungeon being played (index into Eco.DUNGEONS), or -1: free play, the scene as it was
var dungeon_wave := 0               ## its wave in hand, from 1
var dungeon_phase := DG_OFF         ## digging; the knock's question; the overlord being put down; the fight; a wave's settlement on screen; the dungeon's result on screen. During the second, third, fifth and sixth the simulation stands still.
var dungeon_left := 0.0             ## DG_DIG: seconds until the heroes come
var dungeon_ranks: Array[int] = []  ## the rank (0 .. 4) of every wave settled so far; a wave lost is a 0
var dungeon_seconds := 0            ## what the waves settled so far took, added up
var dungeon_result := {}            ## once it is over: lost, waves, dug, born, died, seconds, army, by, power, score, ranks, rank
var _dungeon_dig_seconds := 0.0     ## how long the digging phase of the wave in hand has lasted
var _dungeon_warned := false        ## the notice that the heroes are near has been given for this wave
var _dungeon_called := false        ## the heroes of the wave in hand came because the player knocked
var _dungeon_last := {}             ## the settlement on screen: wave, info (as _settle_info), rank, lost, low, high
var _knock_lock := 0.0              ## real seconds until the knock can be tried again
var _dungeon_saved := {}            ## what free play had when the dungeon was started; F4 puts it back
var _dungeon_want := -1             ## --dungeon
var _dungeon_knock_at := -1.0       ## --dungeon-knock
var _dungeon_panel: ColorRect       ## the dungeon's screens: plain panels for now (no art yet)
var _dungeon_label: Label
var _dungeon_clock: Label           ## under the top bar: the countdown
var _screen_frames := 0             ## --shots: drawn frames the screen now up has been up
var _screen_shots := 0

var map: Node2D
var soil: Node2D
var fx: Node2D

var _world: Node2D
var _units: Node2D
var _plants: Node2D
var _nests: Node2D
var _dens: Node2D                  ## dens: drawn on the soil, under everything that moves
var _deep: Node2D                  ## tier-three creatures: drawn over the units, so a head out of the wall shows
var _heroes: Node2D                ## heroes: over all of them
var _debug: Node2D
var _camera: Camera2D
var _stats: Label
var _notice: Label
var _view_label: Label
var _title: Label                  ## the top line: the scene's title, or digging power and levels while ECO-024's trial is on
var _notice_t := 0.0
var _demo_i := 0
var _demo_steps: Array = []        ## [seconds, cell]
var _drag := false
var _cam_cells := Vector2(-1, -1)
var _next_uid := 1
var _shots_dir := ""
var _shot_n := 0
var _shot_step := 1.0
var _shot_from := 0.0
var _shot_count := 31
var _selftest := false
var _log := false
var _quit_after := -1.0
var _stats_on := false
var _trace := 0.0
var _trace_next := 0.0
var exp_dig := 0.0                  ## measuring only, see the CLI notes
var exp_no_ants := false
var exp_dig_rich := 0.0
var exp_dig_any := 0.0
var exp_tend := 0.0
var exp_tend_ratio := 3
var exp_tend_moss := 0
const EXP_SEEN := {"turns": 0, "want_ant": 0, "wait_moss": 0, "no_ant_soil": 0, "want_t3": 0, "no_rich_soil": 0, "dug_ant": 0, "dug_t3": 0}
var exp_seen := EXP_SEEN.duplicate() ## what the experiments' player found and did (ECO-015)
var _exp_next := {}                 ## experiment -> when its next turn is due
var _warp := 1
var _exp_rng := RandomNumberGenerator.new()
var _exp_put: Array = []            ## [seconds, kind, cell]
var _exp_put_i := 0
var _hero_plan: Array = []          ## [seconds, who]: --heroes; who is a hero's number, or minus a wave's number
var _hero_queue: Array = []         ## [seconds, kind]: heroes of a wave still to come in
var _hero_i := 0
var _next_hero := 1
var _st := {}                       ## --soil-stats counters


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--grid":
			show_grid = true
		elif a.begins_with("--map="):
			map_kind = a.trim_prefix("--map=")
		elif a.begins_with("--exp-put="):
			var f := a.trim_prefix("--exp-put=").split(",")
			if f.size() >= 3:
				_exp_put.append([float(f[3]) if f.size() > 3 else 1.0, f[0], Vector2i(int(f[1]), int(f[2]))])
		elif a.begins_with("--map-seed="):
			map_seed = int(a.trim_prefix("--map-seed="))
		elif a.begins_with("--map-size="):
			var wh := a.trim_prefix("--map-size=").split("x")
			if wh.size() == 2 and int(wh[0]) >= 16 and int(wh[1]) >= 16:
				map_size = Vector2i(int(wh[0]), int(wh[1]))
		elif a.begins_with("--dungeon-knock="):
			_dungeon_knock_at = maxf(float(a.trim_prefix("--dungeon-knock=")), 0.0)
		elif a.begins_with("--dungeon="):
			_dungeon_want = clampi(int(a.trim_prefix("--dungeon=")), 1, Eco.DUNGEONS.size()) - 1
		elif a.begins_with("--view="):
			view = clampi(int(a.trim_prefix("--view=")), 0, VIEW_ZOOM.size() - 1)
		elif a.begins_with("--cam="):
			var xy := a.trim_prefix("--cam=").split(",")
			_cam_cells = Vector2(float(xy[0]), float(xy[1]))
		elif a == "--small":
			view = 1
		elif a == "--zoom":
			view = 2
		elif a == "--demo":
			demo_on = true
		elif a == "--log":
			_log = true
		elif a == "--soil-stats":
			_stats_on = true
		elif a.begins_with("--quit-after="):
			_quit_after = float(a.trim_prefix("--quit-after="))
			demo_on = true
		elif a == "--selftest":
			_selftest = true
		elif a.begins_with("--trace="):
			_trace = float(a.trim_prefix("--trace="))
		elif a.begins_with("--exp-dig-rich="):
			exp_dig_rich = float(a.trim_prefix("--exp-dig-rich="))
		elif a.begins_with("--exp-dig-any="):
			exp_dig_any = float(a.trim_prefix("--exp-dig-any="))
		elif a.begins_with("--exp-tend="):
			var f := a.trim_prefix("--exp-tend=").split(",")
			exp_tend = float(f[0])
			if f.size() > 1:
				exp_tend_ratio = maxi(1, int(f[1]))
			if f.size() > 2:
				exp_tend_moss = maxi(0, int(f[2]))
		elif a == "--exp-no-ants":
			exp_no_ants = true
		elif a == "--stay-by-den":
			stay_by_den = true
		elif a == "--owned-dens":
			shared_dens = false
		elif a == "--young-in-soil":
			young_out = false
		elif a.begins_with("--heroes="):
			for part in a.trim_prefix("--heroes=").split(","):
				var tk := part.split(":")
				var who := 0
				if tk.size() > 1:
					who = -int(tk[1].trim_prefix("w")) if tk[1].begins_with("w") else int(tk[1])
				_hero_plan.append([float(tk[0]), who])
		elif a == "--moss-ignores-heroes":
			fight_mode = 2
		elif a.begins_with("--fight-mode="):
			fight_mode = clampi(int(a.trim_prefix("--fight-mode=")), 0, 3)
		elif a.begins_with("--overlord="):
			var xy := a.trim_prefix("--overlord=").split(",")
			if xy.size() == 2:
				_lord_want = Vector2i(int(xy[0]), int(xy[1]))
		elif a.begins_with("--hero-rules="):
			hero_orig = a.trim_prefix("--hero-rules=") != "wiki"
		elif a.begins_with("--hero-skills="):
			hero_skills = a.trim_prefix("--hero-skills=") != "0"
		elif a.begins_with("--hero-traps="):
			hero_traps = a.trim_prefix("--hero-traps=") != "0"
		elif a.begins_with("--hero-sight="):
			hero_sight_job = a.trim_prefix("--hero-sight=") != "block"
		elif a.begins_with("--hero-pool="):
			hero_pool = a.trim_prefix("--hero-pool=") != "0"
		elif a.begins_with("--t3-hunter="):
			hunter = a.trim_prefix("--t3-hunter=") != "0"
		elif a.begins_with("--t3-alert="):
			alert = a.trim_prefix("--t3-alert=") != "0"
		elif a.begins_with("--hero-colors="):
			hero_colors = a.trim_prefix("--hero-colors=") != "0"
		elif a.begins_with("--traps="):
			for part in a.trim_prefix("--traps=").split(","):
				var kxy := part.split(":")
				if kxy.size() == 3 and TRAP_SCENES.has(kxy[0]):
					_trap_plan.append([kxy[0], Vector2i(int(kxy[1]), int(kxy[2]))])
		elif a == "--dig-power" or a.begins_with("--dig-power="):
			dig_power_on = true
			if a.contains("="):
				dig_power_start = maxi(0, int(a.trim_prefix("--dig-power=")))
		elif a == "--upgrades" or a.begins_with("--upgrades="):
			upgrades_on = true
			if a.contains("="):
				for part in a.trim_prefix("--upgrades=").split(","):
					var tk := part.split(":")
					if tk.size() == 2 and Eco.TRIBES.has(tk[1]):
						_upgrade_plan.append([-float(tk[0].trim_prefix("w")) if tk[0].begins_with("w") else float(tk[0]), tk[1]])
		elif a == "--fast":
			fast = true
		elif a.begins_with("--warp="):
			_warp = maxi(1, int(a.trim_prefix("--warp=")))
		elif a.begins_with("--exp-dig="):
			exp_dig = float(a.trim_prefix("--exp-dig="))
		elif a.begins_with("--seed="):
			seed_value = int(a.trim_prefix("--seed="))
		elif a.begins_with("--shots-step="):
			_shot_step = float(a.trim_prefix("--shots-step="))
		elif a.begins_with("--shots-from="):
			_shot_from = float(a.trim_prefix("--shots-from="))
		elif a.begins_with("--shots-count="):
			_shot_count = int(a.trim_prefix("--shots-count="))
		elif a.begins_with("--shots="):
			_shots_dir = a.trim_prefix("--shots=")
			demo_on = true

	_camera = Camera2D.new()
	add_child(_camera)
	_build_hud()
	if _selftest:
		hunter = false                    # ECO-035: the self-test checks the rules as they were
		alert = false                     # ECO-036: the same
	var demo_from_args := demo_on
	if _dungeon_want >= 0 and not _selftest:
		start_dungeon(_dungeon_want)      # ECO-037
	else:
		load_map(map_kind, map_seed)
	demo_on = demo_from_args
	if _cam_cells.x >= 0.0:
		_camera.position = _cam_cells * Spec.CELL_PX
		_clamp_camera()

	if _selftest:
		_run_selftest.call_deferred()


func _run_selftest() -> void:
	var failures: int = SelfTest.new().run(self)
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ map

## Build (or rebuild) the whole world for a map. "gen": generated with `seed`, `map_size` cells
## with the entrance shaft down its middle column; "small": the fixed test map. Removes every
## creature and resets the ledger.
func load_map(kind: String, seed := Eco.GEN_SEED) -> void:
	map_kind = kind
	map_seed = seed
	if _world != null:
		_world.free()
	mosses.clear()
	plants.clear()
	ants.clear()
	nests.clear()
	burrowers.clear()
	dens.clear()
	heroes.clear()
	traps.clear()                       # ECO-033: their sprites went with the world just freed
	trap_held.clear()
	_trap_pending = _trap_plan.duplicate()
	hero_brought = 0
	grid = Grid.new()
	map_info = {}
	if kind == "small":
		grid.load_layout(Eco.LAYOUT)
		grid.load_nutrient(Eco.NUTRIENT)
		_demo_steps = Eco.DEMO_DIGS.duplicate()
	else:
		@warning_ignore("integer_division")
		var middle := map_size.x / 2      # ECO-037: column 20 of the 40 x 24 map, as it always was
		map_entrance_col = middle
		map_info = MapGen.generate(map_size.x, map_size.y, seed, map_entrance_col)
		grid.load_layout(map_info.layout)
		grid.load_nutrient_values(map_info.nutrient)
		_demo_steps = []
		var plan := MapGen.demo_plan(map_size.x, map_size.y, map_info.clusters, map_entrance_col)
		for i in plan.size():
			_demo_steps.append([0.6 + Eco.GEN_DEMO_DIG_EVERY * i, plan[i]])
	initial_total = grid.soil_total()
	if _stats_on:
		_st = {"changes": 0, "sec": {}, "cells": {}}
		grid.nutrient_changed.connect(_on_soil_stat)

	_world = Node2D.new()
	add_child(_world)
	move_child(_world, 0)
	# ART-013: the map in two layers, so that a tier-three creature lying in a block is drawn
	# behind the soil and its lips and in front of the back wall of the open cells (z -1).
	var back := Node2D.new()
	back.set_script(MapScript)
	back.part = MapScript.PART_BACK
	back.z_index = -2
	_world.add_child(back)
	back.setup(grid)
	map = Node2D.new()
	map.set_script(MapScript)
	map.part = MapScript.PART_GROUND
	_world.add_child(map)
	map.setup(grid)
	soil = Node2D.new()
	soil.set_script(SoilScript)
	_world.add_child(soil)
	soil.setup(grid)
	_dens = Node2D.new()
	_world.add_child(_dens)
	# Buds and flowers stand behind crawlers, so a crawler passing through stays visible.
	_nests = Node2D.new()
	_world.add_child(_nests)
	_plants = Node2D.new()
	_world.add_child(_plants)
	# ECO-033: what stands on the floor and does not move: the sprites of the traps, the torches and
	# the barrels. Under everything that moves (the user, 2026-12-10).
	_trap_layer = Node2D.new()
	_world.add_child(_trap_layer)
	_units = Node2D.new()
	_units.y_sort_enabled = true
	_world.add_child(_units)
	_deep = Node2D.new()
	_world.add_child(_deep)
	# What is drawn over what, from the back (ECO-033; the user on 2026-12-10: a trap does not
	# move, so it is under the mosses and over the nests and dens):
	#   the map and the soil; dens, nests; buds and flowers;
	#   things standing on the floor - traps, torches, barrels;
	#   crawling mosses (the lower one in front), ant units (z 1), tier-three creatures (z 2), the overlord (z 2);
	#   heroes (z 3); what flies - fires, whirls, bolts (z 4); rings and sparks (z 20); debug marks (z 30).
	#   A jaw trap that has shut moves to a layer of its own (z 2, after those creatures in the
	#   tree): over the creature it holds, still under the heroes (the user, 2026-12-10).
	# Traps over the buds and flowers, and torches and barrels in the traps' layer, are the AI's.
	_lord = Node2D.new()                # ECO-030: the overlord stands behind the heroes
	_lord.z_index = 2
	_lord.visible = false
	_lord.draw.connect(_draw_lord)
	_world.add_child(_lord)
	lord_cell = Vector2i(-1, -1)
	lord_home = Vector2i(-1, -1)
	_trap_front = Node2D.new()
	_trap_front.z_index = 2
	_world.add_child(_trap_front)
	_heroes = Node2D.new()
	_world.add_child(_heroes)
	_skill_layer = Node2D.new()         # ECO-032: what flies: fires, whirls, bolts (placeholders)
	_skill_layer.z_index = 4
	_skill_layer.draw.connect(_draw_skills)
	_world.add_child(_skill_layer)
	fx = Node2D.new()
	fx.set_script(FxScript)
	fx.z_index = 20
	_world.add_child(fx)
	_debug = Node2D.new()
	_debug.z_index = 30
	_debug.draw.connect(_draw_debug)
	_world.add_child(_debug)

	do_reset()
	_say("")
	# Start looking at the entrance on a generated map, at the middle of the small one.
	if kind == "small":
		_camera.position = Vector2(grid.cols, grid.rows) * 0.5 * Spec.CELL_PX + Vector2(0, (HUD_BOTTOM - HUD_TOP) * 0.5)
	else:
		_camera.position = Vector2(map_entrance_col + 0.5, 6.0) * Spec.CELL_PX
	_apply_view()


func new_map() -> void:
	load_map("gen", randi() % 1000000 + 1)
	_say("新地图：种子 %d" % map_seed if dungeon < 0 else "新地图：种子 %d。%s从第 1 波重新开始" % [map_seed, _dungeon_spec().name])


## ECO-037. Tab: a fresh generated map in the next size of Eco.MAP_SIZES, with the seed in hand.
func next_map_size() -> void:
	var sizes: Array[Vector2i] = Eco.MAP_SIZES
	var i := sizes.find(map_size) if map_kind == "gen" else -1
	map_size = sizes[(i + 1) % sizes.size()]
	load_map("gen", map_seed)
	_say("地图大小 %d×%d%s    [Tab] 换下一种" % [map_size.x, map_size.y, "（原作二代第 3 关的大小，也就是定下的「中等关」）" if map_size == Vector2i(60, 44) else ""])


# ------------------------------------------------------------------ measurement

## Which look band an amount falls in, for --soil-stats: 0, then 1..9 split in three
## (1-3, 4-6, 7-9), then 10..16, 17..20, 21+.
static func _band(n: int) -> int:
	if n <= 0:
		return 0
	if n <= 9:
		return 1 + (n - 1) / 3
	if n <= 16:
		return 4
	if n <= 20:
		return 5
	return 6


## --soil-stats: count how often soil changes look band, per kind of boundary, per second
## and per cell. Used to judge how busy any "soil changed" cue would be.
func _on_soil_stat(c: Vector2i, old: int, new: int) -> void:
	_st.changes += 1
	var a := _band(old)
	var b := _band(new)
	if a == b:
		return
	var lo := mini(a, b)
	var kind := "0|1" if lo == 0 else ("in-tier-1" if lo < 3 else ("9|10" if lo == 3 else ("16|17" if lo == 4 else "20|21")))
	var sec := int(sim_time)
	if not _st.sec.has(sec):
		_st.sec[sec] = {}
	_st.sec[sec][kind] = int(_st.sec[sec].get(kind, 0)) + 1
	if kind != "in-tier-1":
		var key := "%s@%d,%d" % [kind, c.x, c.y]
		if not _st.cells.has(key):
			_st.cells[key] = []
		_st.cells[key].append(sim_time)


func _print_soil_stats() -> void:
	var kinds: Array[String] = ["0|1", "in-tier-1", "9|10", "16|17", "20|21"]
	print("[soil] every nutrient change: %d in %.0f s" % [_st.changes, sim_time])
	for k in kinds:
		var total := 0
		var peak := 0
		var busy10 := 0
		for sec: int in _st.sec:
			var v: int = _st.sec[sec].get(k, 0)
			total += v
			peak = maxi(peak, v)
		# busiest 10-second window
		for start in range(0, int(sim_time)):
			var w := 0
			for d in 10:
				if _st.sec.has(start + d):
					w += int(_st.sec[start + d].get(k, 0))
			busy10 = maxi(busy10, w)
		print("[soil] boundary %-9s  total %4d   peak per second %3d   busiest 10 s %4d" % [k, total, peak, busy10])
	# cells that cross the same tier boundary again within 5 s (a blinking cell)
	var repeat := {}
	var worst := {}
	for key: String in _st.cells:
		var kind := key.split("@")[0]
		var times: Array = _st.cells[key]
		var quick := 0
		for i in range(1, times.size()):
			if times[i] - times[i - 1] < 5.0:
				quick += 1
		if quick > 0:
			repeat[kind] = int(repeat.get(kind, 0)) + 1
		worst[kind] = maxi(int(worst.get(kind, 0)), times.size())
	print("[soil] cells that crossed the same boundary again within 5 s: %s   most crossings on one cell: %s" % [repeat, worst])


# ------------------------------------------------------------------ actions

func do_reset() -> void:
	fx.clear()
	for s in mosses:
		s.queue_free()
	mosses.clear()
	for p in plants:
		p.queue_free()
	plants.clear()
	for a in ants:
		a.queue_free()
	ants.clear()
	for n in nests:
		n.queue_free()
	nests.clear()
	for b in burrowers:
		b.queue_free()
	burrowers.clear()
	for d in dens:
		d.queue_free()
	dens.clear()
	for h in heroes:
		h.queue_free()
	heroes.clear()
	_clear_skill_things()
	skill_counts.clear()
	trap_counts.clear()
	_trap_pending = _trap_plan.duplicate()
	initial_total -= hero_brought     # the soil goes back to what it held; so does the total
	hero_brought = 0
	hero_damage.clear()
	_hero_i = 0
	_hero_queue.clear()
	_next_hero = 1
	_reset_dig_power()
	_exp_put_i = 0
	for k: String in counts:
		counts[k] = 0
	grid.reset()
	lord_carrier = null
	lord_finder = null
	lost = false
	if _lose_panel != null:
		_lose_panel.visible = false
	if dungeon >= 0:
		lord_home = _dungeon_lord_start() # ECO-037: a dungeon opens with him under the entrance
	lord_cell = lord_home               # ECO-030: back where the player put him
	if lord_cell.x >= 0 and not grid.is_open(lord_cell):
		lord_cell = Vector2i(-1, -1)      # the soil is back over where he stood
		lord_home = lord_cell
	_lord_sync()
	rng.seed = seed_value
	sim_time = 0.0
	_trace_next = 0.0
	_marked.clear()
	_exp_next.clear()
	exp_seen = EXP_SEEN.duplicate()
	_exp_rng.seed = 4711
	_demo_i = 0
	demo_on = false
	_next_uid = 1
	_dungeon_reset()                    # ECO-037
	_say("已重置" if dungeon < 0 else "%s：从第 1 波重新开始" % _dungeon_spec().name)


func start_demo() -> void:
	do_reset()
	demo_on = true
	_say("自动演示：从入口挖出一个带回路的通道网，再挖向养分团簇" if map_kind == "gen" else "自动演示：依次挖开几块含养分的土")


## Dig a soil block. Returns true if it was dug. `quiet`: no notice (demo digs).
func do_dig(c: Vector2i, quiet := false) -> bool:
	if not grid.can_dig(c):
		if not quiet and grid.is_den(c):
			_say("这是三级魔物的窝，不能直接挖；挖掉紧挨着它的土，窝就会被挖开")
		elif not quiet and grid.in_bounds(c) and grid.kind(c) == Spec.SOIL:
			_say("只能挖与通道相邻的土块")
		return false
	if dig_power_on:
		# ECO-024: every block costs digging power, and without it nothing is dug
		if dig_power < Eco.DIG_COST:
			dig_stats.refused += 1
			if not quiet:
				_say("挖掘力用完了：要等一波勇者打完，按当时活着的魔物补")
			return false
		dig_power -= Eco.DIG_COST
		dig_stats.dug += 1
	var had: int = grid.dig_out(c)
	var at := Spec.center(c) * Spec.CELL_PX
	for b in burrowers:
		if b.alive and b.in_soil and b.cell == c:
			# ECO-014: the block it was in is gone; it is left sitting in the open
			b.expose()
			counts.dug_out += 1
			if not quiet:
				_say("挖到了土里的三级魔物：它被挖出来，愣在原地")
	map.flash_cell(c)
	fx.chips(at, C_SOIL_CHIP)
	var leftover := had
	if had > 0 and had <= Eco.SPAWN_MAX_SOIL_NUTRIENT:
		var take := mini(had, Eco.NUTRIENT_CAPACITY)
		leftover = had - take
		_spawn(c, take)
		if not quiet:
			_say("养分 %d 的土块：苔出生，带走 %d 点%s" % [had, take, "，其余散到周围" if leftover > 0 else ""])
	elif had >= Eco.PREDATOR_SOIL_MIN and had <= Eco.PREDATOR_SOIL_MAX and not exp_no_ants:
		# as in the original game, the newborn takes everything the block held
		var take := mini(had, Eco.ANT_NUTRIENT_CAPACITY)
		leftover = had - take
		_spawn_ant(c, take)
		if not quiet:
			_say("养分 %d 的土块：蚂蚁出生，带走全部养分" % had)
	elif had > Eco.PREDATOR_SOIL_MAX:
		# ECO-014: the tier-three creature takes everything the block held
		leftover = 0
		_spawn_burrower(c, had)
		if not quiet:
			_say("养分 %d 的土块：三级魔物出生，带走全部养分" % had)
	elif had > 0 and not quiet:
		_say("养分 %d 的土块：什么也不出生，养分散到周围" % had)
	if leftover > 0:
		# Nothing flies: the soil around simply grows a little greener as the amounts land.
		Rules.scatter(c, leftover, grid, "dig-leftover(%d,%d)" % [c.x, c.y])
	# ECO-016: a den this dig has brought a tunnel up against is open now, and its egg broken.
	# The block that was dug has been settled above by what it held itself, as always.
	for d in dens.duplicate():
		if Rules.den_breached(d.cell, grid):
			_breach_den(d, quiet)
	for n in nests:
		n.refresh_paths()
	return true


func _open_ways(c: Vector2i) -> Array[Vector2i]:
	var ways: Array[Vector2i] = []
	for d in Spec.DIRS:
		if grid.is_open(c + d):
			ways.append(d)
	return ways


func _new_moss(c: Vector2i) -> Node2D:
	var s := Node2D.new()
	s.set_script(Moss)
	_units.add_child(s)
	return s


func _wire_moss(s: Node2D) -> void:
	s.ecology_done.connect(_on_ecology)
	s.arrived.connect(_on_arrived)
	s.gone.connect(_on_moss_gone)
	s.fights = _moss_fights
	s.struck.connect(_on_moss_struck)
	_born(s, "moss")
	mosses.append(s)


func _spawn(c: Vector2i, nutrient: int) -> void:
	# Old code picked any of the four directions; here it faces a way it can actually go.
	var ways := _open_ways(c)
	var facing: Vector2i = ways[rng.randi_range(0, ways.size() - 1)] if not ways.is_empty() else Vector2i.RIGHT
	var s := _new_moss(c)
	s.setup(grid, rng, _next_uid, c, facing, nutrient)
	_next_uid += 1
	_wire_moss(s)
	counts.born_dug += 1
	fx.ring(Spec.center(c) * Spec.CELL_PX, Color("bdec7c"), 8.0, 30.0, 0.4)


## ECO-014: the tier-three creature hatches in the cell that was just dug. ECO-016: or out of
## an egg (`from_egg`), and then it starts inside soil block `c`, where its parent stands.
func _spawn_burrower(c: Vector2i, nutrient: int, from_egg := false, out := false) -> Node2D:
	var b := Node2D.new()
	b.set_script(Burrower)
	_deep.add_child(b)
	b.sense = _burrower_sense
	b.prey_at = ant_unit_at
	b.den_site = _burrower_den_site
	b.may_lay = _burrower_may_lay
	b.den_plan = _burrower_den_plan
	b.foe = _burrower_foe
	b.foe_near = _burrower_foe_near
	b.stays_by_den = stay_by_den
	b.shared_dens = shared_dens
	b.hunter = hunter
	b.alert = alert
	b.soil_over = true
	b.foe_sense = _burrower_foe_sense
	b.setup(grid, rng, _next_uid, c, nutrient)
	_next_uid += 1
	_born(b, "t3")
	b.moved.connect(_on_burrower_moved)
	b.bit.connect(_on_burrower_bit)
	b.broke_soil.connect(_on_burrower_broke_soil)
	b.died.connect(_on_burrower_died)
	b.gone.connect(_on_burrower_gone)
	b.home.connect(_on_burrower_home)
	b.dug_den.connect(_on_burrower_dug_den)
	b.laid.connect(_on_burrower_laid)
	b.left_den.connect(_on_burrower_left_den)
	b.taken.connect(_on_burrower_taken)
	b.settled.connect(_on_burrower_settled)
	b.struck.connect(_on_burrower_struck)
	b.stirred.connect(_on_burrower_stirred)
	burrowers.append(b)
	if from_egg:
		if out:
			b.young = true                    # ECO-019: it stays where setup put it, stunned in the open cell `c`
		else:
			b.enter_soil(c)
		return b
	counts.born_burrower += 1
	fx.ring(Spec.center(c) * Spec.CELL_PX, Color("7b6394"), 8.0, 34.0, 0.5)
	_mark("t3", "the first tier-three creature is dug out at %s holding %d" % [c, nutrient])
	if _log:
		print("[eco] t=%.2f a tier-three creature hatches at %s holding %d" % [sim_time, c, nutrient])
	return b


## Measuring only (--trace): one line the first time `key` happens.
func _mark(key: String, what: String) -> void:
	if _trace > 0.0 and not _marked.has(key):
		_marked[key] = true
		print("[mark] t=%4.0f  %s" % [sim_time, what])


## Which way a creature in the soil should put its head out: towards the tunnel cell beside
## it that has a living ant unit within Eco.BURROWER_SIGHT tunnel steps. ZERO for none.
func _burrower_sense(b: Node2D) -> Vector2i:
	for d: Vector2i in Rules.burrower_windows(b.cell, grid):
		var near: Dictionary = Rules.cells_within(b.cell + d, Eco.BURROWER_SIGHT, grid)
		for a in ants:
			if a.alive and near.has(a.cell):
				return d
	return Vector2i.ZERO


## A living ant unit standing on `c`, or null.
func ant_unit_at(c: Vector2i) -> Node2D:
	for a in ants:
		if a.alive and a.cell == c:
			return a
	return null


## It left soil block `from`: 1 point of what it carries stays there. ECO-018: not while it
## is ready to lay, for then it is taking what it has to spare to a den.
func _on_burrower_moved(b: Node2D, from: Vector2i) -> void:
	if shared_dens and breeding and Rules.burrower_ready(b.fed, b.hp, b.carried):
		return
	if Rules.burrower_drops(b.carried, grid.room(from)):
		grid.add_nutrient(from, 1)
		b.carried -= 1
		counts.spread += 1


## Its jaws close on an ant unit: one ant is taken, with its share of what the unit held.
func _on_burrower_bit(b: Node2D, a: Node2D) -> void:
	var got: int = a.take_member()
	b.carried += got
	b.fed = true
	b.hp = mini(b.hp + Eco.BURROWER_BITE_HEAL, b.hp_cap)
	counts.burrower_bites += 1
	if not a.alive:
		counts.ant_eaten += 1
	if b.in_soil:
		fx.ring(Spec.center(b.cell + b.face) * Spec.CELL_PX, Color("ffd76a"), 6.0, 26.0, 0.35)
	else:
		# ECO-035, round three: bitten out in a tunnel, where the unit is
		counts.t3_open_bites = int(counts.get("t3_open_bites", 0)) + 1
		fx.ring(a.position, Color("ffd76a"), 6.0, 26.0, 0.35)
		if _warp == 1:
			fx.spark(a.position + Vector2(0, 8), Color("ffd76a"))
	if _log:
		print("[eco] t=%.2f creature %d %s %s takes an ant of unit %d at %s (+%d nutrient): hp %d, carries %d; the unit has %d left" % [sim_time, b.uid, "in" if b.in_soil else "out in the tunnel at", b.cell, a.uid, a.cell, got, b.hp, b.carried, a.members])


## ART-013. It moves through a block beside the open cell that lies `out` of the face at `at`:
## dust comes off that face into the tunnel, with a few crumbs that fall to the floor.
func _on_burrower_stirred(_b: Node2D, at: Vector2, out: Vector2i) -> void:
	if _warp != 1:
		return
	var under := Spec.cell_of(at / Spec.CELL_PX + Vector2(out) * 0.25)
	for i in 6:
		if not grid.is_open(under + Vector2i.DOWN):
			break
		under += Vector2i.DOWN
	fx.dust(at, Vector2(out), (Spec.center(under).y + TRAP_FLOOR_Y) * Spec.CELL_PX, C_SOIL_CHIP)


## `at` is the middle of the side between its cell and the other one. ECO-035, with the trial
## on: soil thrown towards the open side, more of it the harder it breaks through.
func _on_burrower_broke_soil(b: Node2D, at: Vector2) -> void:
	if b.phase == Burrower.Phase.WATCH:
		counts.t3_watches = int(counts.get("t3_watches", 0)) + 1
		if _log:
			print("[eco] t=%.2f creature %d in %s puts its head out towards %s to watch a hero" % [sim_time, b.uid, b.cell, b.face])
	if _warp != 1:
		return
	if not hunter or b.phase == Burrower.Phase.DIG:
		fx.chips(at, C_SOIL_CHIP, 5)
		return
	var out: Vector2 = (at - Spec.center(b.cell) * Spec.CELL_PX).normalized() * (1.0 if b.in_soil else -1.0)
	var size := 0.5
	match b.phase:
		Burrower.Phase.STRIKE: size = 1.0
		Burrower.Phase.EMERGE: size = 0.7
		Burrower.Phase.SNAP: size = 0.55
		Burrower.Phase.LURK: size = 0.35
		Burrower.Phase.WATCH: size = 0.35
	var under := Spec.cell_of((at + out * 8.0) / Spec.CELL_PX)      # the open cell; the clods fall to the floor under it
	for i in 6:
		if not grid.is_open(under + Vector2i.DOWN):
			break
		under += Vector2i.DOWN
	fx.burst(at, out, size, (Spec.center(under).y + TRAP_FLOOR_Y) * Spec.CELL_PX, C_SOIL_CHIP)
	fx.scar(at, out, size)


func _on_burrower_died(b: Node2D, had: int) -> void:
	if b.den != null:
		_release_den(b.den, "its keeper starved")
	if b.slain:
		Rules.death_scatter_all(b.cell, had, grid, "creature-slain(%d at %d,%d)" % [b.uid, b.cell.x, b.cell.y])
		fx.ring(b.position, Color("ffd76a"), 6.0, 34.0, 0.5)
		counts.slain_t3 += 1
		if _log:
			print("[eco] t=%.2f creature %d is slain by a hero at %s after %.0f s, %d strikes: %d back to the soil" % [sim_time, b.uid, b.cell, b.age, b.strikes, had])
		return
	# like the stand-in before it: pass after pass of the death rule, so that a creature
	# still holding a lot does not send most of it to the floating pool
	Rules.death_scatter_all(b.cell, had, grid, "creature-starved(%d at %d,%d)" % [b.uid, b.cell.x, b.cell.y])
	fx.ring(b.position, Color("ffd76a"), 6.0, 34.0, 0.5)
	counts.burrower_died += 1
	if _log:
		print("[eco] t=%.2f creature %d starves at %s after %.0f s, %d moves, %d ants taken: %d back to the soil" % [sim_time, b.uid, b.cell, b.age, b.total_moves, b.bites, had])


func _on_burrower_gone(b: Node2D) -> void:
	burrowers.erase(b)
	b.queue_free()


# ------------------------------------------------------------------ dens and eggs (ECO-016)

func den_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in dens:
		out.append(d.cell)
	return out


func den_at(c: Vector2i) -> Node2D:
	for d in dens:
		if d.cell == c:
			return d
	return null


func dens_kept() -> int:
	var n := 0
	for d in dens:
		n += 1 if d.keeper != null else 0
	return n


func eggs() -> int:
	var n := 0
	for d in dens:
		n += 1 if d.has_egg else 0
	return n


## A creature with nothing to spare and no den asks what it can do from the block it is in.
## An empty den right beside it: it is its keeper from now on (returns {}). Otherwise a
## block beside it where it can dig one ({"dig": cell}), or nothing ({}).
func _burrower_den_site(b: Node2D) -> Dictionary:
	if not breeding:
		return {}
	for d: Vector2i in Eco.N4:
		var den := den_at(b.cell + d)
		if den != null and den.keeper == null:
			den.keeper = b
			b.den = den
			counts.den_taken += 1
			if _log:
				print("[eco] t=%.2f creature %d in %s takes the empty den at %s" % [sim_time, b.uid, b.cell, den.cell])
			return {}
	var site := Rules.den_site(b.cell, grid, den_cells())
	return {"dig": site} if site.x >= 0 else {}


## ECO-018: a creature that is ready to lay asks what to do from the block it is in, with
## dens shared (see Rules.den_plan).
func _burrower_den_plan(b: Node2D) -> Dictionary:
	if not breeding:
		return {}
	var empty: Array[Vector2i] = []
	for d in dens:
		if not d.has_egg:
			empty.append(d.cell)
	var others: Array[Vector2i] = []
	for o in burrowers:
		if o != b and o.alive:
			others.append(o.cell)
	return Rules.den_plan(b.cell, b.dir, grid, den_cells(), empty, others)


## It has dug for long enough: the block becomes its den (ECO-018: a den, nobody's), if the
## ground still allows it. What the block held moves into the soil around, as dig leftovers do.
func _on_burrower_dug_den(b: Node2D, at: Vector2i) -> void:
	if not breeding or not b.alive or not b.in_soil or b.den != null or absi(at.x - b.cell.x) + absi(at.y - b.cell.y) != 1:
		return
	if not Rules.den_block(at, grid) or not Rules.den_far_enough(at, den_cells()):
		return
	var had: int = grid.make_den(at)
	Rules.scatter(at, had, grid, "den-dug(%d,%d)" % [at.x, at.y])
	var den := Node2D.new()
	den.set_script(Den)
	_dens.add_child(den)
	den.setup(_next_uid, at, b.cell - at)
	_next_uid += 1
	if not shared_dens:
		den.keeper = b
		b.den = den
	dens.append(den)
	counts.den_dug += 1
	_mark("den", "the first den is dug at %s by creature %d" % [at, b.uid])
	if _warp == 1:
		fx.chips(den.position, C_SOIL_CHIP, 9)
	if _log:
		print("[eco] t=%.2f creature %d in %s digs a den at %s (the block held %d, moved into the soil around)" % [sim_time, b.uid, b.cell, at, had])


## Nothing but other creatures can still keep it from laying: none may be near its den.
func _burrower_may_lay(b: Node2D) -> bool:
	if not breeding or b.den == null:
		return false
	var others: Array[Vector2i] = []
	for o in burrowers:
		if o != b and o.alive:
			others.append(o.cell)
	return not Rules.den_crowded(b.den.cell, others)


func _on_burrower_laid(b: Node2D) -> void:
	if shared_dens:
		_lay_shared(b)
		return
	var den: Node2D = b.den
	if den == null or den.has_egg:
		return
	den.lay()
	b.hp = maxi(b.hp - Eco.BURROWER_LAY_HP, 1)
	counts.egg_laid += 1
	_mark("egg", "the first egg is laid in the den at %s by creature %d" % [den.cell, b.uid])
	if _log:
		print("[eco] t=%.2f creature %d lays an egg in its den at %s: hp %d" % [sim_time, b.uid, den.cell, b.hp])


## ECO-018: it has finished laying at the door of the shared den at `b.lay_at`. The egg takes
## what it carries above what it keeps (up to Eco.BURROWER_EGG_FULL) and will hatch by itself.
## Nothing happens when another creature laid there first, or the den is gone.
func _lay_shared(b: Node2D) -> void:
	var den := den_at(b.lay_at)
	if not breeding or den == null or den.has_egg or not b.alive or not b.in_soil or absi(den.cell.x - b.cell.x) + absi(den.cell.y - b.cell.y) != 1:
		return
	var give := Rules.egg_takes(b.carried)
	if give <= 0:
		return
	b.carried -= give
	den.lay()
	den.feed(give)
	den.hatch_left = Eco.BURROWER_HATCH_SECONDS
	b.hp = maxi(b.hp - Eco.BURROWER_LAY_HP, 1)
	b.fed = false
	counts.egg_laid += 1
	counts.egg_fed += give
	_mark("egg", "the first egg is laid in the den at %s by creature %d, holding %d" % [den.cell, b.uid, give])
	if _log:
		print("[eco] t=%.2f creature %d lays an egg holding %d in the den at %s: hp %d, carries %d" % [sim_time, b.uid, give, den.cell, b.hp, b.carried])


## ECO-018: the egg in a shared den has had its time. The young one starts in the soil at the
## den's door, holding what the egg held.
func _hatch_shared(den: Node2D) -> void:
	var doors := Rules.den_doors(den.cell, grid)
	if doors.is_empty():
		return                            # no block to start in; it waits (a den always has one while it stands)
	var at: Vector2i = den.cell + den.door if doors.has(den.cell + den.door) else doors[0]
	# ECO-019: out through a door that has a tunnel cell right beside it, if there is one
	var way_out: Dictionary = Rules.den_exit(den.cell, den.cell + den.door, grid) if young_out else {}
	var had: int = den.clear_egg()
	counts.egg_hatched += 1
	var young: Node2D
	if way_out.is_empty():
		young = _spawn_burrower(at, had, true)
	else:
		at = way_out.out
		young = _spawn_burrower(at, had, true, true)
		counts.young_out += 1
		_on_burrower_broke_soil(young, (Spec.center(way_out.door) + Vector2(way_out.out - way_out.door) * 0.5) * Spec.CELL_PX)
	fx.ring(den.position, Color("ece3cf"), 8.0, 38.0, 0.5)
	if _warp == 1:
		fx.chips(den.position, Color("ece3cf"), 8)
	_mark("hatch", "the first egg hatches in the den at %s: creature %d, holding %d" % [den.cell, young.uid, had])
	if _log:
		print("[eco] t=%.2f the egg in the den at %s hatches by itself: creature %d, holding %d, starts in %s%s" % [sim_time, den.cell, young.uid, had, at, " (out in the tunnel)" if young.young else ""])


## The switch between shared dens and dens of their own was thrown while dens stand. Going
## shared, every den loses its keeper and an egg in it hatches by itself from now on. Going
## back, an egg has no keeper to feed it and does not live: what it held returns to the soil.
func _convert_dens() -> void:
	for den in dens:
		if shared_dens:
			if den.keeper != null:
				den.keeper.den = null
				den.keeper = null
			if den.has_egg:
				den.hatch_left = Eco.BURROWER_HATCH_SECONDS
		elif den.has_egg:
			var had: int = den.clear_egg()
			counts.egg_lost += 1
			Rules.scatter(den.cell, had, grid, "egg-lost(%d,%d)" % [den.cell.x, den.cell.y])
		den.queue_redraw()


## It stands at the door of its den: what it has to spare goes into the egg, and a full egg
## hatches. The young one starts in the block its parent stands in.
func _on_burrower_home(b: Node2D) -> void:
	var den: Node2D = b.den
	if den == null or not den.has_egg:
		return
	var give := Rules.egg_feed(b.carried, den.egg)
	if give > 0:
		b.carried -= give
		den.feed(give)
		counts.egg_fed += give
		if _log:
			print("[eco] t=%.2f creature %d feeds its egg %d: the egg holds %d of %d" % [sim_time, b.uid, give, den.egg, Eco.BURROWER_EGG_FULL])
	if den.egg >= Eco.BURROWER_EGG_FULL:
		var had: int = den.clear_egg()
		counts.egg_hatched += 1
		var young := _spawn_burrower(b.cell, had, true)
		fx.ring(den.position, Color("ece3cf"), 8.0, 38.0, 0.5)
		if _warp == 1:
			fx.chips(den.position, Color("ece3cf"), 8)
		_mark("hatch", "the first egg hatches in the den at %s: creature %d, holding %d" % [den.cell, young.uid, had])
		if _log:
			print("[eco] t=%.2f the egg in the den at %s hatches: creature %d, holding %d, starts in %s" % [sim_time, den.cell, young.uid, had, b.cell])


func _on_burrower_left_den(b: Node2D, why: String) -> void:
	if b.den != null:
		_release_den(b.den, why)


## ECO-019: ants have eaten a young one out in the tunnel. What it held is theirs (the ant
## unit's own report settles it and counts the meal); nothing returns to the soil from here.
func _on_burrower_taken(b: Node2D) -> void:
	fx.ring(b.position, Color("e0a35c"), 6.0, 30.0, 0.4)
	_mark("eaten", "the first young creature is eaten by ants at %s" % b.cell)
	if _log:
		print("[eco] t=%.2f the young creature %d is eaten by ants at %s, %.1f s after it hatched" % [sim_time, b.uid, b.cell, b.age])


## ECO-019: a young one has made it into the soil.
func _on_burrower_settled(b: Node2D) -> void:
	counts.young_safe += 1
	if _log:
		print("[eco] t=%.2f the young creature %d goes into the soil at %s, %.1f s after it hatched" % [sim_time, b.uid, b.cell, b.age])


## ECO-019: a young tier-three creature out in the tunnel that an ant unit standing on `c`
## can catch (close enough to the cell centre, as for a moss), or null.
func _young_at(c: Vector2i) -> Node2D:
	if not ants_eat_young:
		return null
	var centre := Spec.center(c)
	for b in burrowers:
		if b.catchable() and b.pos.distance_to(centre) < Eco.ANT_REACH:
			return b
	return null


## The keeper is gone (too weak, cut off, or dead): the den stays, empty, and an egg in it
## does not live. What the egg held returns to the soil around the den.
func _release_den(den: Node2D, why: String) -> void:
	var b: Node2D = den.keeper
	den.keeper = null
	if b != null:
		b.den = null
	counts.den_left += 1
	var had := -1
	if den.has_egg:
		had = den.clear_egg()
		counts.egg_lost += 1
		Rules.scatter(den.cell, had, grid, "egg-lost(%d,%d)" % [den.cell.x, den.cell.y])
	if _log:
		print("[eco] t=%.2f the den at %s loses its keeper%s (%s)%s" % [sim_time, den.cell, " %d" % b.uid if b != null else "", why,
			"; its egg is lost, %d back to the soil" % had if had >= 0 else ""])


## A tunnel now lies right beside the den: it is one more open cell, and an egg in it is
## broken. What the egg held returns to the soil around, as dig leftovers do.
func _breach_den(den: Node2D, quiet := false) -> void:
	var b: Node2D = den.keeper
	den.keeper = null
	if b != null:
		b.den = null
	var had_egg: bool = den.has_egg
	var had: int = den.clear_egg()
	grid.open_den(den.cell)
	Rules.scatter(den.cell, had, grid, "egg-broken(%d,%d)" % [den.cell.x, den.cell.y])
	counts.den_breached += 1
	counts.egg_broken += 1 if had_egg else 0
	dens.erase(den)
	fx.ring(den.position, Color("ece3cf") if had_egg else Color("9a7650"), 6.0, 36.0, 0.45)
	fx.chips(den.position, Color("ece3cf") if had_egg else C_SOIL_CHIP, 10 if had_egg else 6)
	if not quiet:
		_say("三级魔物的窝被挖开了：蛋碎了，%d 点养分散回周围的土" % had if had_egg else "三级魔物的窝被挖开了（里面没有蛋）")
	if _log:
		print("[eco] t=%.2f the den at %s is dug open%s%s" % [sim_time, den.cell, " (kept by %d)" % b.uid if b != null else " (empty)",
			": its egg is broken, %d back to the soil" % had if had_egg else ""])
	den.queue_free()


func burrowers_alive() -> int:
	var n := 0
	for b in burrowers:
		n += 1 if b.alive else 0
	return n


## Trying things out (the T and Y keys, --exp-put): put a creature on an open cell. It
## brings its nutrient in from nowhere, so the ledger's starting total rises by as much.
func put_creature(kind: String, c: Vector2i) -> bool:
	if not grid.is_open(c):
		return false
	if kind == "t3":
		_spawn_burrower(c, 30)
		initial_total += 30
	else:
		_spawn_ant(c, 12)
		initial_total += 12
	return true


func _put_at_mouse(kind: String) -> void:
	var c := Spec.cell_of(_world.get_local_mouse_position() / Spec.CELL_PX)
	if put_creature(kind, c):
		_say("试验用：在 %s 放了一%s（凭空带来养分，账目的初始值同步增加）" % [c, "只三级魔物，带 30 点" if kind == "t3" else "队蚂蚁，带 12 点"])
	else:
		_say("只能放在通道格里")


## For the trace line: how many wall blocks from its den's door each keeper in the soil is
## now (`o` for one out in a tunnel, `x` for one that cannot get back from where it is).
func _keepers_away() -> String:
	var out: Array[String] = []
	for d in dens:
		if d.keeper == null:
			continue
		if not d.keeper.in_soil:
			out.append("o")
			continue
		var steps := int(Rules.den_field(d.cell, grid).get(d.keeper.cell, -1))
		out.append(str(steps) if steps >= 0 else "x")
	return "-" if out.is_empty() else "/".join(out)


## For the trace line: the HP of every living tier-three creature.
func _burrower_hp() -> String:
	var out: Array[String] = []
	for b in burrowers:
		if b.alive:
			out.append(str(b.hp))
	return "-" if out.is_empty() else "/".join(out)


func _spawn_ant(c: Vector2i, nutrient: int) -> void:
	_new_ant(c, nutrient)
	counts.born_ant += 1


func _new_ant(c: Vector2i, nutrient: int) -> Node2D:
	var ways := _open_ways(c)
	var facing: Vector2i = ways[rng.randi_range(0, ways.size() - 1)] if not ways.is_empty() else Vector2i.RIGHT
	var a := Node2D.new()
	a.set_script(Ant)
	_units.add_child(a)
	a.find_prey = find_prey
	a.steer = _steer
	a.fights = _unit_fights
	a.setup(grid, rng, _next_uid, c, facing, nutrient)
	_next_uid += 1
	_born(a, "ant")
	a.ate.connect(_on_ant_ate)
	a.member_died.connect(_on_ant_member_died)
	a.starved.connect(_on_ant_starved)
	a.arrived.connect(_on_ant_arrived)
	a.gone.connect(_on_ant_gone)
	a.struck.connect(_on_ant_struck)
	ants.append(a)
	fx.ring(Spec.center(c) * Spec.CELL_PX, Color("e0a35c"), 8.0, 30.0, 0.4)
	return a


## What an ant unit standing on `c` can eat: the bud or flower rooted there first, otherwise
## a crawling moss close enough to the cell centre. {} when there is nothing.
func find_prey(c: Vector2i) -> Dictionary:
	# ECO-019: a young tier-three creature out in the tunnel, after everything else by default
	var young := _young_at(c)
	if young != null and Eco.ANT_YOUNG_BEFORE_MOSS:
		return {"node": young, "kind": "young"}
	var p := plant_at(c)
	if p != null:
		return {"node": p, "kind": "bud" if p.stage == Plant.Stage.BUD else "flower"}
	var centre := Spec.center(c)
	var best: Node2D = null
	for s in mosses:
		if s.alive and not s.held and s.visible and s.pos.distance_to(centre) < Eco.ANT_REACH:
			if best == null or s.pos.distance_to(centre) < best.pos.distance_to(centre):
				best = s
	if best != null:
		return {"node": best, "kind": "moss"}
	return {} if young == null else {"node": young, "kind": "young"}


func _on_ant_ate(a: Node2D, kind: String, gained: int, overflow: int) -> void:
	counts["eaten_" + kind] += 1
	if a.gathering:
		counts.gathered += 1
	if overflow > 0:
		# ECO-013: what a full unit cannot take goes back to the soil around, not to the pool
		_return_to_soil(a.cell, a.position, overflow, "eaten-overflow(ant %d at %d,%d)" % [a.uid, a.cell.x, a.cell.y])
		counts.spilled += overflow
	if _log:
		print("[eco] t=%.2f ant %d ate a %s at %s: +%d nutrient (%d back to the soil), hp %d, carries %d" % [sim_time, a.uid, kind, a.cell, gained, overflow, a.hp, a.carried])


func _on_ant_member_died(a: Node2D) -> void:
	counts.ant_lost += 1
	if _log:
		print("[eco] t=%.2f ant %d lost one of its two at %s (hp %d)" % [sim_time, a.uid, a.cell, a.hp])


func _on_ant_starved(a: Node2D, had: int) -> void:
	if a.slain:
		_return_to_soil(a.cell, a.position, had, "slain(ant %d at %d,%d)" % [a.uid, a.cell.x, a.cell.y])
		counts.slain_ant_units += 1
		if _log:
			print("[eco] t=%.2f ant %d is slain by a hero at %s carrying %d" % [sim_time, a.uid, a.cell, had])
		return
	_return_to_soil(a.cell, a.position, had, "starvation(ant %d at %d,%d)" % [a.uid, a.cell.x, a.cell.y])
	counts.ant_starved += 1
	if _log:
		print("[eco] t=%.2f ant %d starves at %s carrying %d after %d meals" % [sim_time, a.uid, a.cell, had, a.meals])


func _on_ant_gone(a: Node2D) -> void:
	ants.erase(a)
	a.queue_free()


func ants_alive() -> int:
	var n := 0
	for a in ants:
		n += 1 if a.alive else 0
	return n


func ant_heads() -> int:
	var n := 0
	for a in ants:
		n += a.members
	return n


# ------------------------------------------------------------------ ant nests (ECO-007)

func nest_at(c: Vector2i) -> Node2D:
	for n in nests:
		if n.alive and n.cell == c:
			return n
	return null


## The living nest whose scent reaches `c` (the nearest by corridor steps), or null.
func nest_in_scent(c: Vector2i) -> Node2D:
	var best: Node2D = null
	var best_d := -1
	for n in nests:
		if not n.alive:
			continue
		var d: int = n.steps_to(c)
		if d >= 0 and d <= Eco.NEST_SCENT and (best_d < 0 or d < best_d):
			best = n
			best_d = d
	return best


## Where a worker goes from `from`: home when it has enough to bring, has strayed too far,
## or is weak while the store holds something to eat; otherwise it wanders by the usual
## rule (Vector2i.ZERO).
func _steer(a: Node2D, from: Vector2i, d: Vector2i) -> Vector2i:
	if a.nest == null or not a.nest.alive:
		return Vector2i.ZERO
	var steps: int = a.nest.steps_to(from)
	if steps < 0:
		return Vector2i.ZERO
	if a.homing or steps >= Eco.WORKER_LEASH:
		return Rules.step_home(from, d, a.nest.field)
	if a.nest.store > 0 and steps > 0 and Rules.worker_goes_home_to_eat(a.hp, a.members):
		return Rules.step_home(from, d, a.nest.field)
	return Vector2i.ZERO


func _on_ant_arrived(a: Node2D) -> void:
	if not a.alive:
		return
	if a.nest != null:
		if a.nest.alive and a.cell == a.nest.cell:
			_deliver(a)
			_feed(a)
			_refill(a)
		return
	if not Rules.ant_mature(a.carried, a.members, a.moves_since_meal):
		return
	var near := nest_in_scent(a.cell)
	if near != null:
		if near.has_room():
			_join_nest(a, near)
		return
	if plant_at(a.cell) != null:
		return
	var chance := Rules.nest_chance(_open_ways(a.cell).size(), ants_alive())
	if chance > 0.0 and rng.randf() < chance:
		_found_nest(a)


## A worker standing on its nest cell empties what it carries into the store.
func _deliver(a: Node2D) -> void:
	var amount: int = a.carried
	a.carried = 0
	a.homing = false
	a.replan()
	if amount > 0:
		counts.hauled += amount
		a.nest.deposit(amount)
		fx.ring(Spec.center(a.cell) * Spec.CELL_PX, Color("ddd3ea"), 6.0, 22.0, 0.35)
		if _log:
			print("[eco] t=%.2f ant %d brings %d to nest %d at %s: store %d%s" % [sim_time, a.uid, amount, a.nest.uid, a.nest.cell, a.nest.store, ", mother" if a.nest.has_mother else ""])


## A hungry worker on its nest cell eats from the store until it is full.
func _feed(a: Node2D) -> void:
	var got: int = a.nest.feed(Rules.worker_meal(a.hp, a.members, a.nest.store, a.hp_cap))
	if got > 0:
		a.hp = mini(a.hp + got * Eco.WORKER_STORE_HEAL, Rules.ant_hp_cap(a.members, a.hp_cap))
		counts.fed += got
		if _log:
			print("[eco] t=%.2f ant %d eats %d from the store of nest %d: hp %d, store %d" % [sim_time, a.uid, got, a.nest.uid, a.hp, a.nest.store])


## A worker left with one ant gets its second ant back from a nest that can pay for it,
## once it has come home often enough since.
func _refill(a: Node2D) -> void:
	if a.members >= Eco.ANT_MEMBERS:
		return
	a.home_visits += 1
	if not Rules.worker_refill(a.members, a.home_visits, a.nest.has_mother, a.nest.store):
		return
	a.body += a.nest.pay_refill()
	a.add_member()
	counts.refilled += 1
	fx.ring(Spec.center(a.cell) * Spec.CELL_PX, Color("c98a4a"), 6.0, 26.0, 0.4)
	if _log:
		print("[eco] t=%.2f nest %d at %s gives ant %d its second ant back: hp %d, store %d" % [sim_time, a.nest.uid, a.nest.cell, a.uid, a.hp, a.nest.store])


func _found_nest(a: Node2D) -> void:
	var n := Node2D.new()
	n.set_script(Nest)
	_nests.add_child(n)
	n.setup(grid, _next_uid, a.cell)
	_next_uid += 1
	n.seeped.connect(_on_nest_seeped)
	n.mother_raised.connect(_on_nest_mother_raised)
	n.mother_died.connect(_on_nest_mother_died)
	n.worker_ready.connect(_on_nest_worker_ready)
	n.died.connect(_on_nest_died)
	nests.append(n)
	n.workers.append(a)
	a.nest = n
	counts.nests += 1
	fx.ring(Spec.center(a.cell) * Spec.CELL_PX, Color("ddd3ea"), 10.0, 40.0, 0.6)
	if _log:
		print("[eco] t=%.2f ant %d settles at %s (%d ways out) and plants nest %d" % [sim_time, a.uid, a.cell, _open_ways(a.cell).size(), n.uid])
	_deliver(a)


func _join_nest(a: Node2D, n: Node2D) -> void:
	n.workers.append(a)
	a.nest = n
	counts.joined += 1
	if _log:
		print("[eco] t=%.2f wild ant %d joins nest %d from %s (%d steps away)" % [sim_time, a.uid, n.uid, a.cell, n.steps_to(a.cell)])
	if a.cell == n.cell:
		_deliver(a)
	else:
		a.head_home()


func _nest_to_soil(n: Node2D, amount: int, why: String) -> void:
	if amount <= 0:
		return
	Rules.seep(n.cell, amount, grid, "nest-%s(%d at %d,%d)" % [why, n.uid, n.cell.x, n.cell.y])
	counts.seeped += amount


func _on_nest_seeped(n: Node2D, amount: int, why: String) -> void:
	_nest_to_soil(n, amount, why)
	if _log and why == "overflow":
		print("[eco] t=%.2f nest %d at %s is full: %d seeps into the soil" % [sim_time, n.uid, n.cell, amount])


func _on_nest_mother_raised(n: Node2D) -> void:
	counts.mothers += 1
	fx.ring(Spec.center(n.cell) * Spec.CELL_PX, Color("c98a4a"), 10.0, 44.0, 0.7)
	if _log:
		print("[eco] t=%.2f nest %d at %s raises its mother (store left %d)" % [sim_time, n.uid, n.cell, n.store])


func _on_nest_mother_died(n: Node2D, had: int) -> void:
	_nest_to_soil(n, had, "mother-starved")
	counts.mother_died += 1
	if _log:
		print("[eco] t=%.2f the mother of nest %d at %s starves (%d back to the soil)" % [sim_time, n.uid, n.cell, had])


func _on_nest_worker_ready(n: Node2D) -> void:
	var a := _new_ant(n.cell, 0)
	a.body = Eco.NEST_WORKER_COST
	a.nest = n
	n.workers.append(a)
	counts.born_worker += 1
	if _log:
		print("[eco] t=%.2f nest %d at %s raises worker unit %d (store left %d, %d units)" % [sim_time, n.uid, n.cell, a.uid, n.store, n.workers.size()])


func _on_nest_died(n: Node2D, had: int) -> void:
	_nest_to_soil(n, had, "died")
	for a in ants:
		if a.nest == n:
			a.nest = null
			a.homing = false
			a.replan()
	counts.nest_died += 1
	if _log:
		print("[eco] t=%.2f nest %d at %s is gone after %.0f s (%d back to the soil, %d brought in over its life)" % [sim_time, n.uid, n.cell, n.age, had, n.hauled])
	nests.erase(n)
	n.queue_free()


func _on_ecology(s: Node2D, res: Dictionary) -> void:
	var cells: Array[Vector2i] = res.cells
	if _log:
		print("[eco] t=%.2f moss %d at %s %s %s -> carries %d" % [sim_time, s.uid, s.cell, res.action, cells, res.carried])
	# No nutrient is shown in flight or on the body. The moss gulps; the soil it traded
	# with slowly changes its own look.
	s.gulp()


# ------------------------------------------------------------------ life cycle

func plant_at(c: Vector2i) -> Node2D:
	for p in plants:
		if p.alive and p.cell == c:
			return p
	return null


func _on_arrived(s: Node2D) -> void:
	match Rules.crawler_fate(s.hp, s.carried, plant_at(s.cell) != null):
		"bud": _make_bud(s)
		"starve": _starve(s)


## Weak, but carrying enough: it roots where it stands. What it carried becomes the bud's
## collected nutrient, and the crawler no longer holds it (settled exactly once).
func _make_bud(s: Node2D) -> void:
	var p := Node2D.new()
	p.set_script(Plant)
	_plants.add_child(p)
	p.setup(grid, s.cell, s.carried, s.heading())
	p.drew.connect(_on_plant_drew)
	p.bloomed.connect(_on_bloomed)
	p.withered.connect(_on_withered)
	p.released.connect(_on_released)
	p.gone.connect(_on_plant_gone)
	plants.append(p)
	if _log:
		print("[eco] t=%.2f moss %d buds at %s with %d" % [sim_time, s.uid, s.cell, s.carried])
	s.carried = 0
	s.alive = false
	mosses.erase(s)
	s.queue_free()
	counts.buds += 1


## Out of HP without enough nutrient: what it carried goes back into the soil around it.
func _starve(s: Node2D) -> void:
	var had: int = s.carried
	_return_to_soil(s.cell, s.position, had, "starvation(moss %d at %d,%d)" % [s.uid, s.cell.x, s.cell.y])
	if _log:
		print("[eco] t=%.2f moss %d starves at %s carrying %d" % [sim_time, s.uid, s.cell, had])
	s.starve()
	counts.starved += 1


## Death return: one point per soil cell around `cell` (the soil shows it by itself);
## whatever finds no soil is lost to the floating pool. One soft ring marks the spot.
func _return_to_soil(cell: Vector2i, from_px: Vector2, amount: int, source: String) -> void:
	if amount <= 0:
		return
	Rules.death_scatter(cell, amount, grid, source)
	fx.ring(from_px, Color(0.75, 0.8, 0.6), 6.0, 26.0, 0.5)


func _on_moss_gone(s: Node2D) -> void:
	mosses.erase(s)
	s.queue_free()


func _on_plant_drew(p: Node2D, _from: Vector2i) -> void:
	p.gulp()


func _on_bloomed(p: Node2D) -> void:
	var head: Vector2 = p.head_px()
	fx.chips(head, Color("f0508f"), 10)
	fx.ring(head, Color("f0508f"), 8.0, 34.0, 0.45)
	counts.blooms += 1
	if _log:
		print("[eco] t=%.2f bloom at %s" % [sim_time, p.cell])


## A bud that starved: its collected nutrient goes back into the soil around it.
func _on_withered(p: Node2D, had: int) -> void:
	_return_to_soil(p.cell, p.head_px(), had, "bud-wither(%d,%d)" % [p.cell.x, p.cell.y])
	counts.withered += 1
	if _log:
		print("[eco] t=%.2f bud withers at %s holding %d" % [sim_time, p.cell, had])


## A flower at the end of its life: the brood carries what it collected, share by share;
## what is left over returns to the soil around it by the death rule.
func _on_released(p: Node2D, had: int) -> void:
	var o := Rules.offspring(had)
	var head: Vector2 = p.head_px()
	if o.left > 0:
		Rules.death_scatter(p.cell, o.left, grid, "flower-remainder(%d,%d)" % [p.cell.x, p.cell.y])
	var ways := _open_ways(p.cell)
	var per_way: Dictionary = {}
	for i in o.count:
		var facing: Vector2i = ways[rng.randi_range(0, ways.size() - 1)] if not ways.is_empty() else Vector2i.RIGHT
		var appear: float = 0.25 + 0.09 * i
		# Each waits a random 0..SPAWN_DELAY_MAX after it has popped out, so they leave one by one.
		var wait: float = appear + Moss.APPEAR_SECONDS + rng.randf_range(0.0, Eco.SPAWN_DELAY_MAX)
		# Spill out along the way each one will go, one behind the other.
		var k: int = per_way.get(facing, 0)
		per_way[facing] = k + 1
		var fan := Vector2(facing) * minf(0.24 + 0.1 * k, BROOD_SPREAD_MAX)
		var s := _new_moss(p.cell)
		s.setup_brood(grid, rng, _next_uid, p.cell, facing, o.each, wait, appear, fan)
		_next_uid += 1
		_wire_moss(s)
		counts.born_brood += 1
	counts.broods += 1
	fx.chips(head, Color("f0508f"), 8)
	if _log:
		print("[eco] t=%.2f flower at %s releases %d (collected %d, left %d)" % [sim_time, p.cell, o.count, had, o.left])


func _on_plant_gone(p: Node2D) -> void:
	plants.erase(p)
	p.queue_free()


# ------------------------------------------------------------------ simulation

# ------------------------------------------------------------------ heroes (ECO-020)

## Where heroes come in: the top of the entrance shaft on a generated map, otherwise the first
## open cell from the top.
func hero_entry() -> Vector2i:
	if map_kind == "gen":
		for y in grid.rows:
			if grid.is_open(Vector2i(map_entrance_col, y)):
				return Vector2i(map_entrance_col, y)
	for y in grid.rows:
		for x in grid.cols:
			if grid.is_open(Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## A hero of kind `k` (Eco.HERO_KINDS) comes in at the entrance. `wave`: the wave of this run
## it belongs to (ECO-024); a hero sent on its own is a wave of one.
func send_hero(k := 0, wave := 0) -> Node2D:
	var at := hero_entry()
	if at.x < 0:
		return null
	var h := Node2D.new()
	h.set_script(Hero)
	_heroes.add_child(h)
	h.wave = wave if wave > 0 else _open_wave(1)
	h.target_at = _hero_target
	h.chase_at = _hero_chase
	h.follow_at = _hero_follow
	h.overlord_at = _hero_lord
	h.must_stay = lord_on_map
	h.skill_at = _hero_skill
	h.bolt_at = _hero_bolt
	h.setup(grid, _next_hero, at, clampi(k, 0, Eco.HERO_KINDS.size() - 1))
	if hero_orig:
		var spec: Dictionary = Eco.HERO_KINDS[h.kind]
		h.as_original = true
		h.step_seconds = float(spec.speed) / Eco.HERO_FRAMES_PER_SECOND
		h.hit_seconds = Eco.HERO_BLOW_SECONDS + float(spec.get("wait", 0)) / Eco.HERO_FRAMES_PER_SECOND
		if not _party_seen.has(h.wave):
			_party_seen[h.wave] = {}
		h.seen = _party_seen[h.wave]          # one map for the heroes of a wave
		h.skills_on = hero_skills             # ECO-032
		if hero_pool and h.kind < Eco.HERO_TIER.size():   # ECO-034
			h.skills = Rules.hero_pool_skills(h.job, Eco.HERO_TIER[h.kind])
	if hero_colors and h.kind < Eco.HERO_MAIN.size():       # ART-010
		h.wear(Eco.HERO_MAIN[h.kind], Eco.HERO_TIER[h.kind])
	_next_hero += 1
	h.swung.connect(_on_hero_swung)
	h.fell.connect(_on_hero_fell)
	h.left.connect(_on_hero_left)
	h.grabbed.connect(_on_hero_grabbed)
	h.took.connect(_on_hero_took)
	h.fuse_out.connect(_on_hero_fuse_out)
	h.gone.connect(_on_hero_gone)
	heroes.append(h)
	counts.hero_in += 1
	fx.ring(h.position, Color("e8edf2"), 8.0, 40.0, 0.5)
	_mark("hero", "the first hero comes in at %s" % at)
	if _log:
		print("[eco] t=%.2f hero %d (kind %d) comes in at %s: hp %d, attack %d, defence %d, carrying %d" % [sim_time, h.uid, h.kind, at, h.hp, h.atk, h.def, h.nutrient])
	return h


## The heroes of wave `n` (1 .. Eco.HERO_WAVES.size()) of the original's story come in one after the
## other. Returns how many.
func send_wave(n: int) -> int:
	if hero_entry().x < 0:
		return 0
	var who: Array = Eco.HERO_WAVES[clampi(n, 1, Eco.HERO_WAVES.size()) - 1]
	var wave := _open_wave(who.size())
	for i in who.size():
		_hero_queue.append([sim_time + _entry_delay(i), who[i], wave])
	return who.size()


## ECO-030. Seconds after a wave is called that its `i`-th hero comes in: on frames 3, 45 and
## 90 of 30 a second as in the original; one every Eco.HERO_WAVE_GAP with the old rules.
func _entry_delay(i: int) -> float:
	if not hero_orig:
		return Eco.HERO_WAVE_GAP * i
	var f: Array[int] = Eco.HERO_ENTRY_FRAMES
	var frames: int = f[i] if i < f.size() else f[f.size() - 1] + 45 * (i - f.size() + 1)
	return frames / Eco.HERO_FRAMES_PER_SECOND


func heroes_present() -> int:
	var n := 0
	for h in heroes:
		n += 1 if h.present else 0
	return n


## A hero on `c` or right beside it, or null.
func hero_near(c: Vector2i) -> Node2D:
	for h in heroes:
		if h.present and h.disguise == 0 and absi(h.cell.x - c.x) + absi(h.cell.y - c.y) <= 1:      # ECO-032: not a disguised one
			return h
	return null


## `ahead` is the cell the moss is about to step onto. In the draft it fights any hero in
## reach; in the second round only a hero standing in its way.
func _moss_fights(s: Node2D, ahead: Vector2i) -> bool:
	if heroes.is_empty() or fight_mode == 2:
		return false
	if fight_mode == 0:
		return hero_near(s.cell) != null
	if ahead == s.cell:
		return false
	for h in heroes:
		if h.present and h.disguise == 0 and h.cell == ahead:
			return true
	return false


func _unit_fights(a: Node2D) -> bool:
	return not heroes.is_empty() and hero_near(a.cell) != null


func _burrower_foe(b: Node2D) -> Dictionary:
	if heroes.is_empty():
		return {}
	var at: Array[Vector2i] = []
	for h in heroes:
		if h.present and h.disguise == 0:
			at.append(h.cell)
	return Rules.ambush(b.cell, grid, at)


func _burrower_foe_near(b: Node2D) -> bool:
	return not heroes.is_empty() and hero_near(b.cell) != null


## ECO-036. The way to the open cell beside its block that a hero is within
## Eco.BURROWER_ALERT_SIGHT tunnel steps of: the side of the nearest hero. ZERO for none.
func _burrower_foe_sense(b: Node2D) -> Vector2i:
	var best := Vector2i.ZERO
	if heroes.is_empty():
		return best
	var least := 999
	for d: Vector2i in Rules.burrower_windows(b.cell, grid):
		var near: Dictionary = Rules.cells_within(b.cell + d, Eco.BURROWER_ALERT_SIGHT, grid)
		for h in heroes:
			if h.present and h.disguise == 0 and near.has(h.cell) and int(near[h.cell]) < least:
				least = int(near[h.cell])
				best = d
	return best


## Everything a hero's blow on cell `c` lands on: crawling mosses and ant units standing there,
## and a tier-three creature out in the tunnel there or with its head out on that cell.
func hero_foes_at(c: Vector2i) -> Array[Node2D]:
	var out: Array[Node2D] = []
	if not grid.is_open(c):
		return out
	if fight_mode != 2:
		for s in mosses:
			if s.alive and s.cell == c:
				out.append(s)
	for a in ants:
		if a.alive and a.cell == c:
			out.append(a)
	for b in burrowers:
		var at: Variant = b.reach_cell()
		if at != null and at == c:
			out.append(b)
	return out


## The cell a hero hits next, looked for in the order its own, up, left, right, down. In the
## draft: the first with anything on it. In the second round (ECO-021): the first that is the
## cell it is about to step onto and has something on it, or holds a creature fighting it.
## null with nothing to hit.
func _hero_target(h: Node2D) -> Variant:
	for d in Eco.HERO_STRIKE_ORDER:
		var c: Vector2i = h.cell + d
		var foes := hero_foes_at(c)
		if foes.is_empty():
			continue
		if fight_mode != 1 or (c == h.ahead and c != h.cell):
			return c
		for t in foes:
			if _fighting(t):
				return c
	return null


## ECO-029. One blow: the original's code (+1, never under 1) or the fan wiki's (+2, never
## under 2), by `hero_orig`.
func _damage(atk: int, def: int) -> int:
	return Rules.damage_code(atk, def) if hero_orig else Rules.damage(atk, def)


## ECO-029, fight mode 3. The cell a hero steps onto next to go after a creature: one on a
## cell it looks at (`_sees_prey`: since ECO-039 the cells of its job's shape; before, and with
## that switched off, the 15 x 9 block around it) that scores over Eco.HERO_CHASE_BASE for it -
## the highest score, then the nearest. null with none. (Called with nothing in reach to hit.)
func _hero_chase(h: Node2D) -> Variant:
	if fight_mode != 3 or h.disguise > 0:
		return null
	var prey: Array = []                # [cell, attack]
	for s in mosses:
		if s.alive:
			prey.append([s.cell, Rules.level_stat("moss", s.level, "atk")])
	for a in ants:
		if a.alive:
			prey.append([a.cell, Rules.level_stat("ant", a.level, "atk") * a.members])
	for b in burrowers:
		var at: Variant = b.reach_cell()
		if at != null:
			prey.append([at, Rules.level_stat("t3", b.level, "atk")])
	if prey.is_empty():
		return null
	var reach := Rules.hero_reach(h.cell, grid, Eco.HERO_SIGHT_STEPS, h.order)
	var best := Eco.HERO_CHASE_BASE
	var best_dist := 0
	var to: Variant = null
	for p: Array in prey:
		var c: Vector2i = p[0]
		if not _sees_prey(h, c, reach):
			continue
		var score := Rules.hero_chase_score(int(p[1]), h.def)
		var far: int = reach.dist[c]
		if score > best or (to != null and score == best and far < best_dist):
			best = score
			best_dist = far
			to = h.cell + reach.first[c]
	return to


## ECO-039. Hero `h` looks at cell `c` for a creature to go after: it can walk there within
## its sight steps (`reach`: Rules.hero_reach from its cell), and the cell is in the shape of
## its job for the way it faces (Rules.hero_sight). With `hero_sight_job` off, or for a hero on
## the old rules: anywhere in the 15 x 9 block around it instead of the shape, as before.
func _sees_prey(h: Node2D, c: Vector2i, reach: Dictionary) -> bool:
	if not reach.first.has(c):
		return false
	if hero_sight_job and h.as_original:
		return Rules.hero_sight(h.job, h.dir).has(c - h.cell)
	return absi(c.x - h.cell.x) <= Eco.HERO_SIGHT_HALF.x and absi(c.y - h.cell.y) <= Eco.HERO_SIGHT_HALF.y


## ECO-029. The cell a hero steps onto next to follow the others of its wave, or null.
func _hero_follow(h: Node2D) -> Variant:
	var trails: Array = []
	for o in heroes:
		if o != h and o.present and o.wave == h.wave:
			trails.append(o.crumb)
	if trails.is_empty():
		return null
	if h.as_original:
		return Rules.hero_follow_code(h.cell, grid, h.order, int(h.crumb.get(h.cell, -1)), trails)       # ECO-031
	return Rules.hero_follow(h.cell, grid, h.order, trails)


## ECO-031. Every hero in the map stands at the entrance with nothing to do: the map the
## heroes share and every trail are wiped, nobody is the finder, and all search again from
## nothing, one after the other.
func _search_again_when_all_wait() -> void:
	var waiting: Array[Node2D] = []
	for h in heroes:
		if not h.present:
			continue
		if not h.as_original or h.mode != Hero.Mode.ENTRANCE:
			return
		waiting.append(h)
	if waiting.is_empty():
		return
	lord_finder = null
	for w: int in _party_seen:
		(_party_seen[w] as Dictionary).clear()
	for i in waiting.size():
		waiting[i].seen.clear()
		waiting[i].search_again(Eco.HERO_RESTART_GAP * i)
	_say("勇者都退回了入口，还没找到魔王：全队从头再探一遍")
	if _log:
		print("[eco] t=%.2f all %d heroes stand at the entrance: the party searches again from nothing" % [sim_time, waiting.size()])


# ------------------------------------------------------------------ the overlord (ECO-030)

func lord_on_map() -> bool:
	return lord_cell.x >= 0


## Puts the overlord on open cell `c`, or takes him off the map when he stands there already.
## Only while no hero is in. Returns "" when done, else why not (for the notice line).
func place_lord(c: Vector2i) -> String:
	if lost:
		return "这一局已经输了：先按 [R] 重来"
	if not between_waves():
		return "有勇者在场时不能挪魔王"
	if c == lord_cell:
		lord_cell = Vector2i(-1, -1)
		lord_home = lord_cell
		lord_finder = null
		_lord_sync()
		return ""
	if not grid.is_open(c):
		return "魔王只能放在挖开的通道格里"
	var entry := hero_entry()
	if c == entry:
		return "魔王不能放在入口那一格"
	var reach := Rules.hero_reach(entry, grid, grid.cols * grid.rows, Eco.N4)
	if not reach.dist.has(c):
		return "魔王要放在从入口走得到的地方"
	lord_cell = c
	lord_home = c
	lord_finder = null
	_lord_sync()
	if _log:
		print("[eco] t=%.2f the overlord is put on %s, %d steps from the entrance" % [sim_time, c, reach.dist[c]])
	return ""


func _lord_at_mouse() -> void:
	var c := Spec.cell_of(_world.get_local_mouse_position() / Spec.CELL_PX)
	var had := lord_cell == c
	var why := place_lord(c)
	if why != "":
		_say(why)
	elif had:
		_say("魔王收起来了：没有魔王时，勇者探完就自己走出去")
	else:
		_say("魔王放在 %s：勇者看见了会把他扛回入口，扛到入口这一局就输了；对着他再按 [B] 收起来" % c)


func _lord_sync() -> void:
	if _lord == null:
		return
	_lord.visible = lord_cell.x >= 0 and not lost
	if _lord.visible:
		_lord.position = Spec.center(lord_cell) * Spec.CELL_PX
		_lord.queue_redraw()


## A placeholder drawn in code (no art yet): a horned figure in a cloak.
func _draw_lord() -> void:
	var o := Vector2(0, -5.0 if lord_carrier != null else 0.0)      # lifted while he is carried
	var dark := Color("1c1424")
	_lord.draw_rect(Rect2(o + Vector2(-11, -6), Vector2(22, 28)), dark)
	_lord.draw_rect(Rect2(o + Vector2(-9, -4), Vector2(18, 24)), Color("6b2f8f"))
	_lord.draw_rect(Rect2(o + Vector2(-2, -4), Vector2(4, 24)), Color("3d1a57"))
	_lord.draw_colored_polygon(PackedVector2Array([o + Vector2(-9, -19), o + Vector2(-13, -31), o + Vector2(-4, -22)]), Color("e8d9a0"))
	_lord.draw_colored_polygon(PackedVector2Array([o + Vector2(9, -19), o + Vector2(13, -31), o + Vector2(4, -22)]), Color("e8d9a0"))
	_lord.draw_circle(o + Vector2(0, -14), 9.5, dark)
	_lord.draw_circle(o + Vector2(0, -14), 8.0, Color("b9a7d6"))
	_lord.draw_circle(o + Vector2(-3, -15), 1.6, Color("d8342c"))
	_lord.draw_circle(o + Vector2(3, -15), 1.6, Color("d8342c"))


## What the overlord is to hero `h` right now (hero.gd `overlord_at`): null when he is not
## this hero's to take - none on the map, somebody carrying him, another hero found him
## first, or out of this hero's sight; the hero's own cell when it stands on his cell or
## right beside it and takes him up; else the cell to step onto next on the way to him. The
## first hero to see him is the finder, and the finder knows the way from anywhere.
func _hero_lord(h: Node2D) -> Variant:
	if lord_cell.x < 0 or lord_carrier != null or lost:
		return null
	if lord_finder != null and (not is_instance_valid(lord_finder) or not lord_finder.present):
		lord_finder = null
	if lord_finder != null and lord_finder != h:
		return null
	var gap := absi(lord_cell.x - h.cell.x) + absi(lord_cell.y - h.cell.y)
	var reach := {}
	if gap > 1:
		var known: bool = lord_finder == h
		reach = Rules.hero_reach(h.cell, grid, grid.cols * grid.rows if known else Eco.HERO_SIGHT_STEPS, h.order)
		if not reach.first.has(lord_cell):
			return null
		if not known and (absi(lord_cell.x - h.cell.x) > Eco.HERO_SIGHT_HALF.x or absi(lord_cell.y - h.cell.y) > Eco.HERO_SIGHT_HALF.y):
			return null
	if lord_finder != h:
		lord_finder = h
		fx.ring(h.position, Color("d8342c"), 8.0, 52.0, 0.6)
		_say("勇者发现魔王了！只有发现的这一个会去扛他")
		if _log:
			print("[eco] t=%.2f hero %d (kind %d) at %s sees the overlord on %s" % [sim_time, h.uid, h.kind, h.cell, lord_cell])
	if gap <= 1:
		return h.cell
	return h.cell + reach.first[lord_cell]


func _on_hero_grabbed(h: Node2D) -> void:
	lord_carrier = h
	lord_finder = h
	fx.ring(Spec.center(lord_cell) * Spec.CELL_PX, Color("d8342c"), 8.0, 60.0, 0.7)
	_say("魔王被勇者扛起来了！他会沿来路退回入口：在路上拦住他")
	if _log:
		print("[eco] t=%.2f hero %d (kind %d) at %s takes the overlord up from %s, %d steps into its trail" % [sim_time, h.uid, h.kind, h.cell, lord_cell, h.crumb.get(h.cell, 0)])
	_lord_sync()


## The carrier is back at the entrance: the run is lost. Nothing is settled - except in a
## dungeon (ECO-037), where the wave settles with every part 0 and the dungeon's result follows.
func _on_hero_took(h: Node2D) -> void:
	lost = true
	_lord_sync()
	_say("魔王被带走了：这一局输了。按 [R] 重来" if dungeon < 0 else "魔王被带走了：这一关输了")
	if _log:
		print("[eco] t=%.2f hero %d (kind %d) carries the overlord out at %s: the run is lost" % [sim_time, h.uid, h.kind, h.cell])
	if dungeon >= 0:
		_dungeon_lost()
	elif _quit_after >= 0.0:
		_quit_after = sim_time            # a measuring run ends here
	elif not _selftest and _lose_panel != null:
		_lose_panel.visible = true


## It is busy hitting a hero right now.
func _fighting(t: Node2D) -> bool:
	if t.get_script() == Moss:
		return t.phase == Moss.Phase.FIGHT
	if t.get_script() == Ant:
		return t.phase == Ant.Phase.FIGHT
	return t.phase == Burrower.Phase.FIGHT or t.phase == Burrower.Phase.SNAP


func _on_hero_swung(h: Node2D, at: Vector2i) -> void:
	if h.skills_on and h.magic:            # ECO-032: a wizard's blow is a bolt from its own cell
		var way: Vector2i = at - h.cell if at != h.cell else h.dir
		bolts.append({"cell": h.cell, "dir": way, "magic": h.atk, "owner": h, "wait": 0.0, "fresh": true})
		return
	fx.ring(Spec.center(at) * Spec.CELL_PX, Color("e8edf2"), 4.0, 22.0, 0.25)
	for t in hero_foes_at(at):
		if t.get_script() == Moss:
			var got: int = t.bitten(_blow(h, t, "moss"))
			t.flinch()
			if got >= 0:
				_return_to_soil(t.cell, t.position, got, "slain(moss %d at %d,%d)" % [t.uid, t.cell.x, t.cell.y])
				counts.slain_moss += 1
				h.kills += 1
		elif t.get_script() == Ant:
			var before: int = t.members
			t.hurt(_blow(h, t, "ant"))
			counts.slain_ants += before - (t.members if t.alive else 0)
			h.kills += 0 if t.alive else 1
		else:
			t.hurt(_blow(h, t, "t3"))
			h.kills += 0 if t.alive else 1


func _hurt_hero(h: Node2D, damage: int, by: String) -> void:
	hero_damage[by] = int(hero_damage.get(by, 0)) + damage
	h.hurt(damage)


func _on_moss_struck(s: Node2D) -> void:
	var h := hero_near(s.cell)
	if h != null and fight_mode != 2:
		_hurt_hero(h, _damage(Rules.level_stat("moss", s.level, "atk"), h.def), "moss")


func _on_ant_struck(a: Node2D) -> void:
	var h := hero_near(a.cell)
	if h != null:
		_hurt_hero(h, _damage(Rules.level_stat("ant", a.level, "atk") * a.members, h.def), "ants")      # the unit's ants hit as one blow


## `times` over 1 is the blow it bursts out of the wall with. Biting from the wall it reaches
## only the cell its head is out on; out in the tunnel, its own cell and the ones beside it.
func _on_burrower_struck(b: Node2D, times: int) -> void:
	var h: Node2D = null
	if b.in_soil:
		for x in heroes:
			if x.present and x.disguise == 0 and x.cell == b.cell + b.face:
				h = x
	else:
		h = hero_near(b.cell)
	if times > 1:
		counts.t3_strikes += 1
		_mark("strike", "the first tier-three creature bursts out at a hero at %s" % b.cell)
	if h == null:
		return
	if not b.in_soil and h.cell != b.cell:
		b.dir = h.cell - b.cell
	if times > 1 and hunter and _warp == 1:
		fx.spark((b.position + h.position) * 0.5 + Vector2(0, -6))       # ECO-035
	_hurt_hero(h, _damage(Rules.level_stat("t3", b.level, "atk") * times, h.def), "tier3 strike" if times > 1 else "tier3")
	if times > 1 and hunter and h.alive and not h.scared:
		h.scared = true                         # once for each hero that comes in (the user, 2026-12-13)
		h.stun(Eco.BURROWER_HUNTER_SCARE)       # ECO-035: the fright of it coming out of the wall
		counts.t3_scares = int(counts.get("t3_scares", 0)) + 1
		if _log:
			print("[eco] t=%.2f creature %d bursts out at %s: hero %d is stunned for %.1f s" % [sim_time, b.uid, b.cell, h.uid, Eco.BURROWER_HUNTER_SCARE])


## It leaves what it brought in the soil around it; that much is new to the map.
func _on_hero_fell(h: Node2D) -> void:
	var share: int = int(floor(h.nutrient / 2.0)) if hero_orig else h.nutrient      # ECO-029: half of it, as in the original
	var placed := Rules.hero_scatter(h.cell, share, grid)
	initial_total += placed
	hero_brought += placed
	counts.hero_fell += 1
	if h == lord_carrier or h == lord_finder:          # ECO-030: the overlord is anybody's to find again
		var carried := h == lord_carrier
		lord_carrier = null
		lord_finder = null
		if carried:
			for o in heroes:
				if o != h and o.present:
					o.rouse()
			_say("扛着魔王的勇者倒下了：魔王留在 %s" % lord_cell)
			if _log:
				print("[eco] t=%.2f the hero carrying the overlord falls; he stays on %s" % [sim_time, lord_cell])
		_lord_sync()
	fx.ring(h.position, Color("ffd76a"), 8.0, 46.0, 0.6)
	_mark("hero_fell", "the first hero falls at %s" % h.cell)
	if _log:
		print("[eco] t=%.2f hero %d (kind %d) falls at %s after %.0f s, %d steps (%d back), %d cells seen, %d blows, %d kills: %d of its %d points land in the soil" % [
			sim_time, h.uid, h.kind, h.cell, h.age, h.steps, h.back_steps, h.seen.size(), h.blows, h.kills, placed, h.nutrient])
	_hero_out(h)


func _on_hero_left(h: Node2D) -> void:
	counts.hero_left += 1
	_mark("hero_left", "the first hero walks out again")
	if _log:
		print("[eco] t=%.2f hero %d (kind %d) leaves after %.0f s, %d steps (%d back), %d cells seen, %d blows, %d kills, hp %d of %d" % [
			sim_time, h.uid, h.kind, h.age, h.steps, h.back_steps, h.seen.size(), h.blows, h.kills, h.hp, h.hp_max])
	_hero_out(h)


func _on_hero_gone(h: Node2D) -> void:
	heroes.erase(h)
	h.queue_free()


# ------------------------------------------------------------------ fighting spirit and skills (ECO-032)

func _clear_skill_things() -> void:
	torches.clear()
	fires.clear()
	whirls.clear()
	bolts.clear()
	barrels.clear()
	_clear_traps()
	if _skill_layer != null:
		_redraw_skill_things()


## How many creatures a hero counts on cell `c`: an ant unit counts as its ants.
func _foe_count(c: Vector2i) -> int:
	var n := 0
	for t in hero_foes_at(c):
		n += t.members if t.get_script() == Ant else 1
	return n


## Creatures on the square of `half` cells each way round `c` (the hero's own cell too).
func _foes_round(c: Vector2i, half: int) -> int:
	var n := 0
	for dy in range(-half, half + 1):
		for dx in range(-half, half + 1):
			n += _foe_count(c + Vector2i(dx, dy))
	return n


## Everything on cell `at` takes a blow with a physical and a magic part, each against the
## creature's own defence of that kind. `h`: the hero it counts for (may be gone). Returns
## how many it struck; `only_one` stops after the first.
func _strike_cell(h: Variant, at: Vector2i, phys: int, magic: int, only_one := false) -> int:
	var n := 0
	for t in hero_foes_at(at):
		_strike_foe(h, t, phys, magic)
		n += 1
		if only_one:
			break
	return n


## Creature `t` takes such a blow. Returns whether it killed it.
func _strike_foe(h: Variant, t: Node2D, phys: int, magic: int) -> bool:
	var by: Node2D = h if h != null and is_instance_valid(h) else null
	var tribe := "moss" if t.get_script() == Moss else ("ant" if t.get_script() == Ant else "t3")
	var dmg := Rules.damage_parts(phys, Rules.level_stat(tribe, t.level, "def"), magic, Rules.level_stat(tribe, t.level, "res"))
	var slain := false
	if tribe == "moss":
		var got: int = t.bitten(dmg)
		t.flinch()
		if got >= 0:
			_return_to_soil(t.cell, t.position, got, "slain(moss %d at %d,%d)" % [t.uid, t.cell.x, t.cell.y])
			counts.slain_moss += 1
			slain = true
	elif tribe == "ant":
		var before: int = t.members
		t.hurt(dmg)
		counts.slain_ants += before - (t.members if t.alive else 0)
		slain = not t.alive
	else:
		t.hurt(dmg)
		slain = not t.alive
	if slain and by != null:
		by.kills += 1
	return slain


## hero.gd `bolt_at`: the way a wizard shoots along a line, or null.
func _hero_bolt(h: Node2D) -> Variant:
	return Rules.hero_bolt_line(h.cell, grid, h.order, _foe_count)


## The overlord is where hero `h` can see him: nobody carrying him, inside its sight block
## and within its sight steps along the tunnels.
func _lord_in_sight(h: Node2D) -> bool:
	if lord_cell.x < 0 or lord_carrier != null or lost:
		return false
	if absi(lord_cell.x - h.cell.x) > Eco.HERO_SIGHT_HALF.x or absi(lord_cell.y - h.cell.y) > Eco.HERO_SIGHT_HALF.y:
		return false
	return lord_cell == h.cell or Rules.hero_reach(h.cell, grid, Eco.HERO_SIGHT_STEPS, h.order).first.has(lord_cell)


## hero.gd `skill_at`: the hero's skills in the original's order; the first it knows that it
## can use and whose own condition holds is used. Returns its name, "" with none.
func _hero_skill(h: Node2D) -> String:
	for s: String in Eco.SKILL_ORDER:
		if not h.skills.has(s):
			continue
		if h.disguise > 0 and Eco.SKILL_NOT_DISGUISED.has(s):
			continue
		if Eco.TRAP_SKILLS.has(s) and not hero_traps:
			continue
		var level: int = h.skills[s]
		if not Rules.hero_skill_ready(s, level, h.morale, h.morale_plus, h.mp, int(h.cool.get(s, 0))):
			continue
		if not _skill_does(h, s, Eco.SKILLS[s][level - 1], level):
			continue
		var before: int = h.morale
		h.used(s)
		skill_counts[s] = int(skill_counts.get(s, 0)) + 1
		fx.ring(h.position, Color("f2c14e"), 8.0, 44.0, 0.45)
		_say("%s 用了「%s」（鬥志 %d → %d，MP 剩 %d）" % [Eco.HERO_KINDS[h.kind].name, Eco.SKILL_NAMES[s], before, h.morale, h.mp])
		if _log:
			print("[eco] t=%.2f hero %d (kind %d) at %s uses %s level %d: spirit %d -> %d, mp %d, hp %d of %d" % [sim_time, h.uid, h.kind, h.cell, s, level, before, h.morale, h.mp, h.hp, h.hp_max])
		_redraw_skill_things()
		return s
	return ""


## Nothing in sight for hero `h` to fight: nothing in reach and nothing to go after.
func _calm(h: Node2D) -> bool:
	return _hero_target(h) == null and _hero_chase(h) == null


## Skill `s` of hero `h`: when its own condition holds it does what it does (all but the
## hero's own cost) and returns true.
func _skill_does(h: Node2D, s: String, row: Dictionary, level: int) -> bool:
	match s:
		"tornado":
			var best := -1
			var way := 0
			var total := 0
			for i in Eco.DIR4.size():
				var n := _foe_count(h.cell + Eco.DIR4[i])
				total += n
				if n > best:
					best = n
					way = i
			if total < 2:
				return false
			whirls.append({"w": Rules.tornado_new(h.cell, way, int(row.extra)), "magic": int(row.magic), "owner": h, "wait": Eco.TORNADO_FIRST / Eco.HERO_FRAMES_PER_SECOND})
			return true
		"volcano":
			var facing := Eco.DIR4.find(h.dir)
			if facing < 0:
				return false
			var seen_n := 0
			for off: Vector2i in Eco.VOLCANO_SHAPE[facing]:
				seen_n += _foe_count(h.cell + off)
			if seen_n < 2:
				return false
			_new_fire(h.cell, h.dir, int(row.extra), int(row.magic), h, {})
			return true
		"spin":
			var beside := 0
			for d in Eco.DIR4:
				beside += _foe_count(h.cell + d)
			if beside < 2:
				return false
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if dx != 0 or dy != 0:
						var c: Vector2i = h.cell + Vector2i(dx, dy)
						if _strike_cell(h, c, h.blow_power(int(row.phys)), 0) > 0:
							fx.ring(Spec.center(c) * Spec.CELL_PX, Color("e8edf2"), 4.0, 22.0, 0.25)
			return true
		"bomb":
			if h.bomb_rest > 0 or h.mode == Hero.Mode.CHASE or _foes_round(h.cell, 2) < 2:
				return false
			# ECO-033: with a clip of its own for it (the hunter), the barrel shows once it stands on the floor
			barrels.append({"cell": h.cell, "owner": h, "phys": int(row.phys), "magic": int(row.magic), "shown_at": sim_time + h.place_delay(s)})
			h.bomb_turns = Eco.BOMB_TURNS
			h.bomb_rest = Eco.BOMB_REST
			return true
		"disguise":
			if h.disguise > 0 or h.mode == Hero.Mode.CHASE or h.hp * 100 > h.hp_max * Eco.DISGUISE_HP_PERCENT:
				return false
			if _foes_round(h.cell, 2) > 0 or _lord_in_sight(h):
				return false
			h.disguise = level
			h.safe_turns = Eco.DISGUISE_SAFE
			return true
		"drain":
			if h.hp * 100 > h.hp_max * Eco.DRAIN_HP_PERCENT:
				return false
			for d in Eco.DIR4:
				if _strike_cell(h, h.cell + d, h.blow_power(int(row.phys)), 0, true) > 0:
					fx.ring(Spec.center(h.cell + d) * Spec.CELL_PX, Color("e0584a"), 4.0, 26.0, 0.3)
					h.heal(h.hp_max * int(row.magic) / 100.0)
					return true
			return false
		"heal":
			if not _calm(h):
				return false
			for o in heroes:
				if o.present and o.hp * 100 <= o.hp_max * Eco.HEAL_HP_PERCENT:
					o.heal(int(row.magic) + h.atk)
					fx.ring(o.position, Color("7fd67a"), 6.0, 40.0, 0.5)
					return true
			return false
		"boost":
			if not _calm(h):
				return false
			var any := false
			for o in heroes:
				if o.present and o.skills_on and o.add_boost():
					any = true
					fx.ring(o.position, Color("ff8a3d"), 6.0, 40.0, 0.5)
			return any
		"torch":
			if h.cell.y - h.entry.y < Eco.TORCH_ROWS or not _calm(h):
				return false
			if grid.is_open(h.cell + Vector2i(0, 1)):
				return false                  # ours (the user, 2026-12-10): a torch stands on a floor, not in a shaft
			for c in torches:
				if absi(c.x - h.cell.x) + absi(c.y - h.cell.y) < Eco.TORCH_GAP:
					return false
			torches.append(h.cell)
			return true
		"stakes", "jaw":
			# ECO-033 (ours; the conditions are the AI's first values, see eco_spec.gd)
			if h.mode == Hero.Mode.CHASE or h.cell.y - h.entry.y < Eco.TRAP_ROWS or not _calm(h):
				return false
			if torches.has(h.cell) or grid.is_open(h.cell + Vector2i(0, 1)):
				return false                  # a trap stands on a floor: not in a shaft, where the cell below is open
			for b: Dictionary in barrels:
				if b.cell == h.cell:
					return false
			for t: Dictionary in traps:
				if absi(t.cell.x - h.cell.x) + absi(t.cell.y - h.cell.y) < Eco.TRAP_GAP:
					return false
			_set_trap(s, h.cell, row, h, h.place_delay(s))
			return true
	return false


## A fire of a volcano on `c`, burning towards `d` with `steps` more steps in it. `lit` is
## shared by the fires of one casting: where it has lit one with how many steps, so the same
## cell is not lit twice over.
func _new_fire(c: Vector2i, d: Vector2i, steps: int, magic: int, owner: Variant, lit: Dictionary) -> void:
	if not grid.is_open(c):
		return
	lit[[c, steps]] = true
	fires.append({"cell": c, "dir": d, "steps": steps, "magic": magic, "owner": owner, "age": 0.0, "hits": 0, "spread": false, "lit": lit})


## The fuse of hero `h`'s barrel has run out: every barrel it set goes off, striking every
## creature on the 3 x 3 round it with both parts.
func _on_hero_fuse_out(h: Node2D) -> void:
	for b: Dictionary in barrels.duplicate():
		if b.owner != h:
			continue
		barrels.erase(b)
		var c: Vector2i = b.cell
		fx.ring(Spec.center(c) * Spec.CELL_PX, Color("ff8a3d"), 10.0, 96.0, 0.5)
		var struck := 0
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				struck += _strike_cell(h, c + Vector2i(dx, dy), int(b.phys), int(b.magic))
		if _log:
			print("[eco] t=%.2f the barrel of hero %d goes off on %s: %d struck" % [sim_time, h.uid, c, struck])
	_redraw_skill_things()


# ------------------------------------------------------------------ the hunters' traps (ECO-033)

## A trap of `kind` on cell `c` with the numbers of the skill row `row`. `owner`: the hero that
## set it, null for a staged one. It stands - shows and can go off - `delay` seconds from now.
func _set_trap(kind: String, c: Vector2i, row: Dictionary, owner: Variant, delay := 0.0) -> void:
	var node: AnimatedSprite2D = TRAP_SCENES[kind].instantiate()
	node.process_mode = Node.PROCESS_MODE_DISABLED       # posed from here, on the simulation's clock
	node.position = (Spec.center(c) + Vector2(0, TRAP_FLOOR_Y)) * Spec.CELL_PX
	node.visible = false
	_trap_layer.add_child(node)
	traps.append({"kind": kind, "cell": c, "owner": owner, "phys": int(row.phys),
		"left": int(row.extra) if kind == "stakes" else 1, "hold": float(row.extra) if kind == "jaw" else 0.0,
		"caught": null, "hold_left": 0.0, "inside": {}, "node": node, "clip": "set", "t": 0.0,
		"shown_at": sim_time + delay, "fade": -1.0})
	trap_counts["set_" + kind] = int(trap_counts.get("set_" + kind, 0)) + 1
	if _log:
		print("[eco] t=%.2f a %s trap is set on %s%s: power %d, %s" % [sim_time, kind, c, "" if owner == null else " by hero %d" % owner.uid,
			int(row.phys), "lasts %d creatures" % int(row.extra) if kind == "stakes" else "holds %d s" % int(row.extra)])


## The trap standing on cell `c`, or null.
func _trap_on(c: Vector2i) -> Variant:
	for t: Dictionary in traps:
		if t.cell == c and t.fade < 0.0:
			return t
	return null


## Creatures out in the tunnel on a trap's cell, near enough to its centre to be on the trap.
func _trap_foes(c: Vector2i) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var centre := Spec.center(c)
	for f in hero_foes_at(c):
		if f.alive and f.pos.distance_to(centre) <= Eco.TRAP_REACH:
			out.append(f)
	return out


## A jaw trap holds this creature: the scene does not advance it, so it does not move, hit or eat.
func _trapped(n: Node2D) -> bool:
	return not trap_held.is_empty() and trap_held.has(n.get_instance_id()) and n.alive


func _tribe_name(f: Node2D) -> String:
	return "苔" if f.get_script() == Moss else ("蚂蚁" if f.get_script() == Ant else "三级魔物")


## What a jaw trap held goes free.
func _trap_let_go(t: Dictionary) -> void:
	if t.caught != null and is_instance_valid(t.caught):
		trap_held.erase(t.caught.get_instance_id())
	t.caught = null


func _drop_trap(t: Dictionary) -> void:
	_trap_let_go(t)
	if is_instance_valid(t.node):
		t.node.queue_free()
	traps.erase(t)


func _clear_traps() -> void:
	for t: Dictionary in traps.duplicate():
		_drop_trap(t)
	trap_held.clear()


## The player pulls out the trap on cell `c`. Returns whether there was one.
func _pull_trap(c: Vector2i) -> bool:
	var t: Variant = _trap_on(c)
	if t == null or sim_time < t.shown_at:
		return false
	trap_counts["pulled"] = int(trap_counts.get("pulled", 0)) + 1
	_say("拆掉了%s格上的%s%s" % [c, TRAP_NAMES[t.kind], "，夹着的魔物松开了" if t.caught != null else ""])
	if _log:
		print("[eco] t=%.2f the player pulls the %s trap on %s" % [sim_time, t.kind, c])
	fx.ring(Spec.center(c) * Spec.CELL_PX, Color("e8edf2"), 6.0, 30.0, 0.3)
	_drop_trap(t)
	return true


func _traps_advance(delta: float) -> void:
	for i in range(_trap_pending.size() - 1, -1, -1):          # --traps: staged ones, once their cell is open
		var want: Array = _trap_pending[i]
		if grid.is_open(want[1]) and _trap_on(want[1]) == null:
			_set_trap(want[0], want[1], Eco.SKILLS[want[0]][0], null)
			_trap_pending.remove_at(i)
	for t: Dictionary in traps.duplicate():
		if sim_time < t.shown_at:
			continue
		var node: AnimatedSprite2D = t.node
		node.visible = true
		t.t += delta
		if t.fade >= 0.0:                                      # used up: it fades away
			t.fade += delta
			node.modulate.a = clampf(1.0 - t.fade / Eco.TRAP_FADE_SECONDS, 0.0, 1.0)
			if t.fade >= Eco.TRAP_FADE_SECONDS:
				_drop_trap(t)
				continue
		elif t.kind == "stakes":
			# every creature that comes onto it takes the blow once and walks on
			var now := {}
			for f in _trap_foes(t.cell):
				var id := f.get_instance_id()
				now[id] = true
				if t.inside.has(id) or t.left <= 0:
					continue
				t.left -= 1
				var slain := _strike_foe(t.owner, f, t.phys, 0)
				_trap_count("hits_stakes", slain)
				t.clip = "worn_hit" if t.left <= 1 else "hit"
				t.t = 0.0
				fx.ring(node.position + Vector2(0, -10), Color("ead9a6"), 4.0, 20.0, 0.25)
				if _log:
					print("[eco] t=%.2f the stakes on %s hurt %s %d%s; %d left" % [sim_time, t.cell, _tribe_name(f), f.uid, " (killed)" if slain else "", t.left])
			t.inside = now
			if t.left <= 0 and t.t >= TRAP_CLIP_SECONDS.hit:
				trap_counts["used_up"] = int(trap_counts.get("used_up", 0)) + 1
				t.fade = 0.0
			elif t.clip.ends_with("hit") and t.t >= TRAP_CLIP_SECONDS[t.clip]:
				t.clip = "worn" if t.left <= 1 else "set"
		elif t.caught == null and t.clip == "set":
			# the first creature that comes onto it is struck and held
			var here := _trap_foes(t.cell)
			if not here.is_empty():
				var f: Node2D = here[0]
				var slain := _strike_foe(t.owner, f, t.phys, 0)
				_trap_count("caught", slain)
				t.clip = "spring"
				t.t = 0.0
				t.hold_left = t.hold
				node.reparent(_trap_front)             # shut, it is drawn over what it closed on
				if not slain:
					t.caught = f
					trap_held[f.get_instance_id()] = true
				fx.ring(node.position + Vector2(0, -12), Color("c4ccd6"), 6.0, 30.0, 0.3)
				_say("兽夹夹住了一只%s%s" % [_tribe_name(f), "，当场夹死" if slain else "，%d 秒内动不了" % int(t.hold)])
				if _log:
					print("[eco] t=%.2f the jaw trap on %s closes on %s %d%s" % [sim_time, t.cell, _tribe_name(f), f.uid, " (killed)" if slain else ", held %.0f s" % t.hold])
		else:
			# shut: it holds what it caught until the time is up, the creature dies or a predator takes it
			if t.clip == "spring" and t.t >= TRAP_CLIP_SECONDS.spring:
				t.clip = "sprung"
			t.hold_left -= delta
			var f: Variant = t.caught
			var gone: bool = f == null or not is_instance_valid(f) or not f.alive or f.get("held") == true
			if gone or t.hold_left <= 0.0:
				if not gone and _log:
					print("[eco] t=%.2f the jaw trap on %s lets %s %d go" % [sim_time, t.cell, _tribe_name(f), f.uid])
				_trap_let_go(t)
				if t.clip == "sprung":
					trap_counts["used_up"] = int(trap_counts.get("used_up", 0)) + 1
					t.fade = 0.0
		node.play_anim(StringName(t.clip), true)
		node.advance(t.t)


func _trap_count(key: String, slain: bool) -> void:
	trap_counts[key] = int(trap_counts.get(key, 0)) + 1
	if slain:
		trap_counts["slain"] = int(trap_counts.get("slain", 0)) + 1


## Bolts, fires and whirls move on; a hero that has stepped onto a torch gets its HP.
func _skills_advance(delta: float) -> void:
	_traps_advance(delta)
	_floor_sprites_sync()
	var fps: float = Eco.HERO_FRAMES_PER_SECOND
	var busy := not bolts.is_empty() or not fires.is_empty() or not whirls.is_empty()
	# a bolt strikes the cell it is on, then flies a cell on; soil ends it
	for b: Dictionary in bolts.duplicate():
		b.wait -= delta
		var guard := 0
		while b.wait <= 0.0 and guard < 64:
			guard += 1
			if not b.fresh:
				b.cell += b.dir
			b.fresh = false
			if not grid.is_open(b.cell) or b.dir == Vector2i.ZERO:
				bolts.erase(b)
				break
			_strike_cell(b.owner, b.cell, 0, int(b.magic))
			b.wait += Eco.BOLT_STEP_FRAMES / fps
	# a fire hits its cell every FIRE_HIT_EVERY frames from its first, spreads once, burns out
	for f: Dictionary in fires.duplicate():
		f.age += delta * fps
		while f.age >= 1.0 + Eco.FIRE_HIT_EVERY * f.hits and 1.0 + Eco.FIRE_HIT_EVERY * f.hits <= Eco.FIRE_FRAMES:
			f.hits += 1
			_strike_cell(f.owner, f.cell, 0, int(f.magic))
		if not f.spread and f.age >= Eco.FIRE_SPREAD_AT:
			f.spread = true
			if f.steps > 0:
				for c in Rules.fire_spread(f.cell, f.dir, grid):
					if not f.lit.has([c, f.steps - 1]):
						_new_fire(c, f.dir, f.steps - 1, f.magic, f.owner, f.lit)
		if f.age >= Eco.FIRE_FRAMES:
			fires.erase(f)
	# a whirl steps a cell at a time and strikes where it comes
	for w: Dictionary in whirls.duplicate():
		w.wait -= delta
		var guard := 0
		while w.wait <= 0.0 and guard < 64:
			guard += 1
			if not Rules.tornado_step(w.w, grid):
				whirls.erase(w)
				break
			_strike_cell(w.owner, w.w.cell, 0, int(w.magic))
			if w.w.count >= w.w.limit:
				whirls.erase(w)
				break
			w.wait += Eco.TORNADO_STEP / fps
	# torches: 1 % of its full HP to a hero each time it comes onto one
	if not torches.is_empty():
		for h in heroes:
			if not h.present or h.phase == Hero.Phase.WALK:
				continue
			if torches.has(h.cell):
				if h.torch_cell != h.cell:
					h.torch_cell = h.cell
					h.heal(h.hp_max / 100.0)
			else:
				h.torch_cell = Vector2i(-1, -1)
	if busy or not torches.is_empty() or not barrels.is_empty():
		_redraw_skill_things()


## What the heroes' skills leave flying in the map is drawn again (torches and barrels are sprites).
func _redraw_skill_things() -> void:
	if _skill_layer != null:
		_skill_layer.queue_redraw()


## A sprite standing on the floor of cell `c`, in the traps' layer.
func _floor_sprite(kind: String, c: Vector2i) -> AnimatedSprite2D:
	var node: AnimatedSprite2D = FLOOR_SCENES[kind].instantiate()
	node.process_mode = Node.PROCESS_MODE_DISABLED       # posed from here, on the simulation's clock
	node.position = (Spec.center(c) + Vector2(0, TRAP_FLOOR_Y)) * Spec.CELL_PX
	_trap_layer.add_child(node)
	return node


func _pose_loop(node: AnimatedSprite2D, kind: String) -> void:
	node.play_anim(FLOOR_LOOPS[kind][0], true)
	node.advance(fmod(sim_time, float(FLOOR_LOOPS[kind][1])))


## Torches and barrels: one sprite for each that stands, none for those gone. A barrel shows from the frame
## the hunter's `place` clip lets go of it.
func _floor_sprites_sync() -> void:
	if _trap_layer == null:
		return
	for c: Vector2i in _torch_nodes.keys():
		var node: Variant = _torch_nodes[c]
		if not is_instance_valid(node) or not torches.has(c):
			if is_instance_valid(node):
				node.queue_free()
			_torch_nodes.erase(c)
	for c in torches:
		if not _torch_nodes.has(c):
			_torch_nodes[c] = _floor_sprite("torch", c)
		_pose_loop(_torch_nodes[c], "torch")
	for i in range(_barrel_nodes.size() - 1, -1, -1):
		var pair: Array = _barrel_nodes[i]
		var stands: bool = is_instance_valid(pair[1]) and barrels.any(func(b: Dictionary) -> bool: return is_same(b, pair[0]))
		if not stands:
			if is_instance_valid(pair[1]):
				pair[1].queue_free()
			_barrel_nodes.remove_at(i)
	for b: Dictionary in barrels:
		if not _barrel_nodes.any(func(pair: Array) -> bool: return is_same(pair[0], b)):
			_barrel_nodes.append([b, _floor_sprite("barrel", b.cell)])
	for pair: Array in _barrel_nodes:
		pair[1].visible = sim_time >= float(pair[0].get("shown_at", 0.0))
		_pose_loop(pair[1], "barrel")


## What flies. Placeholders drawn in code (no art yet).
func _draw_skills() -> void:
	var px: float = Spec.CELL_PX
	for f: Dictionary in fires:
		var o: Vector2 = Spec.center(f.cell) * px
		var fade := clampf(1.0 - f.age / Eco.FIRE_FRAMES, 0.0, 1.0)
		_skill_layer.draw_circle(o, px * 0.42, Color(1.0, 0.35, 0.1, 0.25 + 0.5 * fade))
		_skill_layer.draw_circle(o + Vector2(0, -3), px * 0.22, Color(1.0, 0.85, 0.3, 0.3 + 0.6 * fade))
	for w: Dictionary in whirls:
		var o: Vector2 = Spec.center(w.w.cell) * px
		for i in 3:
			_skill_layer.draw_arc(o + Vector2(0, 8 - 9 * i), 6.0 + 5.0 * i, sim_time * 14.0 + i, sim_time * 14.0 + i + 4.4, 12, Color(0.75, 0.95, 0.9, 0.85), 2.5)
	for b: Dictionary in bolts:
		var o: Vector2 = Spec.center(b.cell) * px
		_skill_layer.draw_circle(o, 7.0, Color(0.7, 0.5, 1.0, 0.5))
		_skill_layer.draw_circle(o, 3.5, Color(0.95, 0.9, 1.0))


# ------------------------------------------------------------------ digging power and upgrades (ECO-024)

func _reset_dig_power() -> void:
	dig_power = dig_power_start
	dig_stats = DIG_STATS.duplicate()
	upgrade_log.clear()
	for tribe: String in tribe_level:
		tribe_level[tribe] = 1
	_waves.clear()
	_party_seen.clear()
	_wave_seq = 0
	_upgrade_pending = _upgrade_plan.duplicate()
	_upgrade_due.clear()
	_demo_hold = 0.0
	settling = 0
	_settle_info = {}
	_army_start = 0
	_wave_began = 0.0
	if _settle_panel != null:
		_settle_panel.visible = false


## A creature has just come into being: it is of the species its tribe is at now, and stays
## so. For the first species (always, with upgrades off) nothing is touched.
func _born(node: Node2D, tribe: String) -> void:
	var level: int = tribe_level[tribe] if upgrades_on else 1
	if level <= 1:
		return
	node.level = level
	node.hp = Rules.level_stat(tribe, level, "hp")
	node.hp_cap = Rules.level_stat(tribe, level, "cap")
	node.modulate = Eco.SPECIES_TINT[level - 1]       # placeholder: the same look in another colour
	dig_stats["born_" + tribe] += 1


## What a hero's blow takes from creature `t` of `tribe`: against its species' defence.
func _blow(h: Node2D, t: Node2D, tribe: String) -> int:
	return _damage(h.blow_power(), Rules.level_stat(tribe, t.level, "res" if h.magic else "def"))      # ECO-032: doubled by each layer of the boost


func _open_wave(n: int) -> int:
	_wave_seq += 1
	_waves[_wave_seq] = n
	return _wave_seq


## A hero has fallen or walked out. When it was the last of its wave, the wave is over.
func _hero_out(h: Node2D) -> void:
	if not _waves.has(h.wave):
		return
	_waves[h.wave] -= 1
	if _waves[h.wave] > 0:
		return
	_waves.erase(h.wave)
	_party_seen.erase(h.wave)
	if heroes_present() == 0:
		torches.clear()               # ECO-032 (the AI's): torches and barrels go with the wave
		barrels.clear()
		if not Eco.TRAP_STAYS:        # ECO-033 (the AI's): traps stay until used up or pulled
			_clear_traps()
	_wave_over(h.wave)


## No hero in the map and none of a wave still to come in.
func between_waves() -> bool:
	return heroes_present() == 0 and _hero_queue.is_empty()


## ECO-026. The army of what is alive, by tribe: every creature counts its species' value. A
## bud or a flower counts as the first moss species; an ant unit as one insect.
func army_by_tribe() -> Dictionary:
	var by := {"moss": 0, "ant": 0, "t3": 0}
	for s in mosses:
		if s.alive:
			by.moss += Rules.army_power("moss", s.level)
	by.moss += (count_alive(Plant.Stage.BUD) + count_alive(Plant.Stage.FLOWER)) * Rules.army_power("moss", 1)
	for a in ants:
		if a.alive:
			by.ant += Rules.army_power("ant", a.level)
	for b in burrowers:
		if b.alive:
			by.t3 += Rules.army_power("t3", b.level)
	return by


func army_total() -> int:
	var by := army_by_tribe()
	return by.moss + by.ant + by.t3


## ECO-028. Whole seconds the wave now running has taken: since the run began or since the
## last settlement (the original counts from the start of the wave's digging phase).
func wave_seconds() -> int:
	return int(floor(maxf(sim_time - _wave_began, 0.0)))


## Wave number `wave` of this run is over. As in the second original game (read from its code
## and recorded in play, 2026-11-28): first the upgrade screen, where upgrades are bought out of
## what is left of this wave's digging power - the stand-in player's orders at once; played by
## hand with upgrades on, the screen stays up and the simulation stands still until the player
## goes on. Then the wave is settled out of what remains: what is kept "x 1.2" + the army part
## + the time part becomes the new digging power (see _end_settlement; ECO-028, the formula of
## the original's code), so what was spent on upgrades is not multiplied. The original skips
## the upgrade screen after a dungeon's last wave: free play has no last wave; a dungeon being
## played (ECO-037) has one, and skips it there too.
func _wave_over(wave: int) -> void:
	dig_stats.waves_over += 1
	for e: Array in _upgrade_pending.duplicate():
		if e[0] < 0.0 and int(-e[0]) == wave:
			_upgrade_pending.erase(e)
			_upgrade_due.append(e[1])
	if not dig_power_on and not upgrades_on:
		return
	var by := army_by_tribe()
	var army: int = by.moss + by.ant + by.t3
	var bonus := Rules.army_bonus(wave, army, _army_start) if dig_power_on else 0
	var seconds := wave_seconds()
	var time_part := Rules.time_bonus(wave, seconds) if dig_power_on else 0
	_settle_info = {"wave": wave, "by": by, "army": army, "start": _army_start, "bonus": bonus, "seconds": seconds, "time": time_part, "left": dig_power, "spent": 0, "kept": dig_power, "next": -1}
	_army_start = army                  # the next wave begins from here
	_wave_began = sim_time
	settling = wave
	if upgrades_on and not _dungeon_last_wave():
		_buy_due()
		if not _selftest and _quit_after < 0.0 and _settle_panel != null:
			_settle_label.text = settlement_text()
			_fit_panel(_settle_panel, _settle_label)      # ECO-037: as tall as its text (it had grown a line past the panel)
			_settle_panel.visible = true
			return
	_end_settlement()


## The upgrade screen closes, the wave is settled out of what is left after the upgrades, and
## the simulation goes on - in a dungeon (ECO-037) once the wave's own screen has been seen.
func _end_settlement() -> void:
	var settled := {}
	if settling != 0 and not _settle_info.is_empty():
		var info := _settle_info
		settled = info
		if dig_power_on:
			var kept := dig_power
			dig_power = Rules.next_dig_power(kept, info.bonus, info.time)
			dig_stats.earned += dig_power - kept
			info.kept = kept
			info.next = dig_power
			_say("第 %d 波结算：升级花掉 %d 以后剩下的 %d × 1.2 ＝ %d，加军力奖励 %d（军力 %d，这一波增加 %d），加时间奖励 %d（用时 %d 秒），现在的挖掘力 %d" % [info.wave, info.spent, kept, Rules.dig_kept(kept), info.bonus, info.army, maxi(info.army - info.start, 0), info.time, info.seconds, dig_power])
		if _log:
			print("[eco] t=%.2f wave %d is over: army %d (%s), %d when it began; took %d s; left %d, upgrades %d, kept %d x 1.2 = %d + army bonus %d + time bonus %d = digging power %d" % [sim_time, info.wave, info.army, info.by, info.start, info.seconds, info.left, info.spent, info.kept, Rules.dig_kept(info.kept), info.bonus, info.time, dig_power if dig_power_on else -1])
	settling = 0
	if _settle_panel != null:
		_settle_panel.visible = false
	if dungeon >= 0 and not settled.is_empty():
		_dungeon_settled(settled)


## One line of the settlement screen for a tribe: what is born now, what would be, the price.
func _settle_line(tribe: String, key: String) -> String:
	var level: int = tribe_level[tribe]
	var names: Array = Eco.SPECIES_NAMES[tribe]
	var cost := Rules.upgrade_cost(tribe, level)
	if cost < 0:
		return "[%s]  %s：已经是最后一种" % [key, names[level - 1]]
	var per := Eco.ANT_MEMBERS if tribe == "ant" else 1          # an ant unit's attack is shown whole
	var price := "免费（挖掘力没有开）"
	if dig_power_on:
		price = "%d%s" % [cost, "" if dig_power >= cost else "（挖掘力不够）"]
	return "[%s]  %s → %s      出生生命 %d → %d    上限 %d → %d    攻击 %d → %d    物防 %d → %d    魔防 %d → %d      价格 %s" % [key, names[level - 1], names[level],
		Rules.level_stat(tribe, level, "hp"), Rules.level_stat(tribe, level + 1, "hp"), Rules.level_stat(tribe, level, "cap"), Rules.level_stat(tribe, level + 1, "cap"),
		Rules.level_stat(tribe, level, "atk") * per, Rules.level_stat(tribe, level + 1, "atk") * per, Rules.level_stat(tribe, level, "def"), Rules.level_stat(tribe, level + 1, "def"),
		Rules.level_stat(tribe, level, "res"), Rules.level_stat(tribe, level + 1, "res"), price]


## What the settlement screen says.
func settlement_text() -> String:
	var info := _settle_info
	var text := "第 %d 波打完 · 升级（游戏已暂停；继续以后结算）\n" % info.wave
	if dig_power_on:
		var n: int = maxi(info.wave, 1)
		var gain: int = maxi(info.army - info.start, 0)
		text += "这一波剩下的挖掘力 %d，升级花掉 %d，现在 %d（升级的钱从这里出）\n" % [info.left, info.spent, dig_power]
		text += "继续以后结算：现在的 %d × 1.2 ＝ %d，加军力奖励 %d，加时间奖励 %d ＝ 下一波 %d\n" % [dig_power, Rules.dig_kept(dig_power), info.bonus, info.time, Rules.next_dig_power(dig_power, info.bonus, info.time)]
		text += "军力奖励：军力 %d（苔 %d、蚂蚁 %d、三级魔物 %d），这一波开始时 %d，增加 %d；(%d − %d) × ⌊%d ÷ %d⌋ ÷ (%d × %d) ＝ %d\n" % [info.army, info.by.moss, info.by.ant, info.by.t3, info.start, gain,
			Eco.ARMY_BONUS_WAVE_CAP, n, gain, Eco.ARMY_BONUS_STEP, Eco.ARMY_BONUS_DIVISOR, n, info.bonus]
		text += "时间奖励：这一波用时 %d 秒；(%d × %d ＋ %d − %d) × %d ＝ %d（不足 0 算 0）\n" % [info.seconds, Eco.TIME_BONUS_PER_WAVE, n, Eco.TIME_BONUS_BASE, info.seconds, Eco.TIME_BONUS_RATE, info.time]
		if dungeon >= 0:
			# ECO-037: the rank the wave would get as things stand; an upgrade bought here lowers the sum
			var low := int((_dungeon_spec().low as Array)[dungeon_wave - 1])
			var high := int((_dungeon_spec().high as Array)[dungeon_wave - 1])
			var marks := Rules.wave_rank_marks(low, high)
			text += "这一波的评价照现在算是 %s（合计超过 %d、%d、%d、%d 里的几个就是几级：D C B A S；买了升级合计会少）\n" % [
				Eco.DUNGEON_RANK_NAMES[Rules.wave_rank(Rules.next_dig_power(dig_power, info.bonus, info.time), low, high)], marks[0], marks[1], marks[2], marks[3]]
	else:
		text += "挖掘力没有开：不结算挖掘力，升级不花钱\n"
	text += "\n升级：之后出生的换成下一种魔物，已经在场上的不变；不升级就直接继续\n"
	text += _settle_line("moss", "Q") + "\n" + _settle_line("ant", "E") + "\n" + _settle_line("t3", "C") + "\n"
	text += "\n[Enter] 或 [空格] 继续"
	return text


## Buy the next level for a tribe. Returns "" when it is bought, otherwise why not.
func buy_upgrade(tribe: String) -> String:
	if not upgrades_on:
		return "升级的试验没有打开（按 U）"
	var level: int = tribe_level[tribe]
	var cost := Rules.upgrade_cost(tribe, level)
	if cost < 0:
		return "%s已经是最高的第 %d 级" % [Eco.TRIBE_NAMES[tribe], level]
	if settling == 0:
		return "升级只能在一波勇者打完的升级画面里买"
	if dig_power_on:
		if dig_power < cost:
			return "挖掘力不够：%s升到第 %d 级要 %d，现在只有 %d" % [Eco.TRIBE_NAMES[tribe], level + 1, cost, dig_power]
		dig_power -= cost
		dig_stats.spent_on_upgrades += cost
		if _settle_info.has("spent"):
			_settle_info.spent += cost
	tribe_level[tribe] = level + 1
	dig_stats.upgrades += 1
	upgrade_log.append([sim_time, tribe, level + 1, dig_power if dig_power_on else -1])
	_refresh_view_label()
	_mark("upgrade", "the first upgrade is bought: %s to level %d" % [tribe, level + 1])
	if _log:
		print("[eco] t=%.2f upgrade: %s to level %d for %d, digging power left %d" % [sim_time, tribe, level + 1, cost if dig_power_on else 0, dig_power if dig_power_on else -1])
	return ""


func _buy_by_key(tribe: String) -> void:
	var why := buy_upgrade(tribe)
	if why != "":
		_say(why)
	else:
		var level: int = tribe_level[tribe]
		_say("%s：之后出生的是「%s」；已经在场上的不变" % [Eco.TRIBE_NAMES[tribe], Eco.SPECIES_NAMES[tribe][level - 1]])
	if settling != 0 and _settle_panel != null and _settle_panel.visible:
		_settle_label.text = settlement_text()


## The orders of --upgrades whose time has come fall due. They are bought at a settlement.
func _upgrade_tick() -> void:
	for e: Array in _upgrade_pending.duplicate():
		if e[0] >= 0.0 and sim_time >= e[0]:
			_upgrade_pending.erase(e)
			_upgrade_due.append(e[1])


## At a settlement: what the stand-in player has ordered is bought, in order, as far as the
## digging power goes.
func _buy_due() -> void:
	while not _upgrade_due.is_empty():
		var tribe: String = _upgrade_due[0]
		if Rules.upgrade_cost(tribe, tribe_level[tribe]) >= 0 and buy_upgrade(tribe) != "":
			break
		_upgrade_due.pop_front()


## The stand-in players (the demo's digs and the experiments) dig only while that leaves the
## digging power an upgrade they have ordered costs.
func _player_may_dig() -> bool:
	if not dig_power_on:
		return true
	var keep := 0
	if upgrades_on and not _upgrade_due.is_empty():
		keep = maxi(Rules.upgrade_cost(_upgrade_due[0], tribe_level[_upgrade_due[0]]), 0)
	return dig_power - Eco.DIG_COST >= keep


# ------------------------------------------------------------------ one dungeon, wave after wave (ECO-037)

## Nobody plays this run by hand - a measuring run, the self-test: no screen waits for a key.
func _unattended() -> bool:
	return _selftest or _quit_after >= 0.0


## One of the dungeon's screens is up, and the simulation stands still.
func dungeon_holds() -> bool:
	return dungeon_phase == DG_KNOCK or dungeon_phase == DG_PLACE or dungeon_phase == DG_SETTLED or dungeon_phase == DG_RESULT


func _dungeon_spec() -> Dictionary:
	return Eco.DUNGEONS[clampi(dungeon, 0, Eco.DUNGEONS.size() - 1)]


## "1-2": the wave in hand, under the name the heroes' waves go by.
func _dungeon_wave_name() -> String:
	var waves: Array = _dungeon_spec().waves
	return Eco.HERO_WAVE_NAMES[int(waves[clampi(dungeon_wave, 1, waves.size()) - 1])]


## The wave in hand is the dungeon's last. False in free play.
func _dungeon_last_wave() -> bool:
	return dungeon >= 0 and dungeon_wave >= (_dungeon_spec().waves as Array).size()


## Start dungeon `i` of Eco.DUNGEONS (or start it again): a map of its size, its opening digging
## power, digging power and upgrades on, its first wave. What free play had is kept for F4.
func start_dungeon(i: int) -> void:
	if dungeon < 0:
		_dungeon_saved = {"dig_power_on": dig_power_on, "upgrades_on": upgrades_on, "dig_power_start": dig_power_start, "map_size": map_size, "map_kind": map_kind}
	dungeon = clampi(i, 0, Eco.DUNGEONS.size() - 1)
	var spec := _dungeon_spec()
	var seconds: Array = spec.seconds
	map_size = Vector2i(int(spec.cols), int(spec.rows))
	dig_power_start = int(spec.start)
	dig_power_on = true
	upgrades_on = true
	load_map("gen", map_seed)
	_say("%s开始：地图 %d×%d，共 %d 波，开局挖掘力 %d。第 1 波的勇者 %d 秒后到；左键点入口那一格可以提前叫" % [spec.name, map_size.x, map_size.y, seconds.size(), dig_power_start, int(seconds[0])])
	if _log:
		print("[eco] dungeon %d begins: map %dx%d seed %d, %d waves, digging power %d" % [dungeon + 1, map_size.x, map_size.y, map_seed, seconds.size(), dig_power_start])


## F4: back to free play - the switches and the map size it had before the dungeon, a fresh map.
func leave_dungeon() -> void:
	if dungeon < 0:
		return
	dungeon = -1
	dig_power_start = int(_dungeon_saved.get("dig_power_start", Eco.DIG_POWER_START))
	dig_power_on = bool(_dungeon_saved.get("dig_power_on", Eco.DIG_POWER_ON))
	upgrades_on = bool(_dungeon_saved.get("upgrades_on", Eco.UPGRADES_ON))
	map_size = _dungeon_saved.get("map_size", Vector2i(Eco.GEN_COLS, Eco.GEN_ROWS))
	load_map(str(_dungeon_saved.get("map_kind", "gen")), map_seed)
	_say("回到自由模式：地图 %d×%d，挖掘力和升级回到进关卡之前的开关" % [grid.cols, grid.rows])


## Where the overlord stands when a dungeon opens: Eco.DUNGEON_LORD_BELOW cells under the
## entrance cell (the original's place for him), or as far down the shaft as it is open.
func _dungeon_lord_start() -> Vector2i:
	var entry := hero_entry()
	if entry.x < 0:
		return Vector2i(-1, -1)
	var c := entry
	for i in Eco.DUNGEON_LORD_BELOW:
		if not grid.is_open(c + Vector2i(0, 1)):
			break
		c += Vector2i(0, 1)
	return c if c != entry else Vector2i(-1, -1)


## Called by do_reset. A dungeon being played is back at the start of its first wave; in free
## play nothing of it is left on screen.
func _dungeon_reset() -> void:
	dungeon_ranks.clear()
	dungeon_seconds = 0
	dungeon_result = {}
	_dungeon_last = {}
	_knock_lock = 0.0
	_screen_frames = 0
	_dungeon_show("")
	if dungeon < 0:
		dungeon_phase = DG_OFF
		dungeon_wave = 0
		if _dungeon_clock != null:
			_dungeon_clock.text = ""
		return
	dungeon_wave = 1
	_dungeon_begin_dig()


## The digging phase of the wave in hand begins: its heroes come in so many seconds.
func _dungeon_begin_dig() -> void:
	var seconds: Array = _dungeon_spec().seconds
	dungeon_phase = DG_DIG
	dungeon_left = float(seconds[dungeon_wave - 1])
	_dungeon_dig_seconds = 0.0
	_dungeon_warned = false
	_dungeon_called = false
	_dungeon_show("")
	if _log:
		print("[eco] t=%.2f dungeon %d wave %d: the digging phase begins, the heroes come in %.0f s; digging power %d" % [sim_time, dungeon + 1, dungeon_wave, dungeon_left, dig_power])


## DG_DIG, once a simulation step (so a pause stops it and fast-forward runs it in game
## seconds): the digging phase runs down; near its end a notice; at its end the heroes have come.
func _dungeon_tick(delta: float) -> void:
	dungeon_left -= delta
	_dungeon_dig_seconds += delta
	if _dungeon_knock_at >= 0.0 and _dungeon_dig_seconds >= _dungeon_knock_at and dungeon_left > 0.0 and _knock_lock <= 0.0:
		_dungeon_knock()                  # --dungeon-knock: the stand-in player calls them
		return
	if not _dungeon_warned and dungeon_left <= Eco.DUNGEON_NOTICE_SECONDS:
		_dungeon_warned = true
		var entry := hero_entry()
		if entry.x >= 0:
			fx.ring(Spec.center(entry) * Spec.CELL_PX, Color("d8342c"), 8.0, 64.0, 0.8)
		_say("勇者还有 %d 秒就到" % ceili(maxf(dungeon_left, 0.0)))
	if dungeon_left <= 0.0:
		dungeon_left = 0.0
		_dungeon_heroes_come(false)


## DG_DIG: the player has knocked on the entrance. The game stands still on the question.
func _dungeon_knock() -> void:
	if dungeon_phase != DG_DIG or _knock_lock > 0.0:
		return
	dungeon_phase = DG_KNOCK
	if _log:
		print("[eco] t=%.2f dungeon %d wave %d: a knock on the entrance with %.1f s to go" % [sim_time, dungeon + 1, dungeon_wave, dungeon_left])
	if _unattended():
		_dungeon_knock_answer(true)
		return
	_dungeon_show("要现在就叫勇者来吗？离他们自己到还有 %d 秒。\n不扣挖掘力；这一波用时短，时间奖励就多。\n\n[Enter] 叫勇者      [Backspace] 不叫，接着挖" % ceili(dungeon_left), 360.0, 560.0, true)


## The answer to the knock's question. "No" goes back to digging, and the entrance cannot be
## knocked on again for a moment (as in the original).
func _dungeon_knock_answer(yes: bool) -> void:
	if dungeon_phase != DG_KNOCK:
		return
	if yes:
		_dungeon_heroes_come(true)
		return
	dungeon_phase = DG_DIG
	_knock_lock = Eco.DUNGEON_KNOCK_LOCK
	_dungeon_show("")
	_say("不叫：接着挖，勇者还有 %d 秒到" % ceili(dungeon_left))


## The digging phase is over - time is up, or the player called them: the heroes stand at the
## entrance, and before they come in the overlord is put down. Nothing moves meanwhile.
func _dungeon_heroes_come(called: bool) -> void:
	_dungeon_called = called
	dungeon_phase = DG_PLACE
	if _log:
		print("[eco] t=%.2f dungeon %d wave %d: the heroes have come (%s) after %.1f s of digging" % [sim_time, dungeon + 1, dungeon_wave, "called by a knock" if called else "time up", _dungeon_dig_seconds])
	if (_unattended() or _shots_dir != "") and _lord_want.x >= 0 and _lord_want != lord_cell:
		var why := place_lord(_lord_want)   # --overlord: where the stand-in player wants him
		if why != "":
			print("[eco] --overlord=%d,%d: %s" % [_lord_want.x, _lord_want.y, why])
	if _unattended():
		_dungeon_fight()                  # nobody is there to move him: he stays where he stands
		return
	if lord_cell.x >= 0 and VIEW_ZOOM[view] > 0.0:
		_camera.position = Spec.center(lord_cell) * Spec.CELL_PX      # as in the original, the view goes to him
		_clamp_camera()
	_dungeon_show(_dungeon_place_text(), 140.0, 1000.0, true)


## What the screen says while the overlord is being put down.
func _dungeon_place_text() -> String:
	var spec := _dungeon_spec()
	var waves: Array = spec.waves
	var who := ""
	var listed := 0
	for k: int in Eco.HERO_WAVES[int(waves[dungeon_wave - 1])]:
		var kind: Dictionary = Eco.HERO_KINDS[k]
		who += "%s%s（%s）生命 %d 攻击 %d 防御 %d" % ["" if listed == 0 else ("\n" if listed % 2 == 0 else "      "), kind.name, kind.job, kind.hp, kind.atk, kind.def]
		listed += 1
	var text := "%s 第 %d / %d 波（%s）· 勇者到了入口%s\n" % [spec.name, dungeon_wave, waves.size(), _dungeon_wave_name(),
		"（敲入口叫来的，比时间到早 %d 秒）" % ceili(dungeon_left) if _dungeon_called else "（时间到了）"]
	text += who + "\n"
	if lord_cell.x >= 0:
		text += "放魔王：左键点一格挖开的通道（可以反复改；不能放在入口那一格，要从入口走得到）。他现在在 %s\n" % lord_cell
	else:
		text += "放魔王：左键点一格挖开的通道（不能放在入口那一格，要从入口走得到）。他现在不在地图上\n"
	text += "[Enter] 就放在这里，开打      游戏停着，镜头照常可以移动"
	return text


## DG_PLACE: the player points at cell `c` for the overlord. Scene rules as ever (ECO-030): an
## open cell, not the entrance cell, reachable from it.
func _dungeon_place_at(c: Vector2i) -> void:
	if c == lord_cell:
		_say("魔王已经在这一格：按 [Enter] 开打，或者点别的通道格换地方")
		return
	var why := place_lord(c)
	if why != "":
		_say(why)
		return
	_dungeon_show(_dungeon_place_text(), 140.0, 1000.0, true)
	_say("魔王放在 %s：按 [Enter] 开打，或者再点别的格子" % c)


## The overlord is where the player wants him: the wave's heroes come in and the fight is on.
func _dungeon_fight() -> void:
	var waves: Array = _dungeon_spec().waves
	dungeon_phase = DG_FIGHT
	_dungeon_show("")
	var n := send_wave(int(waves[dungeon_wave - 1]) + 1)
	if not _unattended() and VIEW_ZOOM[view] > 0.0:
		var entry := hero_entry()
		_camera.position = Vector2(entry.x + 0.5, entry.y + 4.5) * Spec.CELL_PX     # as in the original, the view goes to the entrance
		_clamp_camera()
	_say("第 %d 波开打：%d 个勇者从入口进来。交战中照样能挖，但新挖的通道勇者不会去探" % [dungeon_wave, n])
	if _log:
		print("[eco] t=%.2f dungeon %d wave %d: the fight begins, %d heroes; the overlord is on %s" % [sim_time, dungeon + 1, dungeon_wave, n, lord_cell])


## A wave of the dungeon has been settled (`info` is that settlement, as _settle_info): its rank,
## and the screen that shows both. The game stands still until the player goes on.
func _dungeon_settled(info: Dictionary) -> void:
	var spec := _dungeon_spec()
	var low := int((spec.low as Array)[dungeon_wave - 1])
	var high := int((spec.high as Array)[dungeon_wave - 1])
	var rank := Rules.wave_rank(int(info.next), low, high)
	dungeon_ranks.append(rank)
	dungeon_seconds += int(info.seconds)
	_dungeon_last = {"wave": dungeon_wave, "info": info, "rank": rank, "lost": false, "low": low, "high": high}
	dungeon_phase = DG_SETTLED
	if _log:
		print("[eco] t=%.2f dungeon %d wave %d settled: sum %d against %d .. %d is rank %s" % [sim_time, dungeon + 1, dungeon_wave, int(info.next), low, high, Eco.DUNGEON_RANK_NAMES[rank]])
	if _unattended():
		_dungeon_next()
		return
	_dungeon_show(_dungeon_settled_text())


## The overlord has been carried out of a dungeon. As in the original: the wave settles with
## every part 0 and counts as one more wave, of rank 0; the digging power stays what it is; the
## dungeon's result follows.
func _dungeon_lost() -> void:
	var by := army_by_tribe()
	var army: int = by.moss + by.ant + by.t3
	var info := {"wave": dungeon_wave, "by": by, "army": army, "start": _army_start, "bonus": 0, "seconds": wave_seconds(), "time": 0, "left": dig_power, "spent": 0, "kept": dig_power, "next": dig_power}
	dungeon_ranks.append(0)
	dungeon_seconds += int(info.seconds)
	_dungeon_last = {"wave": dungeon_wave, "info": info, "rank": 0, "lost": true, "low": 0, "high": 0}
	dungeon_phase = DG_SETTLED
	if _log:
		print("[eco] t=%.2f dungeon %d wave %d is lost: every part 0, rank %s, digging power stays %d" % [sim_time, dungeon + 1, dungeon_wave, Eco.DUNGEON_RANK_NAMES[0], dig_power])
	if _unattended():
		_dungeon_next()
		return
	_dungeon_show(_dungeon_settled_text())


## What the screen of a wave's settlement says.
func _dungeon_settled_text() -> String:
	var spec := _dungeon_spec()
	var waves: Array = spec.waves
	var info: Dictionary = _dungeon_last.info
	var rank: int = _dungeon_last.rank
	var head := "%s 第 %d / %d 波（%s）" % [spec.name, dungeon_wave, waves.size(), _dungeon_wave_name()]
	var dug: int = mini(int(floor(_dungeon_dig_seconds)), int(info.seconds))
	var took := "用时 %d 秒：挖掘 %d 秒 ＋ 交战 %d 秒" % [info.seconds, dug, int(info.seconds) - dug]
	if _dungeon_last.lost:
		return "%s · 魔王被带走了\n\n勇者把魔王扛回了入口。这一波各项奖励都是 0，评价 %s；挖掘力不变，还是 %d。\n%s\n\n[Enter] 看这一关的总结算" % [head, Eco.DUNGEON_RANK_NAMES[0], dig_power, took]
	var marks := Rules.wave_rank_marks(int(_dungeon_last.low), int(_dungeon_last.high))
	var last := _dungeon_last_wave()
	var text := "%s · 结算\n\n" % head
	text += "升级花掉 %d 以后剩下的挖掘力 %d，× 1.2 ＝ %d\n" % [info.spent, info.kept, Rules.dig_kept(info.kept)]
	text += "军力奖励 %d（军力 %d，这一波增加 %d）\n" % [info.bonus, info.army, maxi(int(info.army) - int(info.start), 0)]
	text += "时间奖励 %d（%s）\n" % [info.time, took]
	text += "合计 %d：%s\n\n" % [info.next, "这一关剩下的挖掘力" if last else "下一波开始时的挖掘力"]
	text += "评价 %s      合计超过 %d、%d、%d、%d 里的几个就是几级：D C B A S\n\n" % [Eco.DUNGEON_RANK_NAMES[rank], marks[0], marks[1], marks[2], marks[3]]
	if last:
		text += "[Enter] 看这一关的总结算"
	else:
		text += "[Enter] 下一波：第 %d 波的勇者 %d 秒后到，从按下开始算" % [dungeon_wave + 1, int((spec.seconds as Array)[dungeon_wave])]
	return text


## On from the screen of a wave's settlement: the next wave's digging phase, or the dungeon's
## result after its last wave and after a wave lost.
func _dungeon_next() -> void:
	if dungeon_phase != DG_SETTLED:
		return
	if bool(_dungeon_last.get("lost", false)) or _dungeon_last_wave():
		_dungeon_finish()
		return
	dungeon_wave += 1
	_dungeon_begin_dig()
	_say("第 %d 波：勇者 %d 秒后到；左键点入口那一格可以提前叫" % [dungeon_wave, ceili(dungeon_left)])


## The dungeon is over. Its score and rank as the original reckons them (Rules.dungeon_score,
## dungeon_rank), with the other figures of the original's result screen out of this scene's own
## counts: blocks dug; creatures born (mosses dug out and released by flowers, ant units dug out
## and raised by nests, tier-three creatures dug out and hatched); creatures died, taken as those
## born that are not among the living now (crawling mosses, buds, flowers, ant units, tier-three
## creatures) - so a flower that has released its brood counts as died; the seconds its waves took.
func _dungeon_finish() -> void:
	var by := army_by_tribe()
	var army: int = by.moss + by.ant + by.t3
	var born: int = counts.born_dug + counts.born_brood + counts.born_ant + counts.born_worker + counts.born_burrower + counts.egg_hatched
	var alive := count_alive() + count_alive(Plant.Stage.BUD) + count_alive(Plant.Stage.FLOWER) + ants_alive() + burrowers_alive()
	dungeon_result = {"lost": lost, "waves": dungeon_ranks.size(), "dug": dig_stats.dug, "born": born, "died": maxi(born - alive, 0), "seconds": dungeon_seconds,
		"army": army, "by": by, "power": dig_power, "score": Rules.dungeon_score(army, dig_power), "ranks": dungeon_ranks.duplicate(), "rank": Rules.dungeon_rank(dungeon_ranks)}
	dungeon_phase = DG_RESULT
	if _log or _unattended():
		print("[eco] t=%.2f dungeon %d is over (%s): %s" % [sim_time, dungeon + 1, "lost" if lost else "cleared", dungeon_result])
	if _unattended():
		if _quit_after >= 0.0:
			_quit_after = sim_time            # a measuring run ends here
		return
	_dungeon_show(_dungeon_result_text())


## What the screen of the dungeon's result says.
func _dungeon_result_text() -> String:
	var spec := _dungeon_spec()
	var r := dungeon_result
	var letters := ""
	for k: int in r.ranks:
		letters += "%s%s" % ["" if letters == "" else " ", Eco.DUNGEON_RANK_NAMES[k]]
	var seconds: int = r.seconds
	@warning_ignore("integer_division")
	var minutes := seconds / 60
	var text := "%s · 总结算%s\n\n" % [spec.name, "（魔王被带走，这一关输了；打到第 %d 波）" % r.waves if r.lost else "（%d 波都打完了）" % r.waves]
	text += "挖了 %d 格      诞生 %d      死亡 %d      用时 %d 分 %d 秒\n" % [r.dug, r.born, r.died, minutes, seconds % 60]
	text += "最终军力 %d（苔 %d、蚂蚁 %d、三级魔物 %d）\n" % [r.army, r.by.moss, r.by.ant, r.by.t3]
	text += "剩下的挖掘力 %d\n\n" % r.power
	text += "SCORE  %d      ＝ 最终军力 %d ＋ 剩下的挖掘力 %d × %d\n" % [r.score, r.army, r.power, Eco.DUNGEON_SCORE_RATE]
	text += "RANK  %s      各波评价 %s，加起来除以 %d 波%s\n\n" % [Eco.DUNGEON_RANK_NAMES[int(r.rank)], letters, r.waves, "（输掉的那一波算 %s）" % Eco.DUNGEON_RANK_NAMES[0] if r.lost else ""]
	text += "[R] 这一关重来      [N] 换一张图重来      [F1] [F2] [F3] 开第 1、2、3 关      [F4] 回自由模式"
	return text


## Puts one of the dungeon's screens up, `width` screen pixels wide from `left` and as tall as
## its text, or with "" takes it down. `low`: just above the lines at the bottom of the screen,
## out of the way of the entrance and of the overlord (the screens of a moment in which the map
## is looked at); else in the middle of the view.
func _dungeon_show(text: String, left := 190.0, width := 900.0, low := false) -> void:
	if _dungeon_panel == null:
		return
	_dungeon_panel.visible = text != ""
	if text == "":
		return
	_dungeon_label.text = text
	_dungeon_label.size.x = width - _dungeon_label.position.x * 2.0
	_dungeon_panel.size.x = width
	_fit_panel(_dungeon_panel, _dungeon_label)
	var bottom := 720.0 - HUD_BOTTOM
	var height := _dungeon_panel.size.y
	_dungeon_panel.position = Vector2(left, bottom - 8.0 - height if low else HUD_TOP + (bottom - HUD_TOP - height) * 0.5)


## Once a frame in a dungeon: the line under the top bar.
func _dungeon_clock_refresh() -> void:
	if _dungeon_clock == null:
		return
	var text := ""
	var near := false
	if settling == 0:
		match dungeon_phase:
			DG_DIG, DG_KNOCK:
				near = dungeon_left <= Eco.DUNGEON_NOTICE_SECONDS
				text = "勇者还有 %d 秒到 · 点入口那一格可以提前叫" % ceili(dungeon_left)
			DG_PLACE:
				text = "勇者到了入口 · 放好魔王按 [Enter] 开打"
			DG_FIGHT:
				text = "交战中 · 这一波已用 %d 秒" % wave_seconds()
	_dungeon_clock.text = text
	_dungeon_clock.modulate = Color(1.0, 0.5, 0.45) if near else Color.WHITE


## --shots (a run with a window that nobody plays): a screen of the dungeon does not wait for a
## key. It stays up a few drawn frames, a still of it is saved, and it goes on as Enter would;
## after the dungeon's result the run ends.
func _dungeon_shots() -> void:
	if _shots_dir == "":
		return
	if settling == 0 and not dungeon_holds():
		_screen_frames = 0
		return
	_screen_frames += 1
	if _screen_frames == 3:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/screen_%02d.png" % [_shots_dir, _screen_shots])
		_screen_shots += 1
	elif _screen_frames == 6:
		_screen_frames = 0
		if settling != 0:
			_end_settlement()
		elif dungeon_phase == DG_KNOCK:
			_dungeon_knock_answer(true)
		elif dungeon_phase == DG_PLACE:
			_dungeon_fight()
		elif dungeon_phase == DG_SETTLED:
			_dungeon_next()
		else:
			get_tree().quit()


## The dungeon's input: F1 to F4 at any time, and everything else while a dungeon is being
## played. True: the event has been dealt with here. False: the scene's own handling has it
## (digging, the upgrade screen, the view, the other trials' keys).
func _dungeon_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1, KEY_F2, KEY_F3:
				var which: int = event.keycode - KEY_F1
				start_dungeon(which)
				return true
			KEY_F4:
				if dungeon >= 0:
					leave_dungeon()
				else:
					_say("现在就是自由模式：[F1] [F2] [F3] 开原作二代第 1、2、3 关的流程")
				return true
	if dungeon < 0:
		return false
	if settling != 0:
		return false                      # the upgrade screen is up, with its own keys
	if event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
			return false
		var at := Spec.cell_of(_world.get_local_mouse_position() / Spec.CELL_PX)
		match dungeon_phase:
			DG_KNOCK:
				_say("先回答：[Enter] 叫勇者，[Backspace] 不叫")
			DG_PLACE:
				_dungeon_place_at(at)
			DG_SETTLED:
				_say("这一波的结算开着：按 [Enter] 继续")
			DG_RESULT:
				_say("这一关已经结束：[R] 重来，[F1] [F2] [F3] 开一关，[F4] 回自由模式")
			_:
				if paused:
					_say("暂停着不能挖，也不能叫勇者（暂停的时间不算进这一波）：按 [P] 继续")
				elif dungeon_phase == DG_DIG and at == hero_entry():
					_dungeon_knock()
				else:
					return false              # an ordinary dig
		return true
	if not (event is InputEventKey and event.pressed and not event.echo):
		return false
	if dungeon_holds():
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				match dungeon_phase:
					DG_KNOCK:
						_dungeon_knock_answer(true)
					DG_PLACE:
						if lord_cell.x < 0:
							_say("先放魔王：左键点一格挖开的通道")
						else:
							_dungeon_fight()
					DG_SETTLED:
						_dungeon_next()
			KEY_SPACE:
				if dungeon_phase == DG_SETTLED:
					_dungeon_next()
			KEY_BACKSPACE:
				if dungeon_phase == DG_KNOCK:
					_dungeon_knock_answer(false)
			KEY_R:
				if dungeon_phase == DG_RESULT:
					do_reset()
			KEY_N:
				if dungeon_phase == DG_RESULT:
					new_map()
			KEY_Z:
				view = (view + 1) % VIEW_ZOOM.size()
				_apply_view()
			KEY_G:
				show_grid = not show_grid
				_debug.queue_redraw()
			KEY_ESCAPE:
				get_tree().quit()
		return true                       # with a screen up no other key does anything
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS:
			_say("关卡流程里勇者按波自己来：左键点入口那一格可以提前叫")
		KEY_L, KEY_U:
			_say("关卡流程里挖掘力和升级一直开着；[F4] 回自由模式")
		KEY_B:
			_say("关卡流程里，魔王要等勇者到了入口再放")
		KEY_TAB:
			_say("关卡流程里地图大小跟着关走；[F4] 回自由模式")
		_:
			return false
	return true


## How many of each tribe are alive at each level, as text: "moss L1:80 L2:12 | ant ...".
func _level_census() -> String:
	var by := {"moss": {}, "ant": {}, "t3": {}}
	for s in mosses:
		if s.alive:
			by.moss[s.level] = int(by.moss.get(s.level, 0)) + 1
	for a in ants:
		if a.alive:
			by.ant[a.level] = int(by.ant.get(a.level, 0)) + 1
	for b in burrowers:
		if b.alive:
			by.t3[b.level] = int(by.t3.get(b.level, 0)) + 1
	var out := ""
	for tribe: String in Eco.TRIBES:
		out += ("" if out == "" else " | ") + tribe
		for level in range(1, Rules.level_max(tribe) + 1):
			out += " L%d:%d" % [level, int(by[tribe].get(level, 0))]
	return out


func carried_total() -> int:
	var sum := 0
	for s in mosses:
		sum += s.carried
	for a in ants:
		sum += a.carried + a.body
	for n in nests:
		sum += n.held()
	for b in burrowers:
		sum += b.carried
	for d in dens:
		sum += d.egg
	return sum


func collected_total() -> int:
	var sum := 0
	for p in plants:
		sum += p.collected
	return sum


## Everything the ledger can account for; equals initial_total when nothing is lost.
func ledger_total() -> int:
	return grid.soil_total() + carried_total() + collected_total() + grid.pool_total


func count_alive(stage := -1) -> int:
	var n := 0
	if stage < 0:
		for s in mosses:
			n += 1 if s.alive else 0
		return n
	for p in plants:
		n += 1 if p.alive and p.stage == stage else 0
	return n


func sim_advance(delta: float) -> void:
	sim_time += delta
	if dungeon_phase == DG_DIG:
		_dungeon_tick(delta)              # ECO-037: the digging phase runs down
	if _lord_want.x >= 0 and lord_cell.x < 0 and not lost and grid.is_open(_lord_want) and between_waves():
		var why := place_lord(_lord_want)
		if why != "":
			print("[eco] --overlord=%d,%d: %s" % [_lord_want.x, _lord_want.y, why])
			_lord_want = Vector2i(-1, -1)
	while demo_on and _demo_i < _demo_steps.size() and sim_time >= _demo_steps[_demo_i][0] + _demo_hold:
		if dig_power_on and not _player_may_dig():
			_demo_hold += delta           # ECO-024: this dig waits for digging power, and the ones after it move back as far
			break
		do_dig(_demo_steps[_demo_i][1], true)
		_demo_i += 1
	for s in mosses.duplicate():
		if not _trapped(s):               # ECO-033: what a jaw trap holds stands still
			s.advance(delta)
	for p in plants.duplicate():
		p.advance(delta)
	for a in ants.duplicate():
		if not _trapped(a):
			a.advance(delta)
	for n in nests.duplicate():
		n.advance(delta)
	for b in burrowers.duplicate():
		if not _trapped(b):
			b.advance(delta)
	for d in dens.duplicate():
		d.advance(delta)
		if shared_dens and d.has_egg and d.hatch_left == 0.0:
			_hatch_shared(d)
	for h in heroes.duplicate():
		h.advance(delta)
	_skills_advance(delta)
	if lord_carrier != null and lord_carrier.behind.x >= 0 and lord_carrier.behind != lord_cell and not lost:
		lord_cell = lord_carrier.behind       # ECO-030: the overlord goes one cell behind his carrier
		_lord_sync()
	if lord_cell.x >= 0 and not lost:
		_search_again_when_all_wait()
	while dungeon < 0 and _hero_i < _hero_plan.size() and sim_time >= _hero_plan[_hero_i][0]:      # ECO-037: in a dungeon the heroes come wave by wave
		var who: int = _hero_plan[_hero_i][1]
		if who < 0:
			send_wave(-who)
		else:
			send_hero(who)
		_hero_i += 1
	while not _hero_queue.is_empty() and sim_time >= _hero_queue[0][0]:
		var next: Array = _hero_queue.pop_front()
		send_hero(next[1], next[2])
	if upgrades_on:
		_upgrade_tick()
	while demo_on and _exp_put_i < _exp_put.size() and sim_time >= _exp_put[_exp_put_i][0]:
		put_creature(_exp_put[_exp_put_i][1], _exp_put[_exp_put_i][2])
		_exp_put_i += 1
	# Mosss pass through each other; when two overlap, each leans to its own side so
	# both stay readable. Purely visual.
	for s in mosses:
		if _warp > 1:
			break                     # measuring run: nobody is watching
		var want := 0.0
		for o in mosses:
			if o != s and o.alive and s.alive and not s.held and not o.held and s.fan <= 0.0 and s.pos.distance_to(o.pos) < 0.8:
				want = -LANE if s.uid < o.uid else LANE
				break
		s.lane = move_toward(s.lane, want, delta * 0.45)
	soil.advance(delta)
	fx.advance(delta)
	if _exp_due("dig", exp_dig):
		_exp_dig_once()
	if _exp_due("rich", exp_dig_rich):
		_exp_dig_rich_once()
	if _exp_due("any", exp_dig_any):
		_exp_dig_any_once()
	if _exp_due("tend", exp_tend):
		_exp_tend_once()
	if _trace > 0.0 and sim_time >= _trace_next:
		_trace_next += _trace
		_print_trace()


## Measuring only: true each time a repeating experiment with this period is due. Nothing
## is due before the demo's own digs are done; the first turn comes one period after them.
func _exp_due(key: String, period: float) -> bool:
	if period <= 0.0 or not demo_on or _demo_i < _demo_steps.size():
		return false
	if dig_power_on and not _player_may_dig():
		# ECO-024: no digging power to spend; the turn is put off, not saved up
		if _exp_next.has(key):
			_exp_next[key] = maxf(_exp_next[key], sim_time)
		return false
	if not _exp_next.has(key):
		_exp_next[key] = sim_time + period
		return false
	if sim_time < _exp_next[key]:
		return false
	_exp_next[key] += period
	return true


## Measuring only: dig one soil cell that lengthens a tunnel (exactly one open neighbour),
## one that holds nutrient when there is a choice.
func _exp_dig_once() -> void:
	var rich: Array[Vector2i] = []
	var plain: Array[Vector2i] = []
	for y in grid.rows:
		for x in grid.cols:
			var c := Vector2i(x, y)
			if grid.can_dig(c) and _open_ways(c).size() == 1:
				if grid.nutrient(c) > 0:
					rich.append(c)
				else:
					plain.append(c)
	var from := rich if not rich.is_empty() else plain
	if not from.is_empty():
		do_dig(from[_exp_rng.randi_range(0, from.size() - 1)], true)


## Measuring only: dig the richest soil block beside a tunnel, if it holds enough to hatch
## an ant unit or more.
func _exp_dig_rich_once() -> void:
	var best: Array[Vector2i] = []
	var most := Eco.PREDATOR_SOIL_MIN
	for y in grid.rows:
		for x in grid.cols:
			var c := Vector2i(x, y)
			if not grid.can_dig(c) or grid.nutrient(c) < most:
				continue
			if grid.nutrient(c) > most:
				most = grid.nutrient(c)
				best.clear()
			best.append(c)
	if not best.is_empty():
		var c := best[_exp_rng.randi_range(0, best.size() - 1)]
		if _log:
			print("[eco] t=%.2f (experiment) digging rich soil at %s holding %d" % [sim_time, c, grid.nutrient(c)])
		do_dig(c, true)


## Measuring only: the soil blocks a player could dig right now that hold lo..hi.
func exp_diggable(lo: int, hi: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in grid.rows:
		for x in grid.cols:
			var c := Vector2i(x, y)
			if grid.can_dig(c) and grid.nutrient(c) >= lo and grid.nutrient(c) <= hi:
				out.append(c)
	return out


## Measuring only: the richest of these blocks (one at random among equals).
func _exp_richest(cells: Array[Vector2i]) -> Vector2i:
	var best: Array[Vector2i] = []
	var most := -1
	for c in cells:
		if grid.nutrient(c) > most:
			most = grid.nutrient(c)
			best.clear()
		if grid.nutrient(c) == most:
			best.append(c)
	return best[_exp_rng.randi_range(0, best.size() - 1)]


func _exp_dig_logged(c: Vector2i, why: String) -> void:
	var had: int = grid.nutrient(c)
	if had > Eco.PREDATOR_SOIL_MAX:
		exp_seen.dug_t3 += 1
	elif had >= Eco.PREDATOR_SOIL_MIN:
		exp_seen.dug_ant += 1
	if _log:
		print("[eco] t=%.2f (experiment, %s) digging soil at %s holding %d" % [sim_time, why, c, had])
	do_dig(c, true)


## Measuring only: a player who digs whatever would hatch something bigger than a moss,
## without choosing: one block at random among those holding 10 or more.
func _exp_dig_any_once() -> void:
	exp_seen.turns += 1
	var cells := exp_diggable(Eco.PREDATOR_SOIL_MIN, Eco.SOIL_NUTRIENT_MAX)
	if not cells.is_empty():
		_exp_dig_logged(cells[_exp_rng.randi_range(0, cells.size() - 1)], "any")


## Measuring only: what a player who looks after the food chain digs next. They want
## `per_t3` ant units for every tier-three creature, counting the one the next rich block
## would add: short of that they dig ant soil ("ant"); with that many they dig the rich
## soil ("t3"). They also want `per_ant` crawling mosses for every ant unit, counting the
## new one (0: they do not look at the mosses): short of that they wait ("moss"). When the
## soil they want is not there they leave the rest alone ("").
static func exp_tend_wants(mosses: int, ant_units: int, tier3: int, per_ant: int, per_t3: int, ant_soil: bool, rich_soil: bool) -> String:
	if ant_units >= per_t3 * (tier3 + 1):
		return "t3" if rich_soil else ""
	if per_ant > 0 and mosses < per_ant * (ant_units + 1):
		return "moss"
	return "ant" if ant_soil else ""


func _exp_tend_once() -> void:
	var ant_soil := exp_diggable(Eco.PREDATOR_SOIL_MIN, Eco.PREDATOR_SOIL_MAX)
	var rich_soil := exp_diggable(Eco.PREDATOR_SOIL_MAX + 1, Eco.SOIL_NUTRIENT_MAX)
	var want := exp_tend_wants(count_alive(), ants_alive(), burrowers_alive(), exp_tend_moss, exp_tend_ratio, not ant_soil.is_empty(), not rich_soil.is_empty())
	exp_seen.turns += 1
	if ants_alive() >= exp_tend_ratio * (burrowers_alive() + 1):
		exp_seen.want_t3 += 1
		exp_seen.no_rich_soil += 1 if rich_soil.is_empty() else 0
	else:
		exp_seen.want_ant += 1
		if want == "moss":
			exp_seen.wait_moss += 1
		else:
			exp_seen.no_ant_soil += 1 if ant_soil.is_empty() else 0
	if want == "ant":
		_exp_dig_logged(_exp_richest(ant_soil), "tend: short of ants")
	elif want == "t3":
		_exp_dig_logged(_exp_richest(rich_soil), "tend: enough ants")


## Measuring only: where the nutrient is. "beside" = soil touching a tunnel (all a crawler
## can reach), "near" = soil within 3 cells of a tunnel (all a flower can reach).
func _print_trace() -> void:
	var beside := 0
	var near := 0
	var open := 0
	var rich := 0
	var rich_cells := 0
	var rich_beside := 0
	var usable := 0
	for y in grid.rows:
		for x in grid.cols:
			var c := Vector2i(x, y)
			if grid.is_open(c):
				open += 1
				continue
			var v: int = grid.nutrient(c)
			if v <= 0:
				continue
			var touches := false
			var close := false
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					if grid.is_open(c + Vector2i(dx, dy)):
						close = true
						if absi(dx) + absi(dy) == 1:
							touches = true
			beside += v if touches else 0
			near += v if close else 0
			if v >= Eco.PLANT_SKIPS_SOIL_FROM:
				rich += v
				rich_cells += 1
				rich_beside += v if touches else 0
			elif close:
				usable += v
	print("[trace+] t=%4.0f  soil cells holding %d or more: %d cells, %d nutrient (%d of it beside a tunnel); within 3 cells of a tunnel and under that: %d | diggable now: ant soil %d, richer %d" % [
		sim_time, Eco.PLANT_SKIPS_SOIL_FROM, rich_cells, rich, rich_beside, usable,
		exp_diggable(Eco.PREDATOR_SOIL_MIN, Eco.PREDATOR_SOIL_MAX).size(), exp_diggable(Eco.PREDATOR_SOIL_MAX + 1, Eco.SOIL_NUTRIENT_MAX).size()])
	print("[trace] t=%4.0f  soil %3d (beside %3d, near %3d)  carried %3d  buds+flowers hold %3d  pool %3d | crawling %3d  buds %2d  flowers %2d  ants %d  nests %d  tier3 %d  hp %s | open cells %d  born %d | dens %d (kept %d)  eggs %d  away %s" % [
		sim_time, grid.soil_total(), beside, near, carried_total(), collected_total(), grid.pool_total,
		count_alive(), count_alive(Plant.Stage.BUD), count_alive(Plant.Stage.FLOWER), ants_alive(), nests.size(), burrowers_alive(), _burrower_hp(), open, counts.born_dug + counts.born_brood, dens.size(), dens_kept(), eggs(), _keepers_away()])
	# ECO-018: the whole map by what a block would hatch, who holds the rest, and the tier-three
	# creatures by what they are doing.
	var cells := [0, 0, 0, 0]
	var holds := [0, 0, 0, 0]
	for y in grid.rows:
		for x in grid.cols:
			var c := Vector2i(x, y)
			if not grid.is_soil(c):
				continue
			var v: int = grid.nutrient(c)
			var k := 0 if v <= 0 else (1 if v <= Eco.SPAWN_MAX_SOIL_NUTRIENT else (2 if v <= Eco.PREDATOR_SOIL_MAX else 3))
			cells[k] += 1
			holds[k] += v
	var by_moss := 0
	for s in mosses:
		by_moss += s.carried
	var by_ants := 0
	for a in ants:
		by_ants += a.carried + a.body
	var by_nests := 0
	for n in nests:
		by_nests += n.held()
	var by_t3 := 0
	var n_ready := 0
	var n_hungry := 0
	for b in burrowers:
		by_t3 += b.carried
		if b.alive:
			n_ready += 1 if Rules.burrower_ready(b.fed, b.hp, b.carried) else 0
			n_hungry += 1 if Rules.burrower_hungry(b.hp) else 0
	var by_eggs := 0
	for d in dens:
		by_eggs += d.egg
	print("[trace3] t=%4.0f  soil cells holding 0: %d | 1-9: %d cells %d | 10-16: %d cells %d | 17+: %d cells %d || held by mosses %d  plants %d  ants %d  nests %d  tier3 %d  eggs %d  pool %d || tier3 %d  ready %d  hungry %d | dug out %d  hatched %d  died %d  eggs laid %d  dens dug %d  opened %d" % [
		sim_time, cells[0], cells[1], holds[1], cells[2], holds[2], cells[3], holds[3], by_moss, collected_total(), by_ants, by_nests, by_t3, by_eggs, grid.pool_total,
		burrowers_alive(), n_ready, n_hungry, counts.born_burrower, counts.egg_hatched, counts.burrower_died, counts.egg_laid, counts.den_dug, counts.den_breached]
		+ " | young out %d  eaten %d  safe %d" % [counts.young_out, counts.eaten_young, counts.young_safe])
	if counts.hero_in > 0 or not _hero_plan.is_empty():
		var hp_text := ""
		for h in heroes:
			if h.present:
				hp_text += "%d/%d " % [h.hp, h.hp_max]
		print("[traceH] t=%4.0f  heroes in the map %d  hp %s| came %d  fell %d  left %d | slain: mosses %d  ant units %d  ants %d  tier3 %d | tier3 strikes %d | brought in %d | hurt by %s" % [
			sim_time, heroes_present(), hp_text if hp_text != "" else "- ", counts.hero_in, counts.hero_fell, counts.hero_left, counts.slain_moss, counts.slain_ant_units, counts.slain_ants, counts.slain_t3, counts.t3_strikes, hero_brought, hero_damage])
	if dig_power_on or upgrades_on:
		print("[traceD] t=%4.0f  digging power %d (on %s, start %d) | dug %d  refused %d  earned %d  waves over %d | levels %s  upgrades %d  spent on them %d  due %s | alive by level: %s" % [
			sim_time, dig_power if dig_power_on else -1, dig_power_on, dig_power_start, dig_stats.dug, dig_stats.refused, dig_stats.earned, dig_stats.waves_over,
			tribe_level, dig_stats.upgrades, dig_stats.spent_on_upgrades, _upgrade_due, _level_census()])


func _process(delta: float) -> void:
	if _selftest:
		return
	if not paused and settling == 0 and not lost and not dungeon_holds():
		for i in _warp:
			if settling != 0 or lost or dungeon_holds():
				break                     # ECO-025: a wave has just ended; the settlement screen is up (ECO-030: or the run is lost; ECO-037: or one of the dungeon's screens is up)
			sim_advance(delta * (FAST if fast else 1.0))
	if _knock_lock > 0.0:
		_knock_lock = maxf(_knock_lock - delta, 0.0)
	if dungeon >= 0:
		_dungeon_clock_refresh()
		_dungeon_shots()
	var pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		pan.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		pan.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		pan.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		pan.y += 1.0
	if pan != Vector2.ZERO:
		_camera.position += pan.normalized() * PAN_SPEED * delta / _camera.zoom.x
		_clamp_camera()
	if _notice_t > 0.0:
		_notice_t -= delta
		if _notice_t <= 0.0:
			_notice.text = ""
	_stats.text = "土壤 %d · 携带 %d · 苞花累计 %d · 漂浮池 %d · 合计 %d / 初始 %d      爬行 %d · 花苞 %d · 花 %d · 蚂蚁 %d 队 %d 只 · 巢 %d · 三级 %d · 窝 %d（蛋 %d）%s      %s%s" % [
		grid.soil_total(), carried_total(), collected_total(), grid.pool_total,
		ledger_total(), initial_total, count_alive(), count_alive(Plant.Stage.BUD), count_alive(Plant.Stage.FLOWER), ants_alive(), ant_heads(), nests.size(), burrowers_alive(), dens.size(), eggs(),
		"" if counts.hero_in == 0 else " · 勇者 %d（来过 %d，倒下 %d，离开 %d）" % [heroes_present(), counts.hero_in, counts.hero_fell, counts.hero_left],
		"快进 ×4" if fast else "速度 ×1", "    已暂停" if paused else ""]
	if dig_power_on or upgrades_on:
		_refresh_title()
	if show_grid:
		_debug.queue_redraw()
	if _quit_after >= 0.0 and sim_time >= _quit_after:
		print("[eco] t=%.1f ledger %d / %d  soil %d  pool %d  alive %d crawling, %d buds, %d flowers, %d ant units (%d ants), %d nests  counts %s" % [sim_time, ledger_total(), initial_total, grid.soil_total(), grid.pool_total, count_alive(), count_alive(Plant.Stage.BUD), count_alive(Plant.Stage.FLOWER), ants_alive(), ant_heads(), nests.size(), counts])
		for n in nests:
			print("[eco] nest %d at %s: store %d, mother %s, %d units, %d fungus cells, brought in %d, age %.0f s" % [n.uid, n.cell, n.store, n.has_mother, n.workers_alive(), n.fungus.size(), n.hauled, n.age])
		for d in dens:
			var egg_text := "no egg"
			if d.has_egg:
				egg_text = "egg holding %d, hatches in %.0f s" % [d.egg, d.hatch_left] if d.hatch_left >= 0.0 else "egg %d/%d" % [d.egg, Eco.BURROWER_EGG_FULL]
			print("[eco] den %d at %s: %s, %s, age %.0f s" % [d.uid, d.cell, "shared" if shared_dens else ("kept by %d" % d.keeper.uid if d.keeper != null else "empty"), egg_text, d.age])
		if exp_dig_any > 0.0 or exp_tend > 0.0:
			print("[eco] experiment player %s" % [exp_seen])
		if counts.hero_in > 0:
			print("[eco] heroes: came %d, fell %d, left %d, still in %d | brought in %d | hurt by %s" % [counts.hero_in, counts.hero_fell, counts.hero_left, heroes_present(), hero_brought, hero_damage])
		if not skill_counts.is_empty():
			print("[eco] skills used: %s" % [skill_counts])
		if not trap_counts.is_empty() or not traps.is_empty():
			print("[eco] traps: %s, standing %d" % [trap_counts, traps.size()])
		if lord_cell.x >= 0 or lost:
			print("[eco] overlord: %s" % ("carried out, the run is lost" if lost else ("on %s, carried by hero %d" % [lord_cell, lord_carrier.uid] if lord_carrier != null else "on %s" % lord_cell)))
		if dig_power_on or upgrades_on:
			print("[eco] digging power: on %s, start %d, left %d | %s | levels %s | bought %s | still due %s | alive by level: %s" % [
				dig_power_on, dig_power_start, dig_power if dig_power_on else -1, dig_stats, tribe_level, upgrade_log, _upgrade_due, _level_census()])
		if dungeon >= 0:
			print("[eco] dungeon %d: wave %d of %d, phase %d, ranks so far %s, result %s" % [dungeon + 1, dungeon_wave, (_dungeon_spec().waves as Array).size(), dungeon_phase, dungeon_ranks, dungeon_result])
		if _stats_on:
			_print_soil_stats()
		get_tree().quit()
	var hover := Spec.cell_of(_world.get_local_mouse_position() / Spec.CELL_PX)
	map.set_hover(hover)

	if _shots_dir != "" and sim_time >= _shot_from + _shot_step * _shot_n:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/f_%02d.png" % [_shots_dir, _shot_n])
		_shot_n += 1
		if _shot_n >= _shot_count:
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if _dungeon_input(event):
		return                            # ECO-037: F1 to F4, and what a dungeon being played takes for itself
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and lost:
			_say("魔王被带走了，这一局已经输了：按 [R] 重来")
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and settling != 0:
			_say("升级画面开着：先按 Enter 或空格继续（继续以后结算）")
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var at := Spec.cell_of(_world.get_local_mouse_position() / Spec.CELL_PX)
			if not _pull_trap(at):        # ECO-033: a click on a trap pulls it out
				do_dig(at)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_drag = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_step_view(-1)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_step_view(1)
	elif event is InputEventMouseMotion and _drag:
		_camera.position -= event.relative / _camera.zoom.x
		_clamp_camera()
	elif event is InputEventKey and event.pressed and not event.echo and settling != 0:
		# ECO-025: on the settlement screen only these keys do anything
		match event.keycode:
			KEY_Q: _buy_by_key("moss")
			KEY_E: _buy_by_key("ant")
			KEY_C: _buy_by_key("t3")
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _end_settlement()
			KEY_ESCAPE: get_tree().quit()
	elif event is InputEventKey and event.pressed and not event.echo and lost:
		# ECO-030: the run is lost; only these keys do anything
		match event.keycode:
			KEY_R: do_reset()
			KEY_N: new_map()
			KEY_ESCAPE: get_tree().quit()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: start_demo()
			KEY_R: do_reset()
			KEY_N: new_map()
			KEY_F: fast = not fast
			KEY_P: paused = not paused
			KEY_G:
				show_grid = not show_grid
				_debug.queue_redraw()
			KEY_Z:
				view = (view + 1) % VIEW_ZOOM.size()
				_apply_view()
			KEY_J:
				shared_dens = not shared_dens
				_debug.queue_redraw()
				_say("三级魔物：窝是共用的，要下蛋才掏，蛋自己孵（第三次试验）" if shared_dens else "三级魔物：各有各的窝，蛋要亲代喂大（前两次试验；窝里现有的蛋没有了，养分回到周围的土）")
			KEY_H:
				if shared_dens:
					young_out = not young_out
					_say("三级魔物：幼体孵出时钻到通道里，走一段再钻进土；这段时间饿着的蚂蚁会咬它（第四次试验）" if young_out else "三级魔物：幼体直接在窝门那块土里出生（第三次试验）")
				else:
					_say("各有各的窝时幼体在土里出生；先按 J 回到窝共用")
			KEY_X:
				alert = not alert
				for b in burrowers:
					b.alert = alert
				_refresh_view_label()
				_say("三级魔物：警戒勇者（试验）。朝通道的面外 %d 格以内有勇者就停下、缩回背甲、探头盯着；勇者进了 1×3 照旧冲出；勇者走出视线 %.1f 秒后缩回去接着走" % [Eco.BURROWER_ALERT_SIGHT, Eco.BURROWER_ALERT_HOLD] if alert else "三级魔物：不警戒勇者（改之前：勇者进了 1×3 才有反应）")
			KEY_V:
				hunter = not hunter
				for b in burrowers:
					b.hunter = hunter
				_refresh_view_label()
				_say("三级魔物：土里的猎手（试验）。通道里 %.1f 秒一格、土里 %.1f 秒一格；在土里走着也会发现勇者，勇者一进它的 1×3 就冒出来（不再从墙里咬），被扑中的勇者吓晕 %.1f 秒（每个勇者进场后只晕一次）；出来以后站着对打；在通道里饿了会咬身边的蚂蚁单位；破土有土块和尘" %[Eco.BURROWER_HUNTER_STEP_OPEN, Eco.BURROWER_HUNTER_STEP_SOIL, Eco.BURROWER_HUNTER_SCARE] if hunter else "三级魔物：改之前的样子（通道里 %.1f 秒一格、土里 %.1f 秒一格；勇者在墙边那格时从墙里咬）" % [Eco.BURROWER_STEP_OPEN, Eco.BURROWER_STEP_SOIL])
			KEY_K:
				if shared_dens:
					_say("窝共用的时候没有守窝这回事；先按 J 回到前两次试验")
				else:
					stay_by_den = not stay_by_den
					_debug.queue_redraw()
					_say("三级魔物：有窝后守在窝门 %d 格以内（第一次试验）" % Eco.BURROWER_DEN_RANGE if stay_by_den else "三级魔物：有窝后照样到处走，只在要下蛋、要喂蛋时回窝（第二次试验）")
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS:
				var w: int = 11 if event.keycode == KEY_MINUS else (10 if event.keycode == KEY_0 else event.keycode - KEY_1 + 1)
				if send_wave(w) > 0:
					var who := ""
					for k: int in Eco.HERO_WAVES[w - 1]:
						var spec: Dictionary = Eco.HERO_KINDS[k]
						who += "  %s（%s）生命 %d 攻击 %d 防御 %d" % [spec.name, spec.job, spec.hp, spec.atk, spec.def]
					_say("原作二代 %s（第几关-第几波）的勇者从入口进来：%s" % [Eco.HERO_WAVE_NAMES[w - 1], who])
				else:
					_say("还没有入口：先挖开通道")
			KEY_M:
				fight_mode = (fight_mode + 1) % 4
				_refresh_view_label()
				_say(["勇者和魔物：身旁的都打（草案；苔每只都还手）", "勇者和魔物：只打挡路的（勇者只为挡在前面那一格的魔物停下，苔只在勇者挡了它的路时才打）", "勇者和苔：互不理会，勇者直接走过去", "勇者和魔物：原作的打法（身旁的都打；看得见、又打得穿自己防御的会追过去；苔只打挡了它路的勇者）"][fight_mode])
			KEY_I:
				hero_skills = not hero_skills
				_refresh_view_label()
				_say("勇者的鬥志和技能：%s；对之后进来的勇者生效（只在原作规则下有）" % ("开（鬥志、MP、九种技能，魔法师放魔法弹）" if hero_skills else "关（回到没有技能的样子）"))
			KEY_O:
				hero_orig = not hero_orig
				_refresh_view_label()
				_say("勇者的规则：原作代码的（速度按各人的帧数、伤害 攻击 − 防御 ＋ 1、一波的人共用探路的图、倒下时养分一半回土）；对之后进来的勇者生效" if hero_orig else "勇者的规则：改之前的（1 秒一格、伤害 ＋ 2、各记各的路、养分全部回土）；对之后进来的勇者生效")
			KEY_L:
				dig_power_on = not dig_power_on
				if dig_power_on:
					dig_power = dig_power_start
					dig_stats.dug = 0
					dig_stats.earned = 0
				_say("挖掘力：开。开局 %d 点，挖一格花 %d 点，花完不能挖；每一波勇者打完按原作二代的算式结算（剩下的 × 1.2 ＋ 军力奖励 ＋ 时间奖励）" % [dig_power_start, Eco.DIG_COST] if dig_power_on else "挖掘力：关。想挖多少挖多少（升级不花钱）")
			KEY_F5:
				hero_sight_job = not hero_sight_job
				_refresh_view_label()
				_say("勇者追魔物时看哪里：照原作，按职业和朝向只看身边一两格（剑士一圈 8 格；战士前方 1 格、两侧各 2 格；魔法师和猎人前方 1 格、两侧各 1 格，朝左右时另加上下两行里往前隔 2 到 4 格的各 3 格）。[G] 的调试显示里用黄框标出" if hero_sight_job else "勇者追魔物时看哪里：15×9 的一整块、5 步以内（改之前的样子）")
			KEY_U:
				upgrades_on = not upgrades_on
				_say("升级：开。一波勇者打完时游戏暂停、出升级画面（继续以后才结算），在那里按 [Q] [E] [C] 给苔、蚂蚁、三级魔物换下一种；只影响之后出生的（试验）" if upgrades_on else "升级：关。之后出生的都是第一种；已经出生的不变")
			KEY_Q: _buy_by_key("moss")
			KEY_E: _buy_by_key("ant")
			KEY_C: _buy_by_key("t3")
			KEY_T: _put_at_mouse("t3")
			KEY_Y: _put_at_mouse("ant")
			KEY_B: _lord_at_mouse()
			KEY_TAB: next_map_size()          # ECO-037 (F1 to F4 are dealt with in _dungeon_input)
			KEY_ESCAPE: get_tree().quit()


# ------------------------------------------------------------------ view and hud

func _view_zoom() -> float:
	var z := VIEW_ZOOM[view]
	if z > 0.0:
		return z
	var fit_w: float = 1280.0 / (grid.cols * Spec.CELL_PX)
	var fit_h: float = (720.0 - HUD_TOP - HUD_BOTTOM) / (grid.rows * Spec.CELL_PX)
	return minf(fit_w, fit_h)


func _apply_view() -> void:
	var z := _view_zoom()
	_camera.zoom = Vector2(z, z)
	if VIEW_ZOOM[view] == 0.0:
		_camera.position = Vector2(grid.cols, grid.rows) * 0.5 * Spec.CELL_PX + Vector2(0, (HUD_BOTTOM - HUD_TOP) * 0.5 / z)
	_clamp_camera()
	_refresh_view_label()


## The line under the stats: the view, the map, and which of the two den trials is running.
func _refresh_view_label() -> void:
	if _view_label == null or grid == null:
		return
	_view_label.text = "视图：%s  [Z / 滚轮]    地图 %d×%d%s    三级魔物：%s    勇者：%s，%s [M]" % [VIEW_NAME[view], grid.cols, grid.rows,
		"  种子 %d [N 换图]" % map_seed if map_kind == "gen" else "（固定测试图）",
		(("窝共用，%s  [J、H 切换]" % ("幼体出土、蚂蚁会咬" if young_out else "幼体在土里出生")) if shared_dens else ("各有各的窝，%s  [J、K 切换]" % ("守在窝附近" if stay_by_den else "不守窝"))) + ("，土里的猎手 [V]" if hunter else "，改前的走法 [V]") + ("，警戒勇者 [X]" if alert else "，不警戒 [X]"),
		"[1]–[9][0][-] 放原作二代前三关的各波" if dungeon < 0 else "关卡流程里按波自己来",
		["身旁的都打", "只打挡路的", "苔不参战", "原作的打法"][fight_mode] + ("" if hero_orig else "（旧规则 [O]）") + ("" if hero_skills or not hero_orig else "（无技能 [I]）") + ("" if hero_sight_job or not hero_orig or fight_mode != 3 else "（追击看 15×9 [F5]）")]
	_refresh_title()


## The top line. With ECO-024's switches off: the scene's title and the trials' keys. In a
## dungeon (ECO-037): where it stands.
func _refresh_title() -> void:
	if _title == null:
		return
	if dungeon >= 0:
		var born := ""
		for tribe: String in Eco.TRIBES:
			born += "%s%s" % ["" if born == "" else "、", Eco.SPECIES_NAMES[tribe][tribe_level[tribe] - 1]]
		_title.add_theme_font_size_override("font_size", 14)
		_title.text = "%s · 第 %d / %d 波（%s）      挖掘力 %d      军力 %d      之后出生的：%s      [R] 这一关重来  [F4] 回自由模式" % [
			_dungeon_spec().name, dungeon_wave, (_dungeon_spec().waves as Array).size(), _dungeon_wave_name(), dig_power, army_total(), born]
		return
	if not dig_power_on and not upgrades_on:
		_title.add_theme_font_size_override("font_size", 16)
		_title.text = "苔与蚂蚁 · 生态循环试验：苔出生、搬运、结苞、开花、繁殖；蚂蚁吃苔、花苞和花      试验：[L] 挖掘力  [U] 升级  [F1–F3] 关卡流程  [Tab] 地图大小"
		return
	_title.add_theme_font_size_override("font_size", 14)
	var text := "挖掘力 %d（开局 %d，挖掉 %d，各波补了 %d）[L 关]" % [dig_power, dig_power_start, dig_stats.dug, dig_stats.earned] if dig_power_on else "挖掘力：不限 [L 开]"
	if upgrades_on:
		text += "      升级 [U 关]："
		for tribe: String in Eco.TRIBES:
			text += "%s  " % Eco.SPECIES_NAMES[tribe][tribe_level[tribe] - 1]
		text += "（一波打完时在升级画面里换下一种）"
	else:
		text += "      升级：关 [U 开]"
	_title.text = text


## Wheel: step between 48, 64 and 83 px per cell (and the whole-map view below 48).
func _step_view(dir: int) -> void:
	var order: Array[int] = [3, 1, 0, 2]
	var i := clampi(order.find(view) + (-dir), 0, order.size() - 1)
	view = order[i]
	_apply_view()


## Keep the map on screen: it may scroll until its edge meets the HUD bars, no further.
func _clamp_camera() -> void:
	var z := _camera.zoom.x
	var half := Vector2(640.0, 360.0) / z
	var lo := Vector2(0, -HUD_TOP / z) + half
	var hi := Vector2(grid.cols, grid.rows) * Spec.CELL_PX + Vector2(0, HUD_BOTTOM / z) - half
	for k in 2:
		if lo[k] > hi[k]:
			_camera.position[k] = (lo[k] + hi[k]) * 0.5
		else:
			_camera.position[k] = clampf(_camera.position[k], lo[k], hi[k])


func _say(text: String) -> void:
	if _notice != null:
		_notice.text = text
		_notice_t = 3.0


func _caption(text: String, pos: Vector2, size: Vector2, font_size: int, col := Color(0.95, 0.9, 0.82)) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 5)
	return l


## A text panel is made as tall as the text its label holds, with the label's own margin under
## the text as above it.
func _fit_panel(panel: ColorRect, label: Label) -> void:
	label.size.y = 0.0
	panel.size.y = label.get_minimum_size().y + label.position.y * 2.0


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	var grey := Color(0.78, 0.74, 0.7)
	for r: Rect2 in [Rect2(0, 0, 1280, HUD_TOP), Rect2(0, 720 - HUD_BOTTOM, 1280, HUD_BOTTOM)]:
		var bar := ColorRect.new()
		bar.position = r.position
		bar.size = r.size
		bar.color = Color(0.06, 0.04, 0.07, 0.86)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(bar)
	_title = _caption("", Vector2(0, 4), Vector2(1280, 24), 16)
	hud.add_child(_title)
	_view_label = _caption("", Vector2(0, 640), Vector2(1280, 20), 13, grey)
	hud.add_child(_view_label)
	_stats = _caption("", Vector2(0, 618), Vector2(1280, 22), 14)
	hud.add_child(_stats)
	_notice = _caption("", Vector2(0, 662), Vector2(1280, 22), 15, Color(1.0, 0.92, 0.6))
	hud.add_child(_notice)
	# ECO-025: the settlement screen, a plain panel for now (no art yet)
	_settle_panel = ColorRect.new()
	_settle_panel.position = Vector2(110, 168)
	_settle_panel.size = Vector2(1060, 288)        # ECO-028: one more line, the time bonus (ECO-037: its height follows its text when it is put up)
	_settle_panel.color = Color(0.06, 0.04, 0.07, 0.93)
	_settle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settle_panel.visible = false
	hud.add_child(_settle_panel)
	_settle_label = _caption("", Vector2(24, 16), Vector2(1012, 256), 15)
	_settle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settle_panel.add_child(_settle_label)
	# ECO-030: the run is lost
	_lose_panel = ColorRect.new()
	_lose_panel.position = Vector2(340, 250)
	_lose_panel.size = Vector2(600, 128)
	_lose_panel.color = Color(0.1, 0.03, 0.05, 0.94)
	_lose_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lose_panel.visible = false
	hud.add_child(_lose_panel)
	_lose_panel.add_child(_caption("魔王被带走了\n\n勇者把魔王扛回了入口，这一局输了。\n[R] 重来    [N] 换图    [Esc] 退出", Vector2(20, 14), Vector2(560, 100), 16))
	# ECO-037: the dungeon's countdown under the top bar, and its screens (plain panels, no art yet)
	_dungeon_clock = _caption("", Vector2(0, HUD_TOP + 6.0), Vector2(1280, 30), 22, Color(1.0, 0.92, 0.6))
	hud.add_child(_dungeon_clock)
	_dungeon_panel = ColorRect.new()
	_dungeon_panel.color = Color(0.06, 0.04, 0.07, 0.93)
	_dungeon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dungeon_panel.visible = false
	hud.add_child(_dungeon_panel)
	_dungeon_label = _caption("", Vector2(24, 14), Vector2(100, 100), 15)
	_dungeon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dungeon_panel.add_child(_dungeon_label)
	hud.add_child(_caption("左键挖土（苔越满养分越多，金纹 = 10 以上，挖开出蚂蚁）  右键拖动或 WASD 平移  [Space] 演示  [R] 重置  [N] 换图  [T][Y] 试放三级/蚂蚁  [B] 放魔王  [I] 技能  [F] 快进  [P] 暂停  [G] 数值  [Z] 尺寸  [Esc] 退出",
		Vector2(0, 690), Vector2(1280, 22), 13, grey))


## For the numbers view: which species, on a creature that is not of its tribe's first.
func _level_text(t: Node2D) -> String:
	return "" if t.level <= 1 else " %d型" % t.level


func _draw_debug() -> void:
	if not show_grid:
		return
	var u := Spec.CELL_PX
	var font := ThemeDB.fallback_font
	for y in grid.rows:
		for x in grid.cols:
			var c := Vector2i(x, y)
			_debug.draw_rect(Rect2(Vector2(c) * u, Vector2(u, u)), Color(1, 1, 1, 0.06), false, 1.0)
			if grid.is_soil(c) and grid.nutrient(c) > 0:
				_debug.draw_string_outline(font, Vector2(c) * u + Vector2(4, 16), str(grid.nutrient(c)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.9))
				_debug.draw_string(font, Vector2(c) * u + Vector2(4, 16), str(grid.nutrient(c)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.95, 0.6))
	for s in mosses:
		# Logical footprint (one cell) and what it carries / how many moves since the last check.
		_debug.draw_rect(Rect2(Vector2(s.cell) * u, Vector2(u, u)), Color(0.45, 0.9, 1.0, 0.9), false, 1.5)
		var at: Vector2 = s.position + Vector2(-18, -24)
		var text := "HP%d 养%d 步%d%s" % [s.hp, s.carried, s.moves_since_ecology, _level_text(s)]
		_debug.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
		_debug.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.7, 0.95, 1.0))
	for a in ants:
		if not a.alive:
			continue
		_debug.draw_rect(Rect2(Vector2(a.cell) * u + Vector2(2, 2), Vector2(u - 4, u - 4)), Color(1.0, 0.7, 0.3, 0.9), false, 1.5)
		var at: Vector2 = a.position + Vector2(-26, -30)
		var text := "%s%d只 HP%d 养%d%s%s" % ["工" if a.nest != null else "蚁", a.members, a.hp, a.carried, " 回巢" if a.homing else "", _level_text(a)]
		_debug.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
		_debug.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.85, 0.55))
	for n in nests:
		_debug.draw_rect(Rect2(Vector2(n.cell) * u + Vector2(1, 1), Vector2(u - 2, u - 2)), Color(0.87, 0.83, 0.92, 0.95), false, 2.0)
		var at := Vector2(n.cell) * u + Vector2(4, 30)
		var text := "巢 存%d%s 工%d 菌%d" % [n.store, " 母" if n.has_mother else "", n.workers_alive(), n.fungus.size()]
		_debug.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
		_debug.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.93, 0.9, 1.0))
	for t in burrowers:
		if not t.alive:
			continue
		_debug.draw_rect(Rect2(Vector2(t.cell) * u + Vector2(4, 4), Vector2(u - 8, u - 8)), Color(0.8, 0.65, 1.0, 0.9), false, 1.5)
		var at := Vector2(t.cell) * u + Vector2(4, 44)
		var text := "三级 HP%d 养%d %s%s" % [t.hp, t.carried, ["发懵", "走", "钻入", "土里", "探头", "咬", "钻出", "困住", "", "掏窝", "下蛋", "被蚂蚁咬住", "突袭", "对打", "探头咬"][t.phase],
			" 有窝" if t.den != null else (" 幼体" if t.young else (" 要下蛋" if shared_dens and breeding and Rules.burrower_ready(t.fed, t.hp, t.carried) else ""))]
		text += _level_text(t)
		_debug.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
		_debug.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.78, 1.0))
	for d in dens:
		_debug.draw_rect(Rect2(Vector2(d.cell) * u + Vector2(2, 2), Vector2(u - 4, u - 4)), Color(0.93, 0.89, 0.81, 0.95), false, 1.5)
		var at := Vector2(d.cell) * u + Vector2(4, 16)
		var text := "窝 %s%s" % ["有主" if d.keeper != null else "空", " 蛋%d/%d" % [d.egg, Eco.BURROWER_EGG_FULL] if d.has_egg else ""]
		if shared_dens:
			text = "窝 蛋%d 还有%d秒" % [d.egg, ceili(d.hatch_left)] if d.has_egg else "窝 空"
		_debug.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
		_debug.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.96, 0.93, 0.85))
		if d.keeper != null and stay_by_den:
			# the stretch of wall its keeper stays on
			var field: Dictionary = Rules.den_field(d.cell, grid)
			for c: Vector2i in field:
				if int(field[c]) <= Eco.BURROWER_DEN_RANGE:
					_debug.draw_rect(Rect2(Vector2(c) * u + Vector2(7, 7), Vector2(u - 14, u - 14)), Color(0.8, 0.65, 1.0, 0.45), false, 1.0)
		elif d.keeper != null:
			# it roams: a line to wherever its keeper is now
			_debug.draw_dashed_line(Spec.center(d.cell) * u, d.keeper.position, Color(0.8, 0.65, 1.0, 0.7), 2.0, 8.0)
	for p in plants:
		if not p.alive:
			continue
		_debug.draw_rect(Rect2(Vector2(p.cell) * u + Vector2(3, 3), Vector2(u - 6, u - 6)), Color(1.0, 0.6, 0.85, 0.9), false, 1.5)
		var at := Vector2(p.cell) * u + Vector2(4, u - 6)
		var text := "%s HP%d 累%d" % ["苞" if p.stage == Plant.Stage.BUD else "花", p.hp, p.collected]
		_debug.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
		_debug.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.8, 0.92))
	for h in heroes:
		if not h.present:
			continue
		# what it has looked at so far, and where it stands
		for c: Vector2i in h.seen:
			_debug.draw_rect(Rect2(Vector2(c) * u + Vector2(26, 26), Vector2(u - 52, u - 52)), Color(0.91, 0.93, 0.95, 0.55))
		_debug.draw_rect(Rect2(Vector2(h.cell) * u + Vector2(1, 1), Vector2(u - 2, u - 2)), Color(0.91, 0.93, 0.95, 0.95), false, 2.0)
		# ECO-039: the cells it looks at, the way it faces now, for a creature to go after
		if hero_sight_job and h.as_original and fight_mode == 3:
			var near: Dictionary = Rules.hero_reach(h.cell, grid, Eco.HERO_SIGHT_STEPS, h.order)
			for step: Vector2i in Rules.hero_sight(h.job, h.dir):
				if near.first.has(h.cell + step):
					_debug.draw_rect(Rect2(Vector2(h.cell + step) * u + Vector2(9, 9), Vector2(u - 18, u - 18)), Color(1.0, 0.8, 0.25, 0.85), false, 2.0)
		var at: Vector2 = h.position + Vector2(-30, -44)
		var text := "勇者（%s）HP%d/%d 攻%d 防%d 看过%d格 击杀%d" % [Eco.HERO_KINDS[h.kind].name, h.hp, h.hp_max, h.atk, h.def, h.seen.size(), h.kills]
		_debug.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.9))
		_debug.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.93, 0.95, 1.0))
