extends Node2D
## Draws the burrow cross-section from the grid.
## Local coordinates are pixels with the map's top-left cell corner at (0, 0).
##
## DEV-002. The map is not drawn afresh. What a cell shows is worked out once, as triangles
## with a colour at each corner (the class Geo below lays every shape out as the engine's own
## draw call would), and kept with the cell; each row of the map is one mesh, joined from its
## cells. When a cell changes, that cell and the lips of the open cells round it are worked
## out again, and only the rows they are in are joined again.
## Before, every shape was a draw call of its own in one canvas item: any change queued all of
## them again (tens of thousands on a large map), and the renderer walked through every one of
## them each frame, changed or not.
## The picture is the same as before: the same shapes, laid in the same order (all the blocks
## row by row, then the lips of the open cells row by row, then the frame).

const Spec := preload("res://scripts/burrow/grid_spec.gd")

const C_SOIL_A := Color("5b4132")
const C_SOIL_B := Color("6a4c38")
const C_SOIL_DEEP := Color("3c2a26")
const C_CAVE := Color("1d151c")
const C_CAVE_DEEP := Color("140e15")
const C_LIP_LIT := Color("9a7650")
const C_LIP_MID := Color("7a5a40")
const C_LIP_DARK := Color("4a3429")
const C_ROCK := Color("4a495a")
const C_ROCK_LIT := Color("70708a")
const C_ROCK_DARK := Color("2f2e3b")
const C_LINE := Color("120c11")

## What of the map this node draws. A scene that wants something shown behind the soil and in
## front of the back wall of the open cells (ART-013: a creature lying in a block, its back out
## of the block's face) uses two of these nodes, PART_BACK under PART_GROUND, with that thing
## between them.
const PART_ALL := 0
const PART_BACK := 1      ## only the back wall of the open cells
const PART_GROUND := 2    ## soil, rock, their lips into the open cells and the frame; open cells left clear

const NOT_YET := 255      ## in _body_kind: this cell's block has not been worked out

var grid: RefCounted
var hover_cell := Vector2i(-1, -1)
var part := PART_ALL

var _u := Spec.CELL_PX
var _ov: Node2D
var _flashes: Array[Dictionary] = []

var _cols := 0
var _rows := 0
var _body_v: Array = []                 ## by cell: the triangles of the block itself (soil, rock or back wall), a PackedVector2Array
var _body_c: Array = []                 ## by cell: their colours, a PackedColorArray
var _body_kind := PackedByteArray()     ## by cell: the kind those were worked out for
var _rim_v: Array = []                  ## by cell: the lips of an open cell
var _rim_c: Array = []
var _rim_stale := PackedByteArray()     ## by cell: 1 when its lips are to be worked out again
var _body_rows: Array[MeshInstance2D] = []
var _rim_rows: Array[MeshInstance2D] = []
var _body_dirty := {}                   ## rows whose mesh is to be joined again
var _rim_dirty := {}
var _join_queued := false
var _row_material: ShaderMaterial       ## Geo.material, one for all the rows


## Triangles with a colour at each corner, in the order they are to be drawn: what the draw
## calls of a CanvasItem put on the screen, gathered so that many of them can go into one mesh
## (Geo.mesh; drawn with Geo.material). Each method lays its shape out as the engine does for
## the call of the same name (Godot 4.7: an antialiased line is narrowed and given feathered
## edges as its canvas_item_add_line and canvas_item_add_polyline do), and the colours stay
## floats as the engine keeps them for such calls, so the result is the same picture.
class Geo:
	const FEATHER := 1.25               ## the engine's FEATHER_SIZE
	const SEGMENTS := 64                ## of a circle
	## A mesh's own colour array holds eight bits a channel, which shifts what is drawn half
	## clear by a step of 255 here and there; the colours go in a custom array as floats instead.
	const SHADER_CODE := "shader_type canvas_item;\nvoid vertex() {\n\tCOLOR *= CUSTOM0;\n}\n"

	static var _halved := {}            ## Color -> that colour as half floats (see line)

	var v := PackedVector2Array()
	var c := PackedColorArray()

	## The mesh of triangles `points` coloured `colors`; null for none.
	static func mesh(points: PackedVector2Array, colors: PackedColorArray) -> ArrayMesh:
		if points.is_empty():
			return null
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_CUSTOM0] = colors.to_byte_array().to_float32_array()
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return out

	## The material a canvas item needs to show such a mesh in its colours.
	static func material() -> ShaderMaterial:
		var shader := Shader.new()
		shader.code = SHADER_CODE
		var out := ShaderMaterial.new()
		out.shader = shader
		return out

	func _flat(points: PackedVector2Array, col: Color) -> void:
		v.append_array(points)
		var cc := PackedColorArray()
		cc.resize(points.size())
		cc.fill(col)
		c.append_array(cc)

	## Four points as the renderer draws a four-point primitive: 0 1 2, then 0 2 3.
	func _quad(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, c0: Color, c1: Color, c2: Color, c3: Color) -> void:
		v.append_array(PackedVector2Array([p0, p1, p2, p0, p2, p3]))
		c.append_array(PackedColorArray([c0, c1, c2, c0, c2, c3]))

	## A triangle strip.
	func _strip(points: PackedVector2Array, colors: PackedColorArray) -> void:
		var n := points.size() - 2
		if n <= 0:
			return
		var pv := PackedVector2Array()
		var pc := PackedColorArray()
		pv.resize(n * 3)
		pc.resize(n * 3)
		for i in n:
			pv[i * 3] = points[i]
			pv[i * 3 + 1] = points[i + 1]
			pv[i * 3 + 2] = points[i + 2]
			pc[i * 3] = colors[i]
			pc[i * 3 + 1] = colors[i + 1]
			pc[i * 3 + 2] = colors[i + 2]
		v.append_array(pv)
		c.append_array(pc)

	## draw_rect, filled.
	func rect(r: Rect2, col: Color) -> void:
		var a := r.position
		var b := r.end
		_flat(PackedVector2Array([a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]), col)

	## draw_colored_polygon.
	func poly(points: PackedVector2Array, col: Color) -> void:
		var idx := Geometry2D.triangulate_polygon(points)
		var n := idx.size()
		if n == 0:
			return
		var pv := PackedVector2Array()
		pv.resize(n)
		for i in n:
			pv[i] = points[idx[i]]
		_flat(pv, col)

	## draw_polygon with a colour for each point.
	func poly_colors(points: PackedVector2Array, colors: PackedColorArray) -> void:
		for i in Geometry2D.triangulate_polygon(points):
			v.push_back(points[i])
			c.push_back(colors[i])

	## draw_circle, filled.
	func circle(at: Vector2, radius: float, col: Color) -> void:
		var pv := PackedVector2Array()
		pv.resize(SEGMENTS * 3)
		var step := TAU / SEGMENTS
		var prev := at + Vector2(radius, 0.0)
		for i in SEGMENTS:
			var a := (i + 1) * step
			var next := at + Vector2(cos(a) * radius, sin(a) * radius)
			pv[i * 3] = prev
			pv[i * 3 + 1] = next
			pv[i * 3 + 2] = at
			prev = next
		_flat(pv, col)

	## The width the engine gives an antialiased line of width `w`: narrower, the feathered
	## edges make up for it.
	static func aa_width(w: float) -> float:
		if w <= 0.0:
			return w
		if w <= FEATHER * 2.0 + 0.00001:
			return w * 0.5
		if w <= FEATHER * 4.0 + 0.00001:
			return remap(w, FEATHER * 2.0, FEATHER * 4.0, w * 0.5, w - FEATHER * 0.5)
		return w - FEATHER * 0.5

	## A colour as the engine keeps it for a line: half floats (a mesh would keep it finer,
	## and here and there a pixel would come out a step of 255 off).
	static func half(col: Color) -> Color:
		if not _halved.has(col):
			var b := PackedByteArray([0, 0])
			var out := Color()
			for i in 4:
				b.encode_half(0, col[i])
				out[i] = b.decode_half(0)
			_halved[col] = out
		return _halved[col]

	## draw_line with a width of 0 or more.
	func line(from: Vector2, to: Vector2, col: Color, width: float, antialiased := false) -> void:
		var diff := from - to
		var dir := diff.orthogonal().normalized()
		if antialiased:
			width = aa_width(width)
		var t := dir * width * 0.5
		var bl := from + t
		var br := from - t
		var el := to + t
		var er := to - t
		var k := half(col)
		_quad(bl, br, er, el, k, k, k, k)
		if not antialiased:
			return
		var size := FEATHER
		if width >= 0.0 and width < 1.0:
			size *= width
		var border := dir * size
		var border2 := diff.normalized() * size
		var z := Color(k, 0.0)
		_quad(bl, bl + border, el + border, el, k, z, z, k)
		_quad(br, br - border, er - border, er, k, z, z, k)
		_quad(bl, bl + border2, br + border2, br, k, z, z, k)
		_quad(el, el - border2, er - border2, er, k, z, z, k)
		_quad(bl, bl + border2, bl + border + border2, bl + border, k, z, z, z)
		_quad(br, br + border2, br - border + border2, br - border, k, z, z, z)
		_quad(el, el - border2, el + border - border2, el + border, k, z, z, z)
		_quad(er, er - border2, er - border - border2, er - border, k, z, z, z)

	static func _segment_dir(points: PackedVector2Array, i: int, prev_dir: Vector2) -> Vector2:
		if i == points.size() - 1:
			return prev_dir
		var dir := (points[i + 1] - points[i]).normalized()
		return prev_dir if dir.is_zero_approx() else dir

	## Where the edge of the line stands off a corner, for a half width of 1.
	static func _edge_offset(dir: Vector2, prev_dir: Vector2) -> Vector2:
		var bisector := (prev_dir * dir.length() - dir * prev_dir.length()).normalized()
		var length := 1.0
		var sin_angle := sin(atan2(bisector.cross(prev_dir), bisector.dot(prev_dir)))
		if not is_zero_approx(sin_angle) and not dir.is_equal_approx(prev_dir):
			length = clampf(1.0 / sin_angle, -3.0, 3.0)
		else:
			bisector = dir.orthogonal()
		if bisector.is_zero_approx():
			bisector = dir.orthogonal()
		return bisector * length

	## draw_polyline in one colour with a width of 0 or more.
	func polyline(points: PackedVector2Array, col: Color, width: float, antialiased := false) -> void:
		var n := points.size()
		if n < 2:
			return
		if antialiased:
			width = aa_width(width)
		var loop := points[0].is_equal_approx(points[n - 1])
		var first_dir := Vector2.ZERO
		for i in range(1, n):
			first_dir = (points[i] - points[i - 1]).normalized()
			if not first_dir.is_zero_approx():
				break
		var last_dir := Vector2.ZERO
		for i in range(n - 1, 0, -1):
			last_dir = (points[i] - points[i - 1]).normalized()
			if not last_dir.is_zero_approx():
				break
		var caps := antialiased and not loop
		var k := col
		var z := Color(col, 0.0)
		var size := FEATHER
		if width < 1.0:
			size *= width
		var mid_v := PackedVector2Array()
		var mid_c := PackedColorArray()
		mid_v.resize(n * 2 + (4 if caps else 0))
		mid_c.resize(mid_v.size())
		var left_v := PackedVector2Array()
		var left_c := PackedColorArray()
		var right_v := PackedVector2Array()
		var right_c := PackedColorArray()
		if antialiased:
			left_v.resize(n * 2 + (5 if caps else 0))
			left_c.resize(left_v.size())
			right_v.resize(left_v.size())
			right_c.resize(left_v.size())
		var prev_dir := Vector2.ZERO
		for i in n:
			var first := i == 0
			var last := i == n - 1
			var dir := _segment_dir(points, i, prev_dir)
			if first and loop:
				prev_dir = last_dir
			elif last and loop:
				prev_dir = first_dir
			var base: Vector2
			if first and not loop:
				base = first_dir.orthogonal()
			elif last and not loop:
				base = last_dir.orthogonal()
			else:
				base = _edge_offset(dir, prev_dir)
			var edge := base * (width * 0.5)
			var pos := points[i]
			var j := i * 2 + (2 if caps else 0)
			mid_v[j] = pos + edge
			mid_v[j + 1] = pos - edge
			mid_c[j] = k
			mid_c[j + 1] = k
			if antialiased:
				var border := base * size
				left_v[j] = pos + edge
				left_v[j + 1] = pos + edge + border
				left_c[j] = k
				left_c[j + 1] = z
				right_v[j] = pos - edge
				right_v[j + 1] = pos - edge - border
				right_c[j] = k
				right_c[j + 1] = z
				if first and not loop:
					var begin := -dir * size
					mid_v[0] = pos + edge + begin
					mid_v[1] = pos - edge + begin
					mid_c[0] = z
					mid_c[1] = z
					left_v[0] = pos + edge + begin
					left_v[1] = pos + edge + begin + border
					left_c[0] = z
					left_c[1] = z
					right_v[0] = pos - edge + begin
					right_v[1] = pos - edge + begin - border
					right_c[0] = z
					right_c[1] = z
				if last and not loop:
					var end := prev_dir * size
					var e := n * 2 + 2
					mid_v[e] = pos + edge + end
					mid_v[e + 1] = pos - edge + end
					mid_c[e] = z
					mid_c[e + 1] = z
					left_v[e] = pos + edge
					left_v[e + 1] = pos + edge + end + border
					left_v[e + 2] = pos + edge + end
					left_c[e] = k
					left_c[e + 1] = z
					left_c[e + 2] = z
					right_v[e] = pos - edge
					right_v[e + 1] = pos - edge + end - border
					right_v[e + 2] = pos - edge + end
					right_c[e] = k
					right_c[e + 1] = z
					right_c[e + 2] = z
			prev_dir = dir
		_strip(mid_v, mid_c)
		if antialiased:
			_strip(left_v, left_c)
			_strip(right_v, right_c)


func setup(g: RefCounted) -> void:
	grid = g
	_cols = grid.cols
	_rows = grid.rows
	var cells := _cols * _rows
	_body_kind.resize(cells)
	_body_kind.fill(NOT_YET)
	_rim_stale.resize(cells)
	for i in cells:
		_body_v.append(PackedVector2Array())
		_body_c.append(PackedColorArray())
		_rim_v.append(PackedVector2Array())
		_rim_c.append(PackedColorArray())
	_row_material = Geo.material()
	# drawn in this order: the blocks, the lips, the frame, the hover and the flashes
	for y in _rows:
		_body_rows.append(_new_row())
	if part != PART_BACK:
		for y in _rows:
			_rim_rows.append(_new_row())
		var frame := Node2D.new()
		add_child(frame)
		frame.draw.connect(func() -> void:
			frame.draw_rect(Rect2(Vector2.ZERO, Vector2(_cols, _rows) * _u), C_LINE, false, 3.0))
	_ov = Node2D.new()
	add_child(_ov)
	_ov.draw.connect(_draw_overlay)
	grid.cell_changed.connect(_on_cell_changed)
	grid.was_reset.connect(_on_reset)
	_all_dirty()
	_join()


func _new_row() -> MeshInstance2D:
	var row := MeshInstance2D.new()
	row.material = _row_material
	add_child(row)
	return row


func set_hover(c: Vector2i) -> void:
	if c != hover_cell:
		hover_cell = c
		_ov.queue_redraw()


## Brief crumble flash where a cell was just dug.
func flash_cell(c: Vector2i) -> void:
	_flashes.append({"cell": c, "t": 0.0})


func _process(delta: float) -> void:
	if _flashes.is_empty():
		return
	for f in _flashes:
		f.t += delta
	_flashes = _flashes.filter(func(f: Dictionary) -> bool: return f.t < 0.3)
	_ov.queue_redraw()


# ------------------------------------------------------------------ what has changed

## Cell `c` is of another kind now (dug, or made into a den or out of one): its own block, and
## the lips of the open cells round it, which follow what is beside and cornerwise of them.
func _on_cell_changed(c: Vector2i) -> void:
	if not grid.in_bounds(c):
		return
	_body_dirty[c.y] = true
	if part != PART_BACK:
		for y in range(maxi(c.y - 1, 0), mini(c.y + 2, _rows)):
			for x in range(maxi(c.x - 1, 0), mini(c.x + 2, _cols)):
				_rim_stale[y * _cols + x] = 1
			_rim_dirty[y] = true
	_queue_join()


func _on_reset() -> void:
	_flashes.clear()
	_all_dirty()
	_queue_join()


func _all_dirty() -> void:
	_rim_stale.fill(1)
	for y in _rows:
		_body_dirty[y] = true
		if part != PART_BACK:
			_rim_dirty[y] = true


## The rows that have changed are joined again once, after everything this frame has done to
## the grid and before the frame is drawn.
func _queue_join() -> void:
	if not _join_queued:
		_join_queued = true
		_join.call_deferred()


func _join() -> void:
	_join_queued = false
	for y: int in _body_dirty:
		_join_bodies(y)
	_body_dirty.clear()
	for y: int in _rim_dirty:
		_join_rims(y)
	_rim_dirty.clear()


## Row `y` of blocks as one mesh. A block is worked out again only if its cell is of another
## kind than when it was last worked out.
func _join_bodies(y: int) -> void:
	var v := PackedVector2Array()
	var col := PackedColorArray()
	for x in _cols:
		var i := y * _cols + x
		var c := Vector2i(x, y)
		var kind: int = grid.kind(c)
		if _body_kind[i] != kind:
			_body_kind[i] = kind
			var g := Geo.new()
			match kind:
				Spec.SOIL:
					if part != PART_BACK:
						_soil(g, c)
				Spec.ROCK:
					if part != PART_BACK:
						_rock(g, c)
				_:
					if part != PART_GROUND:
						_cave(g, c)
			_body_v[i] = g.v
			_body_c[i] = g.c
		v.append_array(_body_v[i])
		col.append_array(_body_c[i])
	_body_rows[y].mesh = Geo.mesh(v, col)


## Row `y` of lips as one mesh.
func _join_rims(y: int) -> void:
	var v := PackedVector2Array()
	var col := PackedColorArray()
	for x in _cols:
		var i := y * _cols + x
		if _rim_stale[i] == 1:
			_rim_stale[i] = 0
			if grid.is_open(Vector2i(x, y)):
				var g := Geo.new()
				_rims(g, Vector2i(x, y))
				_rim_v[i] = g.v
				_rim_c[i] = g.c
			elif not _rim_v[i].is_empty():
				_rim_v[i] = PackedVector2Array()
				_rim_c[i] = PackedColorArray()
		v.append_array(_rim_v[i])
		col.append_array(_rim_c[i])
	_rim_rows[y].mesh = Geo.mesh(v, col)


# ------------------------------------------------------------------ what a cell shows

func _h(x: int, y: int, k: int) -> float:
	var n := (x * 73856093) ^ (y * 19349663) ^ (k * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xFFFF) / 65535.0


func _blob(c: Vector2, rx: float, ry: float, n: int, x: int, y: int, k: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		var w := 0.8 + 0.4 * _h(x * 7 + i, y, k)
		pts.append(c + Vector2(cos(a) * rx * w, sin(a) * ry * w))
	return pts


func _depth(y: int) -> float:
	return float(y) / float(maxi(grid.rows - 1, 1))


func _solid(c: Vector2i) -> bool:
	return not grid.is_open(c)


func _soil(g: Geo, c: Vector2i) -> void:
	var o := Vector2(c) * _u
	var base := C_SOIL_A.lerp(C_SOIL_B, _h(c.x, c.y, 1)).lerp(C_SOIL_DEEP, _depth(c.y) * 0.55)
	g.rect(Rect2(o, Vector2(_u, _u)), base)
	# Packed-earth speckles.
	for i in 6:
		var p := o + Vector2(_h(c.x, c.y, 10 + i), _h(c.x, c.y, 20 + i)) * _u
		var r := (0.03 + 0.05 * _h(c.x, c.y, 30 + i)) * _u
		var dark := _h(c.x, c.y, 40 + i) < 0.6
		g.poly(_blob(p, r * 1.5, r, 7, c.x, c.y, 50 + i), Color(0, 0, 0, 0.13) if dark else Color(1, 0.88, 0.7, 0.07))
	# A pebble or a root thread in some blocks.
	var pick := _h(c.x, c.y, 2)
	if pick < 0.28:
		var p := o + Vector2(0.25 + 0.5 * _h(c.x, c.y, 3), 0.25 + 0.5 * _h(c.x, c.y, 4)) * _u
		var pts := _blob(p, 0.09 * _u, 0.065 * _u, 7, c.x, c.y, 5)
		g.poly(pts, Color("7d7482").lerp(base, 0.35))
		pts.append(pts[0])
		g.polyline(pts, Color(0, 0, 0, 0.35), 1.2, true)
	elif pick > 0.74:
		var a := o + Vector2(0.15 + 0.3 * _h(c.x, c.y, 6), 0.2 + 0.2 * _h(c.x, c.y, 7)) * _u
		var root := PackedVector2Array([a])
		for i in 4:
			a += Vector2(0.14 + 0.06 * _h(c.x, c.y, 60 + i), (0.18 * _h(c.x, c.y, 70 + i)) - 0.03) * _u
			root.append(a)
		g.polyline(root, Color("8a6a4c").lerp(base, 0.3), 1.6, true)
	# Block seams: faint, so a block reads as one diggable unit without looking like tiles.
	g.line(o + Vector2(0, _u), o + Vector2(_u, _u), Color(0, 0, 0, 0.13), 1.5)
	g.line(o + Vector2(_u, 0), o + Vector2(_u, _u), Color(0, 0, 0, 0.13), 1.5)
	g.line(o + Vector2(1, 1), o + Vector2(_u - 1, 1), Color(1, 0.9, 0.75, 0.05), 1.0)


func _rock(g: Geo, c: Vector2i) -> void:
	var o := Vector2(c) * _u
	var base := C_ROCK_DARK.lerp(C_ROCK, 0.35 + 0.3 * _h(c.x, c.y, 1)).lerp(Color("1b1a24"), _depth(c.y) * 0.3)
	g.rect(Rect2(o, Vector2(_u, _u)), base)
	# Two or three stone slabs per block.
	var split := 0.4 + 0.2 * _h(c.x, c.y, 2)
	var slabs: Array[Rect2] = [Rect2(0.04, 0.05, 0.92, split - 0.07), Rect2(0.04, split + 0.02, 0.5 + 0.2 * _h(c.x, c.y, 3) - 0.06, 0.93 - split)]
	slabs.append(Rect2(slabs[1].end.x + 0.04, split + 0.02, 0.92 - slabs[1].end.x, 0.93 - split))
	for i in slabs.size():
		var r := slabs[i]
		var k := 0.04 * _u
		var a := o + r.position * _u
		var b := o + r.end * _u
		var pts := PackedVector2Array([a + Vector2(k, 0), Vector2(b.x - k, a.y), Vector2(b.x, a.y + k), Vector2(b.x, b.y - k),
			Vector2(b.x - k, b.y), Vector2(a.x + k, b.y), Vector2(a.x, b.y - k), a + Vector2(0, k)])
		g.poly(pts, C_ROCK.lerp(C_ROCK_DARK, 0.5 * _h(c.x, c.y, 10 + i)).lerp(Color("1b1a24"), _depth(c.y) * 0.3))
		g.polyline(PackedVector2Array([pts[7], pts[0], pts[1]]), Color(C_ROCK_LIT, 0.7), 1.5, true)
		g.polyline(PackedVector2Array([pts[2], pts[3], pts[4], pts[5]]), Color(0, 0, 0, 0.45), 1.5, true)


func _cave(g: Geo, c: Vector2i) -> void:
	var o := Vector2(c) * _u
	g.rect(Rect2(o, Vector2(_u, _u)), C_CAVE.lerp(C_CAVE_DEEP, _depth(c.y)))
	# Scrape marks on the back wall.
	for i in 3:
		var p := o + Vector2(0.15 + 0.7 * _h(c.x, c.y, 80 + i), 0.15 + 0.6 * _h(c.x, c.y, 84 + i)) * _u
		g.line(p, p + Vector2(0.1, 0.13) * _u, Color(1, 0.85, 0.8, 0.045), 2.0, true)
	g.poly(_blob(o + Vector2(0.5, 0.52) * _u, 0.34 * _u, 0.3 * _u, 12, c.x, c.y, 90), Color(1, 0.8, 0.7, 0.022))


## Soil lips where an open cell meets solid ground, plus corner fillets.
func _rims(g: Geo, c: Vector2i) -> void:
	var o := Vector2(c) * _u
	var rim := Spec.WALL_RIM * _u
	# side index: 0 right, 1 bottom, 2 left, 3 top (matches Spec.DIRS)
	var corners: Array[Vector2] = [o + Vector2(_u, 0), o + Vector2(_u, _u), o + Vector2(0, _u), o]
	for s in 4:
		var d: Vector2i = Spec.DIRS[s]
		if not _solid(c + d):
			continue
		var a: Vector2 = corners[s]
		var b: Vector2 = corners[(s + 1) % 4]
		var inward := -Vector2(d)
		var rock: bool = grid.kind(c + d) == Spec.ROCK
		var col: Color
		if rock:
			col = [C_ROCK, C_ROCK_LIT, C_ROCK, C_ROCK_DARK][s]
		else:
			col = [C_LIP_MID, C_LIP_LIT, C_LIP_MID, C_LIP_DARK][s]
		col = col.lerp(C_CAVE_DEEP, _depth(c.y) * 0.3)
		var inner := PackedVector2Array()
		var n := 6
		for i in n + 1:
			var t := float(i) / n
			var depth := rim if (i <= 1 or i >= n - 1) else rim * (0.65 + 0.85 * _h(c.x * 4 + s, c.y, 100 + i))
			inner.append(a.lerp(b, t) + inward * depth)
		var poly := PackedVector2Array([a])
		poly.append_array(inner)
		poly.append(b)
		if s == 3:
			# Ceiling: a soft shadow falls into the tunnel.
			var sh := 0.26 * _u
			g.poly_colors(PackedVector2Array([a, b, b + inward * sh, a + inward * sh]),
				PackedColorArray([Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
		g.poly(poly, col)
		g.polyline(inner, C_LINE, 1.6, true)
		if s == 1:
			# Floor: a lit edge and a few crumbs.
			var lit := PackedVector2Array()
			for v in inner:
				lit.append(v + Vector2(0, 1.6))
			g.polyline(lit, Color(1, 0.92, 0.75, 0.22), 1.2, true)
			for i in 2:
				if _h(c.x, c.y, 120 + i) < 0.55:
					var p := a.lerp(b, 0.15 + 0.7 * _h(c.x, c.y, 124 + i)) + inward * (rim + 1.5)
					g.circle(p, 1.3 + 1.2 * _h(c.x, c.y, 128 + i), C_LIP_MID.lerp(C_CAVE, 0.2))
		elif s == 3 and not rock and _h(c.x, c.y, 130) < 0.4:
			# A root tip hanging from the ceiling.
			var p := a.lerp(b, 0.2 + 0.6 * _h(c.x, c.y, 131)) + inward * rim * 0.8
			var len := (0.1 + 0.1 * _h(c.x, c.y, 132)) * _u
			g.polyline(PackedVector2Array([p, p + Vector2(1.5, len * 0.5), p + Vector2(-1.0, len)]), Color("8a6a4c"), 1.5, true)
	# Corners.
	for s in 4:
		var d1: Vector2i = Spec.DIRS[(s + 3) % 4]   # side that ends at corners[s]
		var d2: Vector2i = Spec.DIRS[s]             # side that starts at corners[s]
		var k: Vector2 = corners[s]
		var in1 := -Vector2(d1)
		var in2 := -Vector2(d2)
		var s1 := _solid(c + d1)
		var s2 := _solid(c + d2)
		if s1 and s2:
			# Convex pocket: round it off with packed earth.
			# The curve runs between the inner edges of the two lips, so it joins them cleanly.
			var r := _u / 6.0
			var pts := PackedVector2Array([k, k + in2 * r])
			var arc := PackedVector2Array()
			for i in 7:
				var t := float(i) / 6.0
				var p0 := k + in2 * r + in1 * rim
				var p2 := k + in1 * r + in2 * rim
				var ctrl := k + (in1 + in2) * rim * 1.5
				arc.append(p0.lerp(ctrl, t).lerp(ctrl.lerp(p2, t), t))
			pts.append_array(arc)
			pts.append(k + in1 * r)
			var rocky: bool = grid.kind(c + d1) == Spec.ROCK and grid.kind(c + d2) == Spec.ROCK
			g.poly(pts, (C_ROCK if rocky else C_LIP_MID).lerp(C_CAVE_DEEP, _depth(c.y) * 0.3 + (0.25 if in1.y + in2.y > 0 else 0.0)))
			g.polyline(arc, C_LINE, 1.6, true)
		elif not s1 and not s2 and _solid(c + d1 + d2):
			# Outer corner of a soil block poking into a junction: soften its tip.
			var r := rim
			var pts := PackedVector2Array([k])
			var arc := PackedVector2Array()
			for i in 6:
				var ang := lerpf(in2.angle(), in2.angle() + angle_difference(in2.angle(), in1.angle()), float(i) / 5.0)
				arc.append(k + Vector2.from_angle(ang) * r)
			pts.append_array(arc)
			g.poly(pts, (C_ROCK if grid.kind(c + d1 + d2) == Spec.ROCK else C_LIP_MID).lerp(C_CAVE_DEEP, _depth(c.y) * 0.3))
			g.polyline(arc, C_LINE, 1.6, true)


func _draw_overlay() -> void:
	for f in _flashes:
		var k: float = 1.0 - f.t / 0.3
		var o := Vector2(f.cell) * _u
		_ov.draw_rect(Rect2(o, Vector2(_u, _u)), Color(C_LIP_LIT, 0.55 * k * k))
	if grid != null and grid.in_bounds(hover_cell):
		var o := Vector2(hover_cell) * _u
		var r := Rect2(o + Vector2(3, 3), Vector2(_u - 6, _u - 6))
		if grid.can_dig(hover_cell):
			_ov.draw_rect(r, Color(1, 0.9, 0.55, 0.13))
			_ov.draw_rect(r, Color(1, 0.9, 0.55, 0.85), false, 2.0)
		elif grid.is_open(hover_cell):
			_ov.draw_rect(r, Color(0.7, 0.95, 1.0, 0.35), false, 1.5)
		else:
			_ov.draw_rect(r, Color(1, 0.4, 0.35, 0.3), false, 1.5)
