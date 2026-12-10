extends Node2D
## Look of one hero, played from sprites pre-rendered with SpriteKiln (task ART-009).
## Sources: art_src/specs/characters/<job> (swordsman, warrior, hunter and mage), each on the shared small body
## art_src/specs/characters/hero_base. Side view, four directions: e and w walking sideways,
## n seen from behind going up, s seen from the front coming down.
##
## Owner-driven, like the moss: every frame the hero says which clip and how far into it
## (`pose`), which way it faces (`face`), how pale it is from a blow (`flash`) and how far
## gone (`dissolve`). Nothing here runs on its own clock, so it keeps to the simulation's
## time at any speed.
##
## The export's glow layer (drawn additively) is left out: the eyes and the trail of the
## blade are in the main sheet already, and that sheet is the look the user approved.
##
## Colours (ART-010): `recolor` swaps colours of the sheet one for one (sprite_fx.gdshader), which is how one
## sheet a job gives every hero its own main colour and the mark of its tier.
##
## The node origin is the CELL CENTRE. Drawing only; no game logic.

const FxShader := preload("res://scripts/fx/sprite_fx.gdshader")
const FLOOR_Y := 0.43            ## cells below the cell centre: top of the floor lip (same as the moss)
const CELL_PX := 64.0
const SWAP_MAX := 32             ## as in the shader

## The exported scene (res://assets/spritekiln/<name>/<name>.tscn). Set before it enters the tree.
var scene: PackedScene

## Pixels above the floor (the drop at the entrance).
var lift := 0.0:
	set(v):
		lift = v
		if _spr:
			_spr.position = Vector2(0, FLOOR_Y * CELL_PX - lift)

## 0..1 pale blink (being hit).
var flash := 0.0:
	set(v):
		flash = clampf(v, 0.0, 1.0)
		if _mat:
			_mat.set_shader_parameter("flash", flash)

## 0 = whole, 1 = fully dissolved (death).
var dissolve := 0.0:
	set(v):
		dissolve = clampf(v, 0.0, 1.0)
		if _mat:
			_mat.set_shader_parameter("dissolve", dissolve)

var _spr: AnimatedSprite2D
var _mat: ShaderMaterial
var _swaps: Array = []           ## [[from, to], ...] as "rrggbb"
var _len := {}                   ## clip -> seconds
var _loop := {}                  ## clip -> bool
var _event_at := {}              ## clip -> {event -> seconds into the clip}


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = FxShader
	_mat.set_shader_parameter("seed", float(get_instance_id() % 97))
	_spr = scene.instantiate()
	_spr.emissive_frames = null
	_spr.material = _mat
	_spr.position = Vector2(0, FLOOR_Y * CELL_PX - lift)     # its origin is the ground under the feet
	_spr.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_spr)
	_read_clips()
	flash = flash
	dissolve = dissolve
	_apply_swaps()


## ART-010. Every colour `from` of the sheet is shown as `to`: `pairs` is [[from, to], ...], "rrggbb" each
## (scripts/hero/hero_colors.gd). An empty list shows the sheet as it is.
func recolor(pairs: Array) -> void:
	_swaps = pairs
	_apply_swaps()


func _apply_swaps() -> void:
	if _mat == null:
		return
	var from := PackedVector3Array()
	var to := PackedVector3Array()
	for p: Array in _swaps:
		if from.size() >= SWAP_MAX:
			push_warning("hero_look: more than %d colours to swap, the rest are left" % SWAP_MAX)
			break
		var a := Color.html(p[0])
		var b := Color.html(p[1])
		from.append(Vector3(a.r8, a.g8, a.b8))
		to.append(Vector3(b.r, b.g, b.b))
	var n := from.size()
	from.resize(SWAP_MAX)
	to.resize(SWAP_MAX)
	_mat.set_shader_parameter("swap_from", from)
	_mat.set_shader_parameter("swap_to", to)
	_mat.set_shader_parameter("swap_count", n)


func has_clip(clip: StringName) -> bool:
	return _len.has(clip)


## Seconds the clip takes at its own pace.
func clip_seconds(clip: StringName) -> float:
	return _len.get(clip, 0.0)


## Seconds into the clip at which its event fires (the blow's "hit"); -1 without it.
func event_seconds(clip: StringName, event: StringName) -> float:
	return (_event_at.get(clip, {}) as Dictionary).get(event, -1.0)


## Shows the clip as it is `seconds` in. A looping clip wraps; another holds its last frame.
func pose(clip: StringName, seconds: float) -> void:
	if not _spr or not _len.has(clip):
		return
	var t := maxf(seconds, 0.0)
	var total: float = _len[clip]
	if _loop[clip] and total > 0.0:
		t = fmod(t, total)
	_spr.play_anim(clip, true)
	_spr.advance(t)


## Turns it the way of a step on the grid (x right, y down).
func face(dir: Vector2i) -> void:
	if not _spr:
		return
	if dir.x > 0:
		_spr.set_facing(&"e")
	elif dir.x < 0:
		_spr.set_facing(&"w")
	elif dir.y < 0:
		_spr.set_facing(&"n")
	elif dir.y > 0:
		_spr.set_facing(&"s")


func _read_clips() -> void:
	var sheet: JSON = _spr.sheet
	if sheet == null or not (sheet.data is Dictionary):
		return
	var clips: Dictionary = (sheet.data as Dictionary).get("spritekiln", {}).get("animations", {})
	for key: String in clips:
		var clip: Dictionary = clips[key]
		var dirs: Dictionary = clip.get("directions", {})
		if dirs.is_empty():
			continue
		var first: Dictionary = dirs[dirs.keys()[0]]         # every direction keeps the same timing
		var durs: Array = first.get("durations", [])
		var starts: Array[float] = []
		var total := 0.0
		for d in durs:
			starts.append(total)
			total += float(d) / 1000.0
		var at := {}
		var events: Dictionary = first.get("events", {})
		for f: String in events:
			for e in events[f]:
				if int(f) < starts.size():
					at[StringName(e)] = starts[int(f)]
		_len[StringName(key)] = total
		_loop[StringName(key)] = bool(clip.get("loop", true))
		_event_at[StringName(key)] = at
