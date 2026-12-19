extends RefCounted
## Numbers and layout of the ecology test (tasks ECO-001, ECO-002).
## Rules follow the mechanism baseline in PROJECT_STATE.md, taken from the old Unity
## project's final code, with the agreed fixes (bud takes over the carried nutrient
## once; every exit path settles it exactly once). The whole life cycle is live:
##   dig nutrient soil -> moss is born -> walks straight, turns when blocked ->
##   absorbs / releases nutrient with neighbouring soil, loses HP as it walks ->
##   weak with enough nutrient: bud; out of HP without: starves ->
##   bud draws nutrient from around it -> flower -> new mosses.
## Not here: predation, heroes, magic.

const STEP_SECONDS := 1.0            ## one cell per second, shown as continuous motion
const NUTRIENT_CAPACITY := 3         ## most a moss carries
const ABSORB_AT_OR_BELOW := 1        ## carrying this or less: take 1 from a neighbour soil
const RELEASE_AT_OR_ABOVE := 2       ## carrying this or more: give the surplus away
const KEEP_ON_RELEASE := 1           ## what it keeps after releasing
const ECOLOGY_COOLDOWN_MOVES := 2    ## completed moves between two absorb / release checks
const SPAWN_MAX_SOIL_NUTRIENT := 9   ## mosses hatch from soil holding 1..9 (as in the original game)
const PREDATOR_SOIL_MIN := 10        ## soil holding 10..16 hatches an ant unit, which takes all of it
const PREDATOR_SOIL_MAX := 16
const PLANT_SKIPS_SOIL_FROM := 11    ## buds and flowers never draw from soil holding this much or more
const SOIL_NUTRIENT_MAX := 99        ## most one soil block holds, as in the original game (ECO-011). Nothing is put into a full block.
const DEATH_SCATTER_RING := 3        ## starved / withered nutrient returns to soil within this ring (7x7)
const SCATTER_MAX_RING := 3          ## dig leftovers go to the nearest ring of soil, up to this far
const HATCH_SECONDS := 0.7           ## pop-out animation before the first step

# --- crawler HP (weakening). Counted only on completed moves; standing still costs nothing.
const HP_INITIAL := 16
const HP_MAX := 21
const HP_COST := 1                   ## lost every HP_COST_EVERY_MOVES completed moves
const HP_COST_EVERY_MOVES := 2
const HP_HEAL_ON_ABSORB := 1         ## releasing does not heal

# --- crawler -> bud, or starvation
const BUD_HP_THRESHOLD := 2          ## HP at or below this ...
const BUD_REQUIRED_NUTRIENT := 2     ## ... and carrying at least this: becomes a bud
## Out of HP while carrying less: starves; what it carried goes to the floating pool.

# --- bud (does not move, does not attack)
const BUD_MAX_HP := 10
const BUD_RADIUS := 2                ## draws from soil within this Chebyshev radius (5x5)
const BUD_TO_FLOWER := 8             ## collected nutrient that makes it bloom
const BUD_STARVE_TICKS := 3          ## ticks in a row with nothing drawn before it loses HP
const BUD_HP_DECAY := 1

# --- flower
const FLOWER_MAX_HP := 21
const FLOWER_RADIUS := 3             ## 7x7
const FLOWER_MAX_COLLECT := 11
const FLOWER_HP_DECAY := 4           ## every tick: a flower lasts about six seconds

# --- reproduction, when the flower's HP runs out
const SPAWN_MAX := 5
const NUTRIENT_PER_SPAWN := 2        ## count = min(SPAWN_MAX, collected / NUTRIENT_PER_SPAWN); each newborn carries this much
const SPAWN_DELAY_MAX := 2.0         ## each newborn waits random(0, this) seconds before moving
## ECO-009, decided by the user on 2026-11-24: nutrient never disappears. A newborn carries
## its share of what the flower collected, and the leftover (e.g. 11 collected, 5 born,
## 1 left) returns to the soil around the flower by the death rule. This replaces the
## earlier "spent on reproduction" entry and the 2026-11-19 choice to pool the leftover.

# --- ant unit (二级魔物「群」, stage one: no nest). Task ECO-006. Except where noted these are
# first values chosen by the AI, to be tuned from demo runs; the original game gives only
# "eats below a threshold" (larva: born 23 HP, max 64, eats under 44).
const ANT_MEMBERS := 2               ## ants in one unit (decided by the user)
const ANT_HP_INITIAL := 40           ## total of the unit
const ANT_HP_MAX := 64               ## with both ants alive; half of it with one
const ANT_MEMBER_HP := 20            ## one share: under this with two ants alive, one dies for good
const ANT_EAT_BELOW_HP := 44         ## eats only when its HP is under this (original larva value); half of it with one ant left (ECO-012)
const ANT_HP_COST := 1               ## lost every ANT_HP_COST_EVERY_MOVES completed moves; standing or eating costs nothing
const ANT_HP_COST_EVERY_MOVES := 3   ## ECO-010: was every move, which needed a prey every 6-7 s and starved every unit
const ANT_BITE_SECONDS := 0.8        ## one round of bites
const ANT_BITE_DAMAGE := 6           ## per living ant, per round
const ANT_BITE_HEAL := 3             ## per living ant, per round
const ANT_NUTRIENT_CAPACITY := 30    ## what does not fit returns to the soil around by the death rule (ECO-013; it went to the floating pool before)
# ECO-013: ants walk as the insects of the original game do, not as the moss does: straight
# along a corridor, round every corner, a random way at a junction, back only at a dead end.
const ANT_TURNS_AT_JUNCTIONS := true ## false: the moss's walk (straight on through junctions), as before ECO-013
const ANT_REACH := 0.6               ## cells: a crawling moss this close to the unit's cell centre can be caught

# --- ant nest (「群」 stage two, main loop). Task ECO-007. Every number here is a first value
# chosen by the AI; ECO-010 tuned the ant's upkeep and added eating from the store.
# Settling: a wild unit must be mature, then rolls once on every cell it reaches.
const NEST_MATURE_CARRIED := 30      ## carrying this much (a full load) ...
const NEST_MATURE_FED_WITHIN := 12   ## ... having eaten within this many moves, with both ants alive
const NEST_CHANCE_DEAD_END := 1.0    ## base chance on a cell with one way out
const NEST_CHANCE_CORRIDOR := 0.03   ## ... with two ways out
const NEST_CHANCE_JUNCTION := 0.0    ## ... with three or four: never
const NEST_UNIT_CAP := 12            ## the chance falls to 0 as the living ant units on the map reach this
const NEST_SCENT := 8                ## corridor steps around a nest where nobody else settles; a mature wild unit there joins it
# The nest itself.
const NEST_FUNGUS_HOLDS := 20        ## store shown by one fungus cell
const NEST_FUNGUS_MAX := 4           ## fungus cells of one nest; the store cap is MAX * HOLDS
const NEST_FUNGUS_STEP := 2.0        ## seconds between two fungus cells appearing or going
const NEST_WORKER_MAX := 3           ## ant units of one nest, the founders included
const NEST_MOTHER_COST := 50         ## store spent to raise the mother; she holds it until she dies
const NEST_WORKER_COST := 20         ## store spent on a new unit; the unit holds it until it dies
const NEST_WORKER_RESERVE := 10      ## store that must be left after paying for a unit
const NEST_WORKER_EVERY := 20.0      ## seconds the mother needs for one unit
const NEST_UPKEEP_EVERY := 30.0      ## the mother moves 1 point from the store into the soil this often (ECO-010: was 10)
const NEST_MOTHER_STARVE := 180.0    ## seconds on an empty store before the mother dies (ECO-010: was 60)
# Workers.
const WORKER_HAUL := 10              ## carrying this or more: walk home by the shortest way
const WORKER_LEASH := 14             ## corridor steps from the nest where a worker turns back
# ECO-010: a hungry worker standing on its nest cell eats from the store until it is full.
# What it eats passes into the soil around the nest, like the mother's upkeep.
const WORKER_STORE_HEAL := 5         ## HP gained per point eaten from the store
const WORKER_HOME_BELOW_HP := 30     ## a unit this weak (half of it with one ant left) walks home to eat, while the store holds something
# ECO-012: a worker that is not hungry can take the prey it walks onto, for the nest: it gains
# no HP from those bites and stops once it carries WORKER_HAUL (it is on its way home).
# Measured and switched OFF (level 0): at every other level the moss was gone two to four
# times sooner and the nests brought in no more. Kept as a switch for when tier three is in.
# ECO-012: a worker left with one ant gets its second ant back on the nest cell, once it has
# come home WORKER_REFILL_VISITS times on its own business since it lost the other (the user:
# three or four times). The mother raises it, so the nest needs her; the price is half a
# unit and stays on the unit as `body`.
const WORKER_GATHER_LEVEL := 0       ## what such a worker takes: 0 nothing (it hunts only when hungry), 1 flowers, 2 buds and flowers, 3 crawling moss too
const WORKER_REFILL_COST := 10       ## store spent on the one ant (half of NEST_WORKER_COST)
const WORKER_REFILL_VISITS := 3      ## times it must have stood on the nest cell with one ant

# --- tier-three creature, stage one (ECO-014, design DES-002): one creature, no breeding.
# Soil holding more than PREDATOR_SOIL_MAX hatches one and it takes all the block held. It
# lives in the soil blocks that touch a tunnel. Every number below was chosen by the AI to
# get it running; none has been tuned.
const BURROWER_HP_INITIAL := 60
const BURROWER_HP_MAX := 90
const BURROWER_EAT_BELOW_HP := 60    ## hungry under this: it looks for ant units and lies in wait for them
const BURROWER_HP_COST := 1          ## lost every BURROWER_HP_COST_EVERY_MOVES completed moves, in the soil or in the open; waiting costs nothing
const BURROWER_HP_COST_EVERY_MOVES := 2
const BURROWER_BITE_HEAL := 20       ## HP gained from one ant (one ant's share of a unit's HP)
const BURROWER_BITE_SECONDS := 0.6   ## the head shoots out of the wall and back
const BURROWER_BITE_HIT_AT := 0.3    ## seconds into that where the ant is taken
const BURROWER_KEEP := 5             ## carrying more than this, it leaves 1 point in every soil block it moves out of
const BURROWER_STEP_SOIL := 1.5      ## seconds per block inside the soil
const BURROWER_STEP_OPEN := 1.0      ## seconds per cell in a tunnel
const BURROWER_DAZE := 1.6           ## seconds it sits stunned after hatching or being dug out
const BURROWER_OPEN_WALK := 6        ## cells it walks in the open before it goes into the wall beside it
const BURROWER_DIVE := 0.7           ## seconds to go into, or come out of, a block
const BURROWER_SIGHT := 3            ## tunnel steps from the cell it looks out on within which it notices an ant unit
const BURROWER_PATIENCE := 12.0      ## seconds it waits with its head out
const BURROWER_LURK_GAP := 3         ## blocks it moves on before it lies in wait again after giving up

# --- tier-three creature, stage two (ECO-016): a trial of the second draft of DES-002, built
# so that the user can watch it; the draft is not settled. A creature that has spread what it
# had to spare digs a den one block behind the wall it lives in, where the soil is thick (the
# block touches no tunnel, not even at a corner), and from then on keeps to the wall near
# it. Not hungry, it lays one egg there. Each time it comes to the den's door it gives the egg
# what it carries above BURROWER_KEEP, and at BURROWER_EGG_FULL the egg hatches. Digging a
# block right beside a den opens it: the den is gone and the egg is broken. Every number
# below was chosen by the AI to get it running; none has been tuned.
# ECO-017, a second trial after the user saw the first: "keeps to the wall near it" is taken
# out (BURROWER_STAYS_BY_DEN is false). A creature with a den roams as one without, and walks
# home only to lay or to feed its egg. Nothing else differs between the two trials.
const BURROWER_BREEDS := true        ## switch: false gives stage one back (no dens, no eggs)
const BURROWER_STAYS_BY_DEN := false ## switch: true gives the first trial back (ECO-016), where the keeper stays within BURROWER_DEN_RANGE of its den's door
const BURROWER_DEN_SPACING := 13     ## no den is dug nearer than this to another one, kept or empty (cells; the larger of the two offsets)
const BURROWER_DEN_RANGE := 4        ## wall blocks from its den's door within which the keeper stays (only with BURROWER_STAYS_BY_DEN)
const BURROWER_LAY_CLEAR := 5        ## it does not lay while another creature is within this many cells of the den (the larger of the two offsets)
const BURROWER_DEN_SECONDS := 3.0    ## digging the den out
const BURROWER_DEN_LEAVE_HP := 20    ## under this it gives the den up
const BURROWER_LAY_SECONDS := 4.0    ## laying the egg; it does not move and loses no HP meanwhile
const BURROWER_LAY_HP := 20          ## HP laying costs
const BURROWER_EGG_FULL := 17        ## nutrient at which the egg hatches: what tier-three soil starts at
# ECO-018, a third trial (the user: test first, with one side of a wall being enough, and the
# whole ecology in). Dens are shared: none has a keeper, any creature may lay in an empty one,
# one egg to a den. A creature is ready to lay when it has eaten since it was born or last
# laid, is not hungry and carries more than BURROWER_KEEP; while it is ready it does not drop
# what it carries. Ready, it walks to the nearest empty den within BURROWER_DEN_REACH wall
# blocks; with none that near it digs one right behind its block (same ground and spacing as
# in the first two trials). At the door it lays: the egg takes what it carries above
# BURROWER_KEEP, up to BURROWER_EGG_FULL (without that cap a creature dug out of a block
# holding 99 put all of it into its egg, and the load went on from egg to egg instead of
# into the soil). The egg hatches by itself BURROWER_HATCH_SECONDS later, and the young one
# starts in the soil at the den's door holding what the egg held. A creature's death no
# longer touches a den. The rules for laying have not been discussed with the user: they are
# the AI's choices to get the trial running. Not used by this trial: BURROWER_DEN_RANGE and
# BURROWER_DEN_LEAVE_HP.
const BURROWER_SHARED_DENS := true   ## switch: false gives the first two trials back (every creature keeps a den of its own and feeds its egg)
const BURROWER_DEN_REACH := 12       ## wall blocks: a creature ready to lay walks to an empty den this near; with none it digs (chosen by the AI)
const BURROWER_HATCH_SECONDS := 20.0 ## an egg hatches by itself this long after it is laid (the original game: 18 s in the first, about 20 s in the second)
# ECO-019, a fourth trial (the user: start from the tier-two creatures). In the original game
# the insects eat the lizard men's eggs. Here a den is sealed and no ant reaches an egg, so
# the young one comes out to where the ants are: when an egg hatches it breaks out of the wall
# at the den's door into the tunnel cell beside it, sits stunned and walks a few cells exactly
# as a creature dug out by the player does (BURROWER_DAZE, BURROWER_OPEN_WALK), and then goes
# into a wall. Until it is inside the soil for the first time it is "young": a hungry ant
# unit that meets it catches it, holds it and eats it the way it eats a crawling moss, and
# what the young one held goes to the unit. A door with no tunnel cell right beside it lets
# nothing out: that young one starts in the soil, as in the third trial. Chosen by the AI.
const BURROWER_YOUNG_COMES_OUT := true ## switch: false gives the third trial back (the young one starts in the soil at the den's door)
const ANT_EATS_YOUNG := true           ## switch for measuring: false = it comes out, but the ants leave it alone
const ANT_YOUNG_BEFORE_MOSS := false   ## on a cell with both, a hungry unit takes: false = the moss, bud or flower first (the original game: moss before eggs), true = the young one first

# --- hero, stage one (ECO-020, design DES-003): a trial of the first draft, built so that the
# user can watch it. One hero, no skills, no overlord. It comes in at the entrance and walks
# the tunnels the way the second original game's heroes do: it remembers the cells it has
# seen; on each cell it counts, for each of the four cells beside it, how many unseen tunnel
# cells lie beside that one, and goes where the count is largest (equal counts: its fixed
# order of directions); with nothing new it goes back the way it came, and back at the
# entrance it leaves. Cells dug after it came in are not new ground, but it may step over
# them. With a creature on its own cell or right beside it, it stops and hits: own cell, up,
# left, right, down; one blow lands on everything standing on that cell. Damage both ways is
# (attack - defence) + 2, never under 2 (the second original game). Crawling mosses and ant
# units next to a hero stop and hit back; a tier-three creature strikes out of the wall
# (DES-002, stage three). A hero that falls leaves the nutrient it brought in the soil around
# it by one pass of the death rule; what finds no room never enters the map. Buds, flowers,
# nests, dens and eggs take no part. Every number is a placeholder the AI took from the
# original games' tables; none has been tuned.
const HERO_STEP_SECONDS := 1.0       ## seconds per cell (the sources give no speed)
const HERO_HIT_SECONDS := 1.0        ## one blow (the sources give no interval)
const HERO_HIT_AT := 0.45            ## seconds into a blow where it lands
const HERO_ORDER: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]   ## on equal counts: down, left, right, up (one of the original's four orders)
const HERO_STRIKE_ORDER: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]   ## where it looks for something to hit: its own cell, then up, left, right, down
# ECO-022 (the user: change to the book's numbers first, as a reference from the original
# game; our creatures will work differently later anyway). ECO-023 (the user: the second and
# third original games are the reference, not the first): the heroes are the nineteen of the
# second original game's first three dungeons, in the order they come. HP, attack and defence
# are what that game's in-game book prints; the nutrient they carry, `speed` and their own
# order of directions are from the fan wiki's table of that game's heroes. `speed` is smaller
# for faster; no source gives its unit, so it is kept here and not used: every hero walks at
# HERO_STEP_SECONDS. A wizard's blow goes against magic defence (`magic`), as in the
# original; spells, skills, the hunters' traps and disguises, MP and the heroes' own magic
# defence are not here. In the original only the first dungeon has no mana; from the second
# on the player also has mana monsters, which this scene does not.
const HERO_KINDS: Array[Dictionary] = [
	{"name": "ハジメ", "job": "剣士", "hp": 50, "atk": 6, "def": 4, "nutrient": 10, "speed": 17, "wait": 5, "order": "LRDU"},
	{"name": "アンドレ", "job": "戦士", "hp": 108, "atk": 32, "def": 10, "nutrient": 20, "speed": 12, "wait": 9, "order": "RLDU"},
	{"name": "タカハシ", "job": "剣士", "hp": 225, "atk": 40, "def": 22, "nutrient": 15, "speed": 9, "wait": 9, "order": "LRDU"},
	{"name": "モーリン", "job": "魔法使い", "hp": 198, "atk": 36, "def": 20, "nutrient": 15, "speed": 9, "wait": 13, "order": "ULRD", "magic": true},
	{"name": "バウマン", "job": "戦士", "hp": 86, "atk": 19, "def": 9, "nutrient": 10, "speed": 11, "wait": 5, "order": "DLRU"},
	{"name": "テムレー", "job": "魔法使い", "hp": 227, "atk": 40, "def": 22, "nutrient": 10, "speed": 12, "wait": 13, "order": "RLDU", "magic": true},
	{"name": "カミュ", "job": "剣士", "hp": 235, "atk": 33, "def": 24, "nutrient": 20, "speed": 12, "wait": 13, "order": "DLRU"},
	{"name": "ケバヤシ", "job": "剣士", "hp": 255, "atk": 41, "def": 73, "nutrient": 15, "speed": 9, "wait": 5, "order": "ULRD"},
	{"name": "ワナヤ", "job": "戦士", "hp": 270, "atk": 51, "def": 78, "nutrient": 15, "speed": 9, "wait": 9, "order": "LRDU"},
	{"name": "タマル", "job": "魔法使い", "hp": 230, "atk": 41, "def": 55, "nutrient": 15, "speed": 9, "wait": 9, "order": "RLDU", "magic": true},
	{"name": "シオリ", "job": "ハンター", "hp": 195, "atk": 60, "def": 17, "nutrient": 60, "speed": 11, "wait": 14, "order": "DLRU"},
	{"name": "ギリヤン", "job": "ハンター", "hp": 213, "atk": 57, "def": 15, "nutrient": 5, "speed": 11, "wait": 0, "order": "LRDU"},
	{"name": "ガイソン", "job": "戦士", "hp": 330, "atk": 75, "def": 28, "nutrient": 10, "speed": 8, "wait": 6, "order": "ULRD"},
	{"name": "ブロケン", "job": "剣士", "hp": 237, "atk": 64, "def": 30, "nutrient": 10, "speed": 10, "wait": 5, "order": "LRDU"},
	{"name": "ウルフ", "job": "戦士", "hp": 261, "atk": 71, "def": 31, "nutrient": 10, "speed": 10, "wait": 9, "order": "LRDU"},
	{"name": "モモ", "job": "魔法使い", "hp": 265, "atk": 81, "def": 39, "nutrient": 20, "speed": 9, "wait": 12, "order": "RLDU", "magic": true},
	{"name": "ヒナギク", "job": "魔法使い", "hp": 263, "atk": 79, "def": 41, "nutrient": 30, "speed": 9, "wait": 12, "order": "DLRU", "magic": true},
	{"name": "シオリ", "job": "ハンター", "hp": 340, "atk": 125, "def": 48, "nutrient": 10, "speed": 7, "wait": 13, "order": "DLRU"},
	{"name": "リヒテル", "job": "ハンター", "hp": 375, "atk": 112, "def": 45, "nutrient": 10, "speed": 7, "wait": 13, "order": "RLDU"},
]
## Which heroes come in each wave of those three dungeons (the second game's story guide), and
## what the original calls the wave: dungeon-wave.
const HERO_WAVES: Array = [[0], [1], [2, 3], [4], [5, 6], [7, 8, 9], [10, 11], [12], [13, 14], [15, 16], [17, 18]]
const HERO_WAVE_NAMES: Array[String] = ["1-1", "1-2", "1-3", "2-1", "2-2", "2-3", "3-1", "3-2", "3-3", "3-4", "3-5"]
const HERO_WAVE_GAP := 1.5           ## seconds between the heroes of one wave coming in (the AI's)
# ECO-021, a second round after the user saw the first (every hero fell at the entrance,
# worn down by the mosses): who fights whom is a switch with three settings.
#   0  the draft: a hero hits anything on its cell or beside it, and every moss there hits it.
#   1  only what is in the way (the user's choice for this round): a hero stops only for a
#      creature standing on the cell it is about to step onto, or for one that is fighting
#      it; a crawling moss hits a hero only while the hero stands on the cell the moss is
#      about to step onto.
#   2  mosses take no part: heroes and crawling mosses pass through each other.
#   3  the original's (ECO-029, the user on 2026-12-04; read from the second game's code): a
#      hero hits anything on its own cell or right beside it, whatever it is; with nothing
#      in reach it goes after a creature it can see and that can hurt it (see below); a
#      crawling moss hits a hero as in 1, only one standing on the cell it is about to step
#      onto (the moss attacks only the way it is going).
# Ant units and tier-three creatures fight a hero in reach in all four.
const HERO_FIGHT_MODE := 3
# ECO-029, the first step of DES-003 once both original games had been read from their code
# (notes `勇者_从代码读出.md` and `三代_勇者_从代码读出.md`, outside the repository): five
# places where the trial had followed the fan wiki are changed to what the code does. They
# are the default; HERO_AS_ORIGINAL false (`O` in the scene, --hero-rules=wiki) and fight
# mode 1 give the trial as it was before.
#   speed     "speed" in HERO_KINDS is the frames one step takes (the hero table's f14; the
#             game runs 30 frames a second): 17 frames = 0.57 s for the first hero, 7 frames
#             = 0.23 s for the last. One blow takes the blow's animation plus "wait" frames
#             (the table's f15); the animation's length was NOT read, HERO_BLOW_SECONDS is
#             the AI's placeholder (the user: tune it later).
#   damage    attack - defence + 1, never under 1 (the game's common function), both ways.
#   chase     a creature scores (its attack - the hero's defence) + 100, never under 100; a
#             hero goes after one only when it scores OVER 100, that is when it can get
#             through the hero's defence. Eggs and pupae score 200 in the original; ours lie
#             in dens in the soil and are left out here (to be settled with DES-002). The
#             hero sees along the tunnels, HERO_SIGHT_STEPS steps, inside the original's 15 x
#             9 block around it; the original also shapes the block by where the hero faces
#             and by its job - since ECO-039 (below) the hero looks only at the cells of that
#             shape, a cell or two round it, far less than the block. The AI's where the
#             note does not say: the highest score first, then the nearest; a creature in
#             reach is hit before the chase goes on.
#   map       the heroes of one wave share one map of what has been seen. With nothing new
#             beside it a hero follows another's trail (towards the cell that one reached
#             latest); failing that it goes back along its own trail, step by step, and once
#             it has started back it follows nobody until it finds new ground (the AI's, so
#             that it cannot walk to and fro). The original's one-in-three pause to look
#             about on the way back is not here.
#   death     half of what the hero carried goes to the soil (rounded down), not all of it.
# Not here yet (steps two and three of DES-003): the overlord and losing, groups of a wave,
# at most three heroes at once, morale, skills, the ranged jobs, torches, save points.
const HERO_AS_ORIGINAL := true
const HERO_FRAMES_PER_SECOND := 30.0
const HERO_BLOW_SECONDS := 0.5       ## placeholder for the blow's animation; a blow takes this + "wait" frames
const DAMAGE_PLUS_CODE := 1          ## attack - defence + 1, never under 1
const HERO_CHASE_BASE := 100         ## what a creature that cannot get through the defence scores
const HERO_SIGHT_STEPS := 5          ## along the tunnels
const HERO_SIGHT_HALF := Vector2i(7, 4)   ## and inside 15 x 9 around the hero (the overlord; a creature to go after only with ECO-039's shapes off)
# ECO-030, the second step of DES-003 (the user on 2026-12-04: 「按这个做」): the overlord.
# Read from the second game's code (the same notes, sections five and ten):
#   - while nobody carries him a hero looks for him in its sight; the first to see him is
#     the finder, and from then on only the finder goes for him;
#   - on his cell or right beside it the finder takes him up;
#   - carrying him it first hits what is right beside it, then goes back along its own
#     trail step by step, the overlord behind it; it goes after no creature;
#   - back at the entrance with him the run is lost (the only way to lose in the story);
#   - when the carrier falls the overlord stays where he is and has no finder again; so
#     when a finder falls before reaching him;
#   - the heroes of a wave come in on frames 3, 45 and 90 of 30 a second.
# The AI's, where nothing was read (the user agreed to each on 2026-12-04):
#   - placing him: `B` puts him on the open cell under the mouse, only while no hero is in
#     the map (the original's own way of placing him was not read); the cell must be one a
#     hero can walk to from the entrance, and not the entrance itself;
#   - with him on the map a hero never walks out: back at the entrance with nothing new it
#     stands HERO_IDLE_SECONDS (the third game's 90 frames for "the entrance again") and
#     then searches again from nothing. With no overlord placed heroes walk out as before;
#   - the carrier walks at its own speed, the overlord one cell behind (speed not read);
#   - a creature in reach is hit before the hero goes on towards him (as with the chase);
#   - the finder knows the way to him from anywhere once it has seen him;
#   - losing stops the run; nothing is settled.
# Not here: groups of a wave and "at most three at once" (none of these eleven waves has
# more than three heroes or more than one group), creatures keeping off his cell.
const HERO_ENTRY_FRAMES: Array[int] = [3, 45, 90]
const HERO_IDLE_SECONDS := 3.0
# ECO-031 (the user on 2026-12-04: 「先读代码再改」, after the self-test showed heroes walking
# out early): the walking part of the second game's thinking function, read line by line
# (the same note, section eleven). It replaces what ECO-029 and ECO-030 had guessed for
# heroes on the original's rules:
#   - a chase does not touch the trail or the party's map; when it is over the hero walks
#     back along the way it chased, cell by cell, to where it left off, and goes on from
#     there as it was;
#   - a step onto new ground gets the next number of the trail, a step onto a cell of the
#     trail takes that cell's number; a step BACK rubs the number off the cell it leaves, so
#     the trail is always one way from the entrance to the hero;
#   - with nothing new beside it: it follows another hero when a cell beside it has that
#     hero's number above every number (its own too) on the cell it stands on; failing that
#     it steps back; having stepped back at least HERO_LOOK_FROM steps deep it stops to look
#     round first one time in three (HERO_LOOK_PERCENT; how long was not read:
#     HERO_LOOK_SECONDS is the AI's placeholder);
#   - a hero that was following and has nobody left to follow, or cannot step back, idles:
#     it goes back to the entrance step by step and does nothing else on the way (it still
#     takes the overlord when he is its to take, and here it still hits what is in reach -
#     whether the original's does was not read);
#   - at the entrance it stands (HERO_IDLE_SECONDS, the AI's from the third game's 90
#     frames) and then thinks as usual again;
#   - when every hero in the map is standing at the entrance like that, the party's map and
#     every trail are wiped and all search again from nothing, half a second apart (15
#     frames). This replaces ECO-030's "each hero starts over by itself after 3 s";
#   - when the hero carrying the overlord falls, the others all idle: each goes back to the
#     entrance (taking the overlord if it sees him), and then they search again together.
# The trial's own: with no overlord placed a hero at the entrance with nothing to do walks
# out, as before (the original's would stand there for ever).
# Not here: the original's check before following (it steps back instead when the map holds
# enough unexplored ground behind it; it needs the map's stored counts, which the trial
# does not keep).
#
# ECO-038 (the user on 2026-12-15: 「好，先改这一处」, after a hero carrying the overlord went
# out with him five cells short of the entrance): the overlord's branch of the same
# thinking function, read again (the same note, section fifteen; not checked in the game).
#   - a hero that is after a creature does not look for the overlord; one with the way of
#     a chase still to walk back walks it first. It looks for him only from a cell of its
#     trail, so the steps towards him carry the trail on from the entrance;
#   - "out with him" is no more than "no smaller number of its trail beside it", in the
#     original too: the rule above is what makes that the entrance.
# Before, a hero that saw him during a chase dropped the chase where it stood and numbered
# its trail on from there, which left a gap in the trail. Six other differences read at
# the same time are NOT changed (TASKS.md, ECO-037: how far it sees him, the finder
# knowing the way from anywhere, hitting on the way to him, how far and whom it chases,
# other heroes running up to him, the blow on its own cell).
const HERO_LOOK_FROM := 6
const HERO_LOOK_PERCENT := 33
const HERO_LOOK_SECONDS := 1.0
const HERO_RESTART_GAP := 0.5
# ECO-039 (the user on 2026-12-15: 「好，接着改」, after ECO-038 left a hero that always had
# a creature in sight going after them until it fell, never back on its trail to look for
# the overlord): where a hero looks for a creature to go after, from the second game's
# sight function and its table of shapes (the same note, section fifteen; the table was
# read again cell by cell for this; not checked in the game). For heroes on the
# original's rules.
#   - it looks only at the cells of one shape, picked by its job and the way it faces
#     (HERO_SIGHT_SHAPES, offsets from its own cell; y grows downwards here), and of
#     those only at the ones it can walk to within HERO_SIGHT_STEPS steps. Before: every
#     such cell of the 15 x 9 block;
#   - the way it faces is the way of its last step or its last blow, as in the original
#     (there a hero comes in facing a random way; ours comes in facing down, as before);
#   - a swordsman: the eight cells round it, whichever way it faces. A fighter: the cell
#     ahead and two to each side. A wizard or a hunter (the original's archers too): the
#     cell ahead and one to each side, and facing left or right also three cells on each
#     of the rows above and below, two to four cells ahead. Facing up or down it has
#     none of those: the table itself is like that.
# The same look answers "is there anything to go after" for the skills that wait for calm
# (heal, boost, torch, the traps), as the original's does.
# NOT changed: among several it sees it takes the highest score, then the nearest (the
# original scores only the first it scans); the overlord is seen inside the 15 x 9 block
# (the original: 7 x 7); a creature in reach is hit before any of this. The original's
# finder of the overlord looks with the 7 x 7 for creatures too: not here, a finder of
# ours never gets to look for one.
# HERO_SIGHT_BY_JOB off (key F5, --hero-sight=block) gives the 15 x 9 block again.
const HERO_SIGHT_BY_JOB := true
const HERO_SIGHT_GROUP := {"剣士": 0, "戦士": 1, "魔法使い": 2, "ハンター": 2}   ## the shapes of a job (the hero table's job number 0, 1, and 2 and up)
const HERO_SIGHT_RING: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
const HERO_SIGHT_SHAPES: Array[Dictionary] = [
	{   # a swordsman
		Vector2i(0, -1): HERO_SIGHT_RING, Vector2i(-1, 0): HERO_SIGHT_RING, Vector2i(1, 0): HERO_SIGHT_RING, Vector2i(0, 1): HERO_SIGHT_RING,
	},
	{   # a fighter
		Vector2i(0, -1): [Vector2i(0, -1), Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(2, 0)],
		Vector2i(-1, 0): [Vector2i(0, -2), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, 2)],
		Vector2i(1, 0): [Vector2i(0, -2), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 2)],
		Vector2i(0, 1): [Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
	},
	{   # a wizard, a hunter
		Vector2i(0, -1): [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)],
		Vector2i(-1, 0): [Vector2i(-4, -1), Vector2i(-3, -1), Vector2i(-2, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-4, 1), Vector2i(-3, 1), Vector2i(-2, 1), Vector2i(0, 1)],
		Vector2i(1, 0): [Vector2i(0, -1), Vector2i(2, -1), Vector2i(3, -1), Vector2i(4, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)],
		Vector2i(0, 1): [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)],
	},
]

# ECO-032 (the user on 2026-12-06: step three of DES-003; skills that need something the
# trial does not have are left out for now): fighting spirit, MP, nine skills and the
# wizards' bolt, from the second game's code and its skill tables (the note outside the
# repository, sections three, four, twelve and thirteen). For heroes on the original's rules
# only; HERO_SKILLS_ON off (key `I`, --hero-skills=0) gives ECO-031's heroes again.
#
# Fighting spirit ("morale" here) runs from 0 to MORALE_CAP. Every change also adds the
# hero's own bonus (`plus` below, -15 .. +25): a step MORALE_STEP, a blow taken MORALE_HURT, a
# skill minus its cost. (The original's banshees lower the cap and both changes; there are
# none here.)
#
# A turn is each time the hero has finished a step, a blow or a wait and decides again.
# Cooldowns, the layers of the attack boost and the bomb's fuse count down one a turn. On a
# turn where it is not carrying the overlord it goes through SKILL_ORDER and uses the first
# skill it knows that is off cooldown, has the MP, has the spirit (over `need` for most;
# AT OR UNDER `need` for heal, boost and torch, whose `cost` is negative or small: they are
# how a worn-down hero gets its spirit back) and whose own condition holds. A skill takes
# the turn. Using it: spirit - cost + plus, MP - mp, cooldown set.
#   tornado   2 or more creatures on the four cells beside it. A whirl starts on the hero's
#             cell towards the side with the most, steps a cell every TORNADO_STEP frames (the
#             first after TORNADO_FIRST) for `extra` steps and strikes every creature on each
#             cell it comes onto with `magic`. In the open it spirals outward (it turns right
#             after 1, 1, 2, 2, 3, 3 ... steps); the first time soil is in its way it stops
#             spiralling and from then on only turns aside when blocked (TORNADO_ASIDE).
#   volcano   2 or more creatures on the eight cells in front of it (VOLCANO_SHAPE; the row
#             for facing right is the original's own data, the same two cells over and over,
#             so one creature right in front counts three times). A fire starts on the hero's
#             cell, hits every creature on its cell with `magic` every FIRE_HIT_EVERY frames
#             and, FIRE_SPREAD_AT frames old, lights the cell ahead and the two beside that
#             one (when the cell ahead is open), each with one step fewer, `extra` steps deep.
#             How long one fire burns is an animation length that was not read: FIRE_FRAMES
#             is the AI's placeholder (one hit).
#   spin      2 or more creatures on the four cells beside it: every creature on the eight
#             cells round it takes a blow of attack + `phys`.
#   bomb      2 or more creatures in the 5 x 5 round it, not on a chase, BOMB_REST turns since
#             its last. It sets a barrel on its cell and for BOMB_TURNS turns does not hit;
#             then the barrel goes off: every creature on the 3 x 3 round it takes `phys` and
#             `magic` both. (The original's barrel waits for its own next action after that:
#             not read, here it goes off at once.)
#   disguise  HP at or under DISGUISE_HP_PERCENT, not on a chase, no creature in the 5 x 5
#             round it, the overlord not in sight (the original also looks for witches or
#             lizards by level: none here). For DISGUISE_SAFE turns nothing hurts it; then
#             creatures leave it alone and it neither hits nor chases, only searches, until
#             it is hurt or takes the overlord up. Disguised it does not use tornado, volcano
#             or spin.
#   drain     HP at or under DRAIN_HP_PERCENT and a creature beside it: one blow of attack +
#             `phys` on one creature, and `magic` percent of its full HP back.
#   heal      a hero in the map at or under HEAL_HP_PERCENT, nothing in sight to fight: the
#             first such hero gets `magic` + the caster's attack back.
#   boost     a hero in the map with a layer free, nothing in sight to fight: every such hero
#             gets one layer for BOOST_TURNS turns. Each layer doubles its blows (normal,
#             spin, drain), up to BOOST_LAYERS.
#   torch     nothing in sight to fight, TORCH_ROWS rows or more below the entrance, no torch
#             within TORCH_GAP cells (rows + columns): it plants one on its cell. A hero that
#             steps onto a torch gets 1 % of its full HP back, once each time it comes.
#             Ours, not the original's (the user, 2026-12-10): no torch where the cell below is
#             open - it stands on a floor, as a trap does, and would hang in the air in a shaft.
# "Nothing in sight to fight" stands for a number the original's sight function hands back
# that has to be 0; what exactly it means was not read.
#
# Blows as the general damage function has them: a physical part and a magic part, each
# nothing when 0 and else (part - defence, never under 0) + 1 against the creature's own
# defence of that kind; a blow with both parts takes both.
#
# The wizards (job 2 of the original's table): with BOLT_NEED or more creatures on one
# straight line of open cells within BOLT_REACH cells (the line with the most; its own order
# of directions on a tie) it turns that way and shoots; else with something in reach it
# shoots at that. A blow of a wizard is always a bolt of `attack` against magic defence: it
# starts on the wizard's cell, strikes every creature on each cell it is on and flies on
# until soil stops it. (Its speed and whether it has a reach were not read: BOLT_STEP_FRAMES
# is the AI's.) Swordsmen, fighters and hunters (jobs 0, 1, 4) hit as before, everything on
# the cell they hit; the hunters are NOT ranged in the second game.
#
# NOT built, for want of what they need (the user: come back to the notes when the trial
# grows): drain-MP (needs mana on creatures; only ヒナギク has it), the hunters' meat (needs
# creatures that eat it), the MP a skill costs going into the soil as mana, the banshees,
# the heroes' magic defence (nothing here strikes with magic). No hero of these nineteen
# has sleep, summon or save. Also the AI's: a skill takes as long as one blow of that hero;
# torches go when the wave is over; every look here is a placeholder drawn in code.
const HERO_SKILLS_ON := true
# ECO-033 (design DES-005, settled with the user on 2026-12-09): the hunters' traps. They are
# OUR OWN, not the original's (its hunters set down meat, which needs creatures that eat it).
# Two kinds, both things that are used up:
#   stakes  low damage, wears out: every creature that walks onto its cell takes `phys` once
#           each time it comes and walks on; after `extra` creatures it is gone.
#   jaw     high damage and a hold, one creature only: the first creature that walks onto its
#           cell takes `phys` and is held there for `extra` seconds - it does not move, hit
#           or eat - then the trap is gone. An ant unit counts as one creature (the AI's).
# The wide blow of this job is the barrel it already has. Levels of a trap change its numbers,
# not the thing. Which hunter carries which (the user): the two without a barrel the stakes,
# the two with one the jaw trap.
# The AI's first values, none of them from the original and none tuned: every number in the
# two rows of SKILLS; a hunter sets one on its own cell when nothing is in sight to fight, it
# is not on a chase, it stands TRAP_ROWS rows or more below the entrance, its cell has a floor
# (the cell below is not open: in a shaft a trap would hang in the air) and no other trap is
# within TRAP_GAP cells (rows + columns); a trap needs no spirit and no MP, only its cooldown;
# a creature is "on" the cell within TRAP_REACH cells of its centre; heroes walk over traps;
# the player pulls one out by clicking its cell, for nothing, and what it held goes free;
# traps stay when the wave is over (TRAP_STAYS), until used up or pulled.
const HERO_TRAPS_ON := true
# ECO-034 (design DES-003; the user on 2026-12-10: "先按这个方向吧"): the skill pool. OURS - the
# original has no such rule, every hero there is a row written by hand; what follows keeps
# what its rows mostly do (counted from the second game's table, see TASKS.md).
#   - The torch is a thing every swordsman, fighter and wizard carries; a hunter does not (it
#     carries traps). It is not one of a job's skills.
#   - Each job has skills of its own, none shared with another job: the swordsman drain and
#     tornado, the fighter spin and boost, the wizard volcano and heal, the hunter its traps,
#     the bomb and the disguise.
#   - Each job comes in three tiers. The tier says which of the job's skills a hero has and is
#     the level of each (disguise is always level 1: its rows do not run weak to strong).
#     Heroes of one job and one tier have the same skills.
#   - Tier 3 is as tier 2, a level up (the user: whether it gets more is for later).
# The AI's, not asked: tier 0, a hero with nothing but its torch (the very first one, as in
# the original); which tier each of the nineteen heroes is (HERO_TIER: the first one 0, the
# rest of the first two areas and the first two hunters 1, the others 2 - nobody is tier 3
# yet). A hero keeps its own MP, spirit and bonus (HERO_SPIRIT).
# Switched off, every hero has the skills of its row in HERO_SPIRIT, the second game's.
const HERO_POOL_ON := true
const HERO_POOL_TORCH: Array[String] = ["剣士", "戦士", "魔法使い"]
const HERO_POOL := {
	"剣士": [["drain"], ["drain", "tornado"], ["drain", "tornado"]],
	"戦士": [["spin"], ["spin", "boost"], ["spin", "boost"]],
	"魔法使い": [["volcano"], ["volcano", "heal"], ["volcano", "heal"]],
	"ハンター": [["stakes", "disguise"], ["jaw", "bomb", "disguise"], ["stakes", "jaw", "bomb", "disguise"]],
}
const HERO_POOL_LEVEL_ONE: Array[String] = ["disguise", "torch"]
const HERO_TIER: Array[int] = [0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2]
## ART-010 (the user, 2026-12-10: 「可以，开始做」 on the third preview). One sheet a job, and every hero in
## its own colours: a main colour that says who it is, and a small block in the colour of its tier (zero plain
## brown, one white, two gold, three vermilion) - the border of the swordsman's cape and its shoulder pieces,
## the crest on the warrior's helm (its size too), the mage's trim, the hunter's short mantle. The colours are
## swapped in the game (scripts/hero/hero_colors.gd, written by art_src/hero_colors.py).
## HERO_MAIN is the main colour of each of the nineteen heroes, a number of HeroColors.MAIN for its job (0 is
## the sheet's own). Which hero has which is the AI's choice: no two heroes of a job share one, but for the
## hunter who comes twice and keeps hers (as the returning heroes of the original keep theirs). The tier shown
## is HERO_TIER, whether the skill pool is on or not.
const HERO_COLORS_ON := true
const HERO_MAIN: Array[int] = [0, 0, 1, 0, 1, 1, 2, 3, 2, 2, 0, 1, 3, 4, 4, 3, 4, 0, 2]
const TRAP_SKILLS: Array[String] = ["stakes", "jaw"]
const TRAP_ROWS := 3
const TRAP_GAP := 6
const TRAP_REACH := 0.3
const TRAP_STAYS := true
const TRAP_FADE_SECONDS := 0.4       ## a used-up trap fades away
const MORALE_CAP := 1000
const MORALE_STEP := -20
const MORALE_HURT := 40
const BOOST_TURNS := 44
const BOOST_LAYERS := 3
const BOMB_TURNS := 4
const BOMB_REST := 10
const DISGUISE_SAFE := 3
const DISGUISE_HP_PERCENT := 60
const DRAIN_HP_PERCENT := 50
const HEAL_HP_PERCENT := 40
const TORCH_ROWS := 3
const TORCH_GAP := 16
const BOLT_NEED := 3
const BOLT_REACH := 8
const BOLT_STEP_FRAMES := 2.0        ## placeholder
const FIRE_HIT_EVERY := 20
const FIRE_SPREAD_AT := 10
const FIRE_FRAMES := 20              ## placeholder
const TORNADO_FIRST := 4
const TORNADO_STEP := 8
## The original's four directions by number: down, left, right, up.
const DIR4: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]
## A whirl turning right, by DIR4 number: down -> left -> up -> right -> down.
const TORNADO_TURN: Array[int] = [1, 3, 0, 2]
## Blocked while going DIR4 number i, a whirl tries these three in turn (the original's table;
## the last of the first row is "down" again in the data).
const TORNADO_ASIDE: Array = [[2, 1, 0], [0, 3, 2], [3, 0, 1], [1, 2, 0]]
## The eight cells a volcano counts creatures on, by DIR4 number of the way the hero faces.
const VOLCANO_SHAPE: Array = [
	[Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-2, 2), Vector2i(-1, 2), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
	[Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(-2, -2), Vector2i(-2, -1), Vector2i(-2, 0), Vector2i(-2, 1), Vector2i(-2, 2)],
	[Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 0), Vector2i(2, 0), Vector2i(2, 0), Vector2i(2, 0)],
	[Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-2, -2), Vector2i(-1, -2), Vector2i(0, -2), Vector2i(1, -2), Vector2i(2, -2)],
]
## The order a hero goes through its skills in; the first three not while disguised.
const SKILL_ORDER: Array[String] = ["tornado", "volcano", "spin", "bomb", "disguise", "drain", "heal", "boost", "torch", "stakes", "jaw"]
const SKILL_NOT_DISGUISED: Array[String] = ["tornado", "volcano", "spin"]
## Used with spirit AT OR UNDER `need`; the others want it at or over.
const SKILL_LOW: Array[String] = ["heal", "boost", "torch"]
const SKILL_NAMES := {"tornado": "龍捲風", "volcano": "火山爆發", "spin": "迴旋斬", "bomb": "桶炸彈", "disguise": "變身", "drain": "吸取HP", "heal": "恢復", "stakes": "尖樁", "jaw": "捕獸夾", "boost": "攻擊力UP", "torch": "火炬"}
## The second game's skill tables: physical power, magic power (a percent for drain), MP,
## spirit it costs (negative: it gives), the spirit it needs, one more number (steps for
## tornado and volcano), turns of cooldown.
## Levels here run 1 the weakest to 3 the strongest (ECO-034, as the third game and our traps
## have it). The second game has 2 the strongest and 3 the weakest: for drain, spin, volcano,
## tornado, heal, boost and bomb our 1, 2, 3 are that game's 3, 1, 2 - the rows only stand in
## another order, no number is changed. Torch (three rows alike) and disguise (that game's 1
## and 2 alike, its 3 asks 50 MP and less spirit) keep that game's order.
const SKILLS := {
	"drain": [
		{"phys": 250, "magic": 30, "mp": 15, "cost": 100, "need": 200, "extra": 1, "cool": 15},
		{"phys": 480, "magic": 40, "mp": 25, "cost": 500, "need": 600, "extra": 1, "cool": 15},
		{"phys": 850, "magic": 50, "mp": 30, "cost": 500, "need": 600, "extra": 1, "cool": 15}],
	"spin": [
		{"phys": 300, "magic": 0, "mp": 10, "cost": 90, "need": 200, "extra": 1, "cool": 0},
		{"phys": 400, "magic": 0, "mp": 15, "cost": 500, "need": 500, "extra": 1, "cool": 0},
		{"phys": 650, "magic": 0, "mp": 25, "cost": 500, "need": 500, "extra": 1, "cool": 0}],
	"volcano": [
		{"phys": 0, "magic": 200, "mp": 15, "cost": 300, "need": 200, "extra": 8, "cool": 0},
		{"phys": 0, "magic": 320, "mp": 25, "cost": 400, "need": 400, "extra": 6, "cool": 0},
		{"phys": 0, "magic": 450, "mp": 35, "cost": 600, "need": 600, "extra": 10, "cool": 0}],
	"tornado": [
		{"phys": 0, "magic": 170, "mp": 10, "cost": 200, "need": 200, "extra": 20, "cool": 0},
		{"phys": 0, "magic": 240, "mp": 15, "cost": 400, "need": 400, "extra": 14, "cool": 0},
		{"phys": 0, "magic": 350, "mp": 20, "cost": 600, "need": 600, "extra": 26, "cool": 0}],
	"heal": [
		{"phys": 0, "magic": 60, "mp": 25, "cost": -500, "need": 600, "extra": 1, "cool": 15},
		{"phys": 0, "magic": 120, "mp": 35, "cost": -500, "need": 600, "extra": 1, "cool": 15},
		{"phys": 0, "magic": 250, "mp": 45, "cost": -500, "need": 500, "extra": 1, "cool": 15}],
	"boost": [
		{"phys": 0, "magic": 0, "mp": 10, "cost": -500, "need": 10, "extra": 1, "cool": 0},
		{"phys": 0, "magic": 0, "mp": 35, "cost": -900, "need": 150, "extra": 1, "cool": 0},
		{"phys": 0, "magic": 0, "mp": 35, "cost": -900, "need": 300, "extra": 1, "cool": 0}],
	"torch": [
		{"phys": 0, "magic": 0, "mp": 0, "cost": 10, "need": 300, "extra": 1, "cool": 10},
		{"phys": 0, "magic": 0, "mp": 0, "cost": 10, "need": 300, "extra": 1, "cool": 10},
		{"phys": 0, "magic": 0, "mp": 0, "cost": 10, "need": 300, "extra": 1, "cool": 10}],
	"bomb": [
		{"phys": 300, "magic": 300, "mp": 0, "cost": 300, "need": 500, "extra": 1, "cool": 5},
		{"phys": 600, "magic": 600, "mp": 0, "cost": 350, "need": 550, "extra": 1, "cool": 10},
		{"phys": 950, "magic": 950, "mp": 0, "cost": 350, "need": 550, "extra": 1, "cool": 10}],
	"disguise": [
		{"phys": 0, "magic": 0, "mp": 0, "cost": -100, "need": 650, "extra": 1, "cool": 10},
		{"phys": 0, "magic": 0, "mp": 0, "cost": -100, "need": 650, "extra": 1, "cool": 10},
		{"phys": 0, "magic": 0, "mp": 50, "cost": -100, "need": 400, "extra": 1, "cool": 10}],
	# ECO-033, ours (the AI's first values; level 1 the weakest, 3 the strongest). `extra`: the
	# creatures a set of stakes lasts for; the seconds a jaw trap holds.
	"stakes": [
		{"phys": 6, "magic": 0, "mp": 0, "cost": 0, "need": 0, "extra": 3, "cool": 12},
		{"phys": 9, "magic": 0, "mp": 0, "cost": 0, "need": 0, "extra": 4, "cool": 12},
		{"phys": 12, "magic": 0, "mp": 0, "cost": 0, "need": 0, "extra": 5, "cool": 12}],
	"jaw": [
		{"phys": 30, "magic": 0, "mp": 0, "cost": 0, "need": 0, "extra": 6, "cool": 16},
		{"phys": 45, "magic": 0, "mp": 0, "cost": 0, "need": 0, "extra": 8, "cool": 16},
		{"phys": 60, "magic": 0, "mp": 0, "cost": 0, "need": 0, "extra": 10, "cool": 16}],
}
## The nineteen heroes of HERO_KINDS, in the same order: MP, the spirit they come in with,
## their own bonus on every change of it, and the level of each skill they know (the second
## game's hero table; drain-MP and the meat are left out, see above). The hunters' `stakes`
## and `jaw` are ours (ECO-033) and are passed over while the traps are switched off.
## The levels are written in our numbering (see SKILLS). With the skill pool on (ECO-034) the
## `skills` of a row are not used: HERO_POOL and HERO_TIER give them.
const HERO_SPIRIT: Array[Dictionary] = [
	{"mp": 20, "morale": 750, "plus": -2, "skills": {"torch": 1}},
	{"mp": 50, "morale": 350, "plus": 15, "skills": {"spin": 1, "torch": 1}},
	{"mp": 100, "morale": 300, "plus": 5, "skills": {"boost": 2, "torch": 1}},
	{"mp": 200, "morale": 250, "plus": 15, "skills": {"volcano": 1, "torch": 1}},
	{"mp": 50, "morale": 160, "plus": 5, "skills": {"boost": 1, "torch": 1}},
	{"mp": 80, "morale": 450, "plus": 5, "skills": {"volcano": 1, "torch": 1}},
	{"mp": 65, "morale": 180, "plus": 1, "skills": {"drain": 1, "torch": 1}},
	{"mp": 140, "morale": 520, "plus": -5, "skills": {"drain": 1, "tornado": 1, "torch": 1}},
	{"mp": 90, "morale": 600, "plus": 15, "skills": {"spin": 1, "torch": 1}},
	{"mp": 230, "morale": 350, "plus": 18, "skills": {"volcano": 1, "torch": 1}},
	{"mp": 25, "morale": 550, "plus": 1, "skills": {"disguise": 1, "stakes": 1}},
	{"mp": 45, "morale": 535, "plus": 17, "skills": {"drain": 1, "disguise": 2, "stakes": 1}},
	{"mp": 100, "morale": 850, "plus": 13, "skills": {"spin": 1, "boost": 2, "torch": 1}},
	{"mp": 110, "morale": 310, "plus": 10, "skills": {"drain": 2, "volcano": 2, "torch": 1}},
	{"mp": 85, "morale": 550, "plus": -10, "skills": {"spin": 2, "boost": 2, "torch": 1}},
	{"mp": 150, "morale": 500, "plus": -8, "skills": {"volcano": 2, "heal": 2, "torch": 1}},
	{"mp": 100, "morale": 900, "plus": -15, "skills": {"tornado": 1, "torch": 1}},
	{"mp": 10, "morale": 780, "plus": 25, "skills": {"bomb": 2, "disguise": 1, "jaw": 1}},
	{"mp": 10, "morale": 430, "plus": 25, "skills": {"bomb": 2, "disguise": 2, "jaw": 1}},
]
# ECO-022: attack and defence as the second original game's in-game book prints them for the
# moss, the insect and the lizard man (the first game's family pages give the same attacks).
# The first two rounds took them from another table of the wiki (moss 6 / 137, insect 10,
# lizard man 17), which the book and the family pages contradict.
const MOSS_ATK := 13
const MOSS_DEF := 2
const MOSS_RES := 0                  ## magic defence
const MOSS_HIT_SECONDS := 1.0        ## no source gives how often anything hits
const ANT_ATK := 10                  ## per living ant; the ants of a unit hit as one blow, so a whole unit has the insect's 20 (the conversion is the AI's: our unit of two stands where the original has one insect)
const ANT_DEF := 0
const ANT_RES := 0
const BURROWER_ATK := 35
const BURROWER_DEF := 11
const BURROWER_RES := 5
const BURROWER_HIT_SECONDS := 1.0    ## one blow once it is out in the tunnel
const BURROWER_STRIKE_SECONDS := 0.35 ## bursting out of the wall
const BURROWER_STRIKE_TIMES := 2     ## the blow it bursts out with counts as this many times its attack (the user: one extra hit; the size is the AI's)

# ECO-035, a trial (the user, 2026-12-11: the soil is its ground, so it is slow out in a tunnel
# and comes out of the soil as a hunter; 2026-12-12, after seeing the first round: it comes
# right out at a hero instead of biting from the block, the hero gets a fright, and then it
# fights in the tunnel as before. Every number here is the AI's and none is settled).
# With the switch on a tier-three creature:
#   - takes BURROWER_HUNTER_STEP_OPEN a cell in a tunnel and BURROWER_HUNTER_STEP_SOIL a block
#     in the soil, and goes into a block in BURROWER_HUNTER_DIVE (walking out of one, with no
#     block to move on to, still takes BURROWER_DIVE);
#   - notices a hero in its 1x3 while it is moving from block to block too, not only between
#     two moves;
#   - bursts out at a hero anywhere in its 1x3, also one on the middle cell (before: it bit at
#     that one from the block). The hero the blow lands on is stunned for
#     BURROWER_HUNTER_SCARE: it neither moves nor hits meanwhile. Once for each hero that
#     comes in (the user, 2026-12-13): a later burst at the same hero only hurts;
#   - walking in a tunnel, stops and hits as soon as a hero is beside it, not only between two
#     cells;
#   - round three (the user, 2026-12-12): out in a tunnel, grown (not a young one still out of
#     the soil), hungry (BURROWER_EAT_BELOW_HP) and with an ant unit on its cell or on one of the
#     four beside it, stops and bites it. One ant a bite, with the same BURROWER_BITE_SECONDS,
#     BURROWER_BITE_HEAL and share of nutrient as a bite from a block; still hungry and a unit
#     still in reach, it bites again. A hero beside it comes first. No new number.
# Not changed: once out it stands and fights (BURROWER_HIT_SECONDS a blow); the blow it comes
# out with (BURROWER_STRIKE_TIMES); the HP a move costs, which is counted by moves, so a
# creature that moves faster in the soil gets hungry sooner by the clock.
# Off (the V key, --t3-hunter=0): everything as before, line for line. The self-test runs with
# it off.
const BURROWER_HUNTER_ON := true
const BURROWER_HUNTER_STEP_OPEN := 1.8   ## seconds per cell in a tunnel (BURROWER_STEP_OPEN: 1.0)
const BURROWER_HUNTER_STEP_SOIL := 0.8   ## seconds per block inside the soil (BURROWER_STEP_SOIL: 1.5)
const BURROWER_HUNTER_DIVE := 0.4        ## seconds to go into a block (BURROWER_DIVE: 0.7)
const BURROWER_HUNTER_SCARE := 1.5       ## seconds the hero it bursts out at is stunned

# ECO-036, a trial (the user, 2026-12-14: it puts its head out when it senses ants; could it
# watch for heroes the same way? The draft was the AI's, approved to try; no number is settled).
# With the switch on, a tier-three creature in a block:
#   - notices a hero within BURROWER_ALERT_SIGHT tunnel steps of an open cell right beside its
#     block (the same measure as BURROWER_SIGHT for ants), hungry or not; not a disguised hero;
#   - then stops, draws its back in and puts its head out on the side the nearest hero is, and
#     watches for as long as a hero is in sight (no BURROWER_PATIENCE, no BURROWER_LURK_GAP).
#     Its head is out, so a hero's blow reaches it there, as when it waits for ants;
#   - a hero in its 1x3 brings it out, as without the trial;
#   - with no hero in sight for BURROWER_ALERT_HOLD it draws its head in and goes on;
#   - a hero comes before an ant it was waiting for; it bites no ant while it watches; digging
#     a den is broken off (it starts again later), laying is not.
# It notices between two moves, not in the middle of one (the draft said: also in the middle).
# Off (the X key, --t3-alert=0): as before. The self-test runs with it off.
const BURROWER_ALERT_ON := true
const BURROWER_ALERT_SIGHT := 3          ## tunnel steps from the open cell beside its block
const BURROWER_ALERT_HOLD := 1.5         ## seconds with no hero in sight before it draws its head in

# --- digging power and upgrades (ECO-024): a trial of the first draft of DES-004, which the
# user accepted on 2026-11-27 with no number settled. Both are switches and both are OFF by
# default: with them off nothing below is read and a run is the same as before, line for line.
#
# Digging power. A dungeon starts with one sum; every block the player digs costs DIG_COST,
# and with less than that left nothing can be dug. The scene's stand-in players (the demo's
# opening digs and the --exp-... ones) pay like anyone.
# ECO-028 (the user, 2026-12-01: change the formula to the one read from the second original
# game's code; it replaces ECO-026's, which was the first game's fan-wiki table). When wave
# n of the run is over, in whole numbers throughout (FUN_08911530; recorded in play for the
# three waves of the first dungeon, every term matching):
#     kept  = left + left / DIG_KEEP_DIVISOR                                   ("x 1.2")
#     army  = (ARMY_BONUS_WAVE_CAP - n) x ((army now - army when the wave began) / ARMY_BONUS_STEP)
#             / (ARMY_BONUS_DIVISOR x n), nothing from wave ARMY_BONUS_WAVE_CAP on or for a loss
#     time  = (TIME_BONUS_PER_WAVE x n + TIME_BONUS_BASE - seconds) x TIME_BONUS_RATE, never under 0
#     next  = kept + army + time, and the digging power BECOMES this sum
# "seconds" in the original runs from the start of the wave's digging phase to its end, the
# heroes' walk-in and talk left out. Here (the AI's fitting, the scene has no such phases): from
# the start of the run or from the last settlement to the moment the wave's last hero is out,
# in simulated seconds rounded down; n is the number of the wave in this run.
# NOT taken over in free play: the rank of a wave, the dungeon's score, the last wave skipping the
# upgrade screen (all three are there while a dungeon is being played, ECO-037 below, and then n
# and the seconds are the original's too), undoing an upgrade for its price on that screen.
# The order is the second original game's (ECO-027, 2026-11-28: read from its code, recorded
# in play, and the user remembers it so; the user then said to change to it): when a wave is
# over the upgrade screen comes first and upgrades are paid out of what is left; then the
# wave is settled out of what remains, so "what is left" above is after the upgrades and what
# they cost is not multiplied - which is what the wiki's "(left - spent on upgrades) x 1.2"
# means. (The order of 2026-11-27, bonus first and upgrades out of the new sum, is replaced.)
# Army: every species has a fixed army value and the living ones are summed (ARMY_POWER; the
# third game's family pages: moss 1 / 1 / 2, insect 35 / 55 / 80, lizard man 80 / 145 / 255).
# The second game's own table, read from its memory, differs a little (larva 30 / 50 / 75,
# grown insect 40 / 75 / 110, lizard man 75 / 140 / 260); ARMY_POWER is NOT changed by ECO-028.
# Chosen by the AI where the sources say nothing: one ant UNIT counts as one insect, whatever
# it has left of its two ants; a bud or a flower counts as the first moss species; nests,
# mothers and eggs count nothing; both parts are rounded down; the first wave begins with an
# army of 0; the cost of one block is 1 (the second game's code takes 1 a block);
# the opening sum for our maps (430 is what the third game's first dungeon and the second
# game's 44 x 60 dungeon start with; its first dungeon, 60 x 32, starts with 290).
# ECO-040 (a trial for DES-006, how the game is played on a PC. The user, 2026-12-16: the
# player digs with his own hand, and what a block holds is born on the spot). It changes the
# hand and the eye only; what a dug block does is do_dig as before:
#   - a press on soil that touches no tunnel digs the shortest way to it from the nearest
#     tunnel, block after block, each settled as a dig always is (Rules.dig_route: through
#     soil alone, and of the shortest ways one with the fewest turns). The blocks, how many
#     they are and what they cost are shown before the press;
#   - with the button held, the soil the mouse passes over is dug the same way;
#   - beside the mouse a few lines say what the cell under it is and what digging it brings.
# HAND_NEW off (key F6, --hand=old) gives the hand of before: one block a click, and only a
# block beside a tunnel. Neither is the original's hand (a pickaxe that walks, up to 30 cells
# a second, and digs as it goes while the button is held).
const HAND_NEW := true
const HAND_REFRESH_SECONDS := 0.2    ## how often what is shown for the cell under a resting mouse is worked out again (the map changes under it)
const HAND_TIP_MAX_LINES := 6        ## most creatures named on one cell; the rest are counted
const DIG_POWER_ON := false          ## switch: `L` in the scene, --dig-power[=<n>]
const DIG_POWER_START := 430
const DIG_COST := 1                  ## per block, as the second original game's code has it
const DIG_KEEP_DIVISOR := 5          ## what is left is worth left + left / 5 in the next wave ("x 1.2")
const ARMY_BONUS_WAVE_CAP := 32      ## the army part is (32 - n) x (gain / 4) / (15 x n)
const ARMY_BONUS_STEP := 4
const ARMY_BONUS_DIVISOR := 15
const TIME_BONUS_PER_WAVE := 50      ## the time part is (50 x n + 80 - seconds) x 2
const TIME_BONUS_BASE := 80
const TIME_BONUS_RATE := 2
const ARMY_POWER := {"moss": [1, 1, 2], "ant": [35, 55, 80], "t3": [80, 145, 255]}   ## army value of one creature of each species (one ant unit for "ant")
# Upgrades (ECO-025, after the user corrected ECO-024 on 2026-11-27). As in the original game,
# an upgrade is settled at the moment a wave of heroes is over: the game stands still and a
# settlement screen shows, for each tribe, the numbers of what is born now and of what would
# be born after the upgrade, and its price. It is bought there, out of the same digging
# power, one step at a time, or passed over.
# What an upgrade does: from then on what is born of that tribe (dug out, released by a
# flower, raised by a nest, hatched) is ANOTHER SPECIES - its own name, its own colour, its
# own entry in the book, its own numbers. The creatures already in the map stay what they
# are. So there is no "HP added to a creature": the new species simply has its HP, and since
# HP is also what a creature lives and starves by, it lives and starves by its own.
# The lines that read the HP (budding, hunger, one ant of two dying) are, for now, those of
# the first species (the user: keep them until each species is designed).
# Names and colours are placeholders (the user: no detailed design yet).
# The numbers are the third original game's for the first three forms of each family (fan
# wiki, the three family pages), fitted to ours:
#   moss    ニジリゴケ 16/21, 13, 2, 0 -> アメリカニジリゴケ 26/30, 18, 2, 0 -> ヒヤシニジリゴケ 40/50, 32, 3, 0   as printed
#   ants    ガジガジムシ 23/64, 19, 2, 0 -> デスガジガジ 100/200, 32, 3, 0 -> キラーガジガジ 150/320, 50, 7, 0
#           our unit of two stands for one insect: its HP is the insect's as printed (ours is
#           born with 40, not 23); attack is halved per ant (as ANT_ATK is); defence moves by
#           the same steps from our 0 (+1, +5)
#   tier 3  トカゲおとこ 160/240, 35, 11, 5 -> トカゲナイト 260/410, 47, 34, 6 -> じゅもんトカゲ 390/600, 70, 60, 25
#           attack and defences as printed; HP in the same proportion from our 60/90, which
#           is not the original's and was never fitted to it
# Prices are the third game's (moss 100 then 300, insects 250 then 450, lizards 400 then
# 450); the third step (500 / 600 / 600) is not used.
const UPGRADES_ON := false           ## switch: `U` in the scene, --upgrades[=<when>:<tribe>,...]
const TRIBES: Array[String] = ["moss", "ant", "t3"]
const TRIBE_NAMES := {"moss": "苔", "ant": "蚂蚁", "t3": "三级魔物"}
## Placeholder names of the species of each tribe, in order, and the tint that tells them
## apart on screen (the first is untouched).
const SPECIES_NAMES := {"moss": ["苔", "苔·二型", "苔·三型"], "ant": ["蚂蚁", "蚂蚁·二型", "蚂蚁·三型"], "t3": ["三级魔物", "三级魔物·二型", "三级魔物·三型"]}
const SPECIES_TINT: Array[Color] = [Color(1, 1, 1), Color(0.62, 0.82, 1.0), Color(1.0, 0.66, 0.52)]
## Per tribe, per species (index 0 is the first and must repeat the constants above): HP at
## birth, HP cap, attack (per ant for "ant"), physical and magic defence. "ant" HP is the
## unit's with both ants alive. "Level" n in the code is the n-th species of the tribe.
const LEVELS := {
	"moss": [
		{"hp": HP_INITIAL, "cap": HP_MAX, "atk": MOSS_ATK, "def": MOSS_DEF, "res": MOSS_RES},
		{"hp": 26, "cap": 30, "atk": 18, "def": 2, "res": 0},
		{"hp": 40, "cap": 50, "atk": 32, "def": 3, "res": 0},
	],
	"ant": [
		{"hp": ANT_HP_INITIAL, "cap": ANT_HP_MAX, "atk": ANT_ATK, "def": ANT_DEF, "res": ANT_RES},
		{"hp": 100, "cap": 200, "atk": 16, "def": 1, "res": 0},
		{"hp": 150, "cap": 320, "atk": 25, "def": 5, "res": 0},
	],
	"t3": [
		{"hp": BURROWER_HP_INITIAL, "cap": BURROWER_HP_MAX, "atk": BURROWER_ATK, "def": BURROWER_DEF, "res": BURROWER_RES},
		{"hp": 98, "cap": 154, "atk": 47, "def": 34, "res": 6},
		{"hp": 146, "cap": 225, "atk": 70, "def": 60, "res": 25},
	],
}
## Digging power to go from level n to n + 1 (index n - 1).
const UPGRADE_COST := {"moss": [100, 300], "ant": [250, 450], "t3": [400, 450]}

# --- one dungeon played wave after wave (ECO-037, a trial). Off until a dungeon is started with
# F1 .. F3 in the scene or --dungeon=<1..3>; while none is running the scene is what it was.
# What the second original game does in one dungeon, read from its code on 2026-12-15 (the notes
# are outside the repository; PROJECT_STATE.md says where):
#   - a wave opens with its digging phase; the heroes come when `seconds` have passed (column f29
#     of the stage table), and DUNGEON_NOTICE_SECONDS before that there is a sound and an effect;
#   - knocking: with the pickaxe moved out above the entrance, the dig button asks whether to call
#     the heroes now. Yes is the same as time up; no goes back to digging, and the question cannot
#     be asked again for 30 frames. It costs no digging power: the gain is a shorter wave, so a
#     bigger time bonus;
#   - when the heroes stand at the entrance the overlord is put down: the player lifts him, sets
#     him on any open cell (the code checks nothing else), confirms, and the fight begins. He
#     stands in the map all through the digging phase: two cells under the entrance cell when the
#     dungeon opens, afterwards wherever the last wave left him;
#   - a wave won: the upgrade screen (not after the dungeon's last wave), then the settlement
#     (ECO-027, ECO-028), whose n is the number of the wave IN THE DUNGEON and whose seconds are
#     the wave's digging phase and its fight;
#   - the rank of a wave: with L = `low` and H = `high` of that wave and d = (H - L) /
#     DUNGEON_RANK_STEPS in whole numbers, one step for each of L, L + d, L + 2d, L + 3d that the
#     settlement's sum is OVER: 0 .. 4, shown D C B A S;
#   - after the last wave the dungeon's result: SCORE = the army then + the digging power then x
#     DUNGEON_SCORE_RATE; RANK = the waves' ranks added up / the number of waves, in whole numbers;
#   - the overlord carried out: that wave settles with every part 0 and counts as one more wave of
#     rank 0, the digging power stays what it was, and the result follows.
# Sizes, opening sums, seconds and thresholds are those of the original's first three dungeons
# (its stage table; sizes count our rock border, as GEN_COLS x GEN_ROWS does); `waves` are indexes
# into HERO_WAVES. The thresholds are the original's as they stand: our creatures, army values and
# prices are not the original's, so a letter here compares only with other runs of this trial.
# (The table's fourth row is not the original's: ECO-041, under the table.)
# The AI's fittings, which are the scene's and not the original's: the knock is a left click on
# the entrance cell, then Enter to call or Backspace not to; the overlord may not stand on the
# entrance cell and must be reachable from it (ECO-030's two rules); the game stands still while
# he is being put down (whether the original's creatures move then was not read); time on pause
# does not count (not read either) and fast-forward counts as game seconds - and so, in a
# dungeon, nothing is dug and the entrance is not knocked on while the game is paused (free play
# lets the player dig on pause, as before); the map's nutrient is our own generator's (MAP-001)
# at the dungeon's size, not the original's scatter (f9 - f12).
# NOT built, each waiting for a system the trial lacks: the opening magic pool and its mushrooms
# (magic-type creatures), the other starting species of dungeons 2 and 3 (those species), talk
# and story scenes, going back to before the heroes were called, saving, best records, the world
# map, big parties coming in group after group. Not built unless asked for: undoing an upgrade
# for its price on the upgrade screen.
const DUNGEONS: Array[Dictionary] = [
	{"name": "第 1 关", "cols": 60, "rows": 32, "start": 290, "waves": [0, 1, 2], "seconds": [70, 40, 100], "low": [0, 0, 0], "high": [520, 700, 750]},
	{"name": "第 2 关", "cols": 60, "rows": 40, "start": 320, "waves": [3, 4, 5], "seconds": [45, 80, 100], "low": [0, 0, 0], "high": [560, 750, 1000]},
	{"name": "第 3 关", "cols": 60, "rows": 44, "start": 520, "waves": [6, 7, 8, 9, 10], "seconds": [110, 120, 90, 120, 100], "low": [0, 0, 0, 0, 0], "high": [800, 400, 750, 800, 850]},
	# ECO-041, not the original's: the long dungeon (see the comment under this table)
	{"name": "长关", "long": true, "cols": 60, "rows": 44, "start": 290, "waves": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], "seconds": [70, 40, 100, 45, 80, 100, 110, 120, 90, 120, 100]},
]
const DUNGEON_NOTICE_SECONDS := 15.0 ## the heroes are this near: a notice (450 frames in the original)
const DUNGEON_KNOCK_LOCK := 1.0      ## seconds after "do not call" before the knock can be tried again (30 frames)
const DUNGEON_LORD_BELOW := 2        ## the overlord opens a dungeon this many cells under the entrance cell
const DUNGEON_RANK_STEPS := 3        ## d = (high - low) / 3
const DUNGEON_RANK_NAMES: Array[String] = ["D", "C", "B", "A", "S"]
const DUNGEON_SCORE_RATE := 10       ## SCORE = army + digging power x 10
# ECO-041 (a trial for DES-006; rules not settled). On 2026-12-16 the user chose the shape of a
# run: one dungeon is one whole dungeon, and time in it runs on ("丙长关"). Only that is the
# user's; how it is done here is the AI's. The fourth row of DUNGEONS, F7 or --dungeon=4, is such
# a dungeon, and the three of the original (F1 .. F3) are untouched beside it.
#   - No number of it is new; what there was is joined: the map of the largest of the three, the
#     eleven waves of HERO_WAVES in their order as eleven parties, each coming the original's
#     digging seconds of its wave after the party before it is over (16 minutes 15 seconds of
#     waiting in all), the opening digging power of the first dungeon. Digging power and upgrades
#     go through to the end.
#   - The game does not stop for the player. A party comes in when its time is up or it is called
#     by a knock (the knock and its question are ECO-037's), and nothing waits for the overlord:
#     he stands in the map, and while no hero is in, B takes him to the open cell under the mouse
#     (ECO-030's rules for where). A party over is settled there and then, by the unchanged sums
#     (their n is the number of the party in the dungeon, 1 .. 11), with no upgrade screen and no
#     screen for the settlement, and the next party's time begins at once - so parties never
#     overlap. U opens a panel over the running game: the last settlement, the parties to come,
#     the upgrades; with it open Q, E, C buy at any time (the original buys only when a wave is
#     over, before the settlement multiplies what is left; here buying can wait until after it).
#   - Two lines at the top left always say which party is next and when it comes, and who is in
#     it (on the left to stay clear of the entrance, which is in the middle of the map).
#   - Pause: in this dungeon the player's hand works while the game is paused (PAUSE_ACTS; F8).
#     In the three short dungeons it does not, as before.
#   - It ends when the eleventh party is over or the overlord is carried out: the result, with the
#     original's score and without a letter - the thresholds of the letters are the original's for
#     each wave of each of its dungeons, where the digging power starts anew three times, and they
#     mean nothing for a sum that has been carried through eleven parties. None are made up.
# NOT built: maps and conditions that differ from one such dungeon to the next (there is this one
# only), anything that tunes the sums to a dungeon this long.
const DUNGEON_LONG := 3              ## the long dungeon's row in DUNGEONS
const PAUSE_ACTS := true             ## in the long dungeon digging, knocking, moving the overlord and buying work on pause (F8)
const LONG_AHEAD := 3                ## how many of the parties still to come the long dungeon's panel names
# ECO-042 (a trial for DES-006; rules not settled). The user, 2026-12-19: the player's knock stays
# on a PC - some creatures need a knock to do something more, and the ecology is kept by killing
# creatures now and then - it takes no digging power, and with a mouse it must be kept from
# landing by mistake. How that is done here is the AI's, built at the user's word:
#   - the left button is for soil alone; what is done to things in a tunnel is on the right one:
#     the knock on a creature, the knock on the entrance (ECO-037), pulling a trap (ECO-033);
#   - a knock lands on ONE creature, the one the pointer is on. It is ringed before the press,
#     and beside the mouse stand its HP and how many knocks more kill it; with nothing ringed
#     the right button does nothing. (The second original game hits every object on the cell;
#     the user's rule of 2026-12-09 is that an effect lands on one creature.)
#   - a press is one knock; held, it knocks on every KNOCK_REPEAT_SECONDS, but only the creature
#     the press began on, and only while the pointer stays on it;
#   - a knock takes KNOCK_PERCENT of the creature's full HP whatever its defence (the second
#     game's general handler: full HP x 30 / 100 in whole numbers, so four knocks kill from full
#     HP). A creature knocked dead dies as a slain one does: what it held goes back to the soil;
#   - the view is dragged with the middle button, the right one being taken.
# KNOCK_NEW off (key F9, --knock=old) gives the mouse of before: a left click pulls a trap or
# knocks on the entrance, the right button drags the view, and no creature can be knocked.
# Chosen by the AI: an ant unit is one creature (a knock takes its share of the cap the unit
# has now, with two ants or one); a bud's full HP is BUD_MAX_HP, a flower's FLOWER_MAX_HP; a
# flower knocked dead releases no brood (as one eaten); a tier-three creature can be knocked
# only while it is out in a tunnel; nests, dens, the overlord and heroes cannot be knocked (in
# the original a knock does nothing to a hero); where a trap and a creature are both under the
# pointer the trap is pulled (that harms nothing). NOT built: knocks that set something off (no
# creature of the trial has one yet), the original's "not while it is changing or breeding".
const KNOCK_NEW := true
const KNOCK_PERCENT := 30            ## of the creature's full HP, a knock
const KNOCK_REPEAT_SECONDS := 0.35   ## held: one knock this often, in real seconds. A placeholder: how fast the original's pickaxe repeats has not been read

const STAGE_TICK := 1.0              ## bud and flower act once per second

## Neighbour order for absorbing (old code: up, down, left, right).
const N4: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]

# --- generated map (MAP-001); see eco_mapgen.gd for the nutrient rule
const GEN_COLS := 40
const GEN_ROWS := 24
const GEN_SEED := 20261119         ## default map; N in the scene rolls a new one
const GEN_ENTRANCE_COL := 20       ## entrance shaft comes down from the top border here
const GEN_ENTRANCE_DEPTH := 3      ## open cells below the top border
const GEN_DEMO_DIG_EVERY := 0.8    ## seconds between demo digs on the generated map
## ECO-037: the sizes `Tab` goes through in the scene; --map-size=<cols>x<rows> opens any size
## directly. A size counts the rock border, as GEN_COLS x GEN_ROWS does, and the entrance shaft
## comes down the middle column (cols / 2: column 20 of 40, as before). 60 x 32, 60 x 40 and
## 60 x 44 are the second original game's first three dungeons; the last is the "medium dungeon"
## the user set as the premise on 2026-11-26.
const MAP_SIZES: Array[Vector2i] = [Vector2i(GEN_COLS, GEN_ROWS), Vector2i(60, 32), Vector2i(60, 40), Vector2i(60, 44)]

# --- small fixed test map (the ECO-001 / ECO-002 map), still used by the self-test.
## '#' rock, '.' soil, 'o' open.
const LAYOUT: Array[String] = [
	"#################",
	"#...............#",
	"#.....o.........#",
	"#.....o.........#",
	"#.ooooooooo.....#",
	"#.....o.........#",
	"#.....o.........#",
	"#...............#",
	"#################",
]

## Starting nutrient per cell (digit), same shape as LAYOUT. Ignored where the cell is not soil.
const NUTRIENT: Array[String] = [
	"00000000000000000",
	"00122100000122100",
	"00123400002343100",
	"00012300001232100",
	"00000000000012000",
	"00012302123200000",
	"00123403234310000",
	"00121000012100000",
	"00000000000000000",
]

## Scripted digs of the built-in demo: seconds from start, cell. The later ones open fresh
## soil after the first generation has drained the tunnels, the way a player would.
const DEMO_DIGS: Array = [
	[0.6, Vector2i(5, 3)],
	[2.6, Vector2i(7, 5)],
	[4.6, Vector2i(8, 5)],
	[7.6, Vector2i(5, 2)],
	[10.6, Vector2i(9, 5)],
	[14.6, Vector2i(5, 5)],
	[60.0, Vector2i(11, 4)],
	[61.5, Vector2i(11, 3)],
	[63.0, Vector2i(12, 3)],
	[66.0, Vector2i(12, 2)],
	[95.0, Vector2i(4, 5)],
	[97.0, Vector2i(4, 6)],
	[125.0, Vector2i(10, 5)],
	[127.0, Vector2i(10, 6)],
]
