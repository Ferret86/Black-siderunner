class_name LevelArt
extends Node2D
## The look of a level of area 1 (jungle ruin), drawn in code in the flat,
## outlined manner of the heroine: few clear tones per surface, a light and a
## shadow tone, dark contours. Everything here is still: it is drawn once.
## Three parts, each its own node: the backdrop (sky and far layers that move
## slower than the camera), plants and ruins standing behind the ground, and
## the ground itself.

const LINE := Color(0.13, 0.14, 0.16)                # contours
const STONE := Color(0.56, 0.58, 0.52)
const STONE_LIGHT := Color(0.68, 0.7, 0.62)
const STONE_DARK := Color(0.43, 0.46, 0.44)
const STONE_DEEP := Color(0.24, 0.28, 0.31)          # far below the surface
const MORTAR := Color(0.3, 0.33, 0.34)
const MOSS := Color(0.36, 0.62, 0.3)
const MOSS_LIGHT := Color(0.56, 0.78, 0.36)
const MOSS_DARK := Color(0.2, 0.42, 0.26)
const WOOD := Color(0.62, 0.44, 0.27)
const WOOD_LIGHT := Color(0.76, 0.58, 0.36)
const WOOD_DARK := Color(0.4, 0.27, 0.17)
const GOLD := Color(0.96, 0.74, 0.28)
const ROW := 48.0                                    # height of a course of stones
const BRICK := 96.0
const STEP := 24.0                                   # edges are looked at in pieces of this length

enum Part { GROUND, BEHIND, FAR, MID, NEAR }

var part := Part.GROUND
var blocks: Array[Rect2] = []
var span := Rect2()                                  # what the camera can ever show of this layer


## Adds backdrop, scenery and ground to a level. Returns the layers that move
## slower than the camera as [node, share of the camera's way they follow].
static func build(level: Node2D, rects: Array[Rect2]) -> Array:
	var world := Rect2()
	for i in rects.size():
		world = rects[i] if i == 0 else world.merge(rects[i])
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	var sky := TextureRect.new()
	var fade := Gradient.new()
	fade.set_color(0, Color(0.27, 0.6, 0.78))
	fade.set_color(1, Color(0.98, 0.9, 0.68))
	fade.add_point(0.55, Color(0.62, 0.84, 0.82))
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	tex.width = 8
	tex.height = 256
	sky.texture = tex
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_layer.add_child(sky)
	level.add_child(sky_layer)

	var slow := []
	for entry in [[Part.FAR, 0.1], [Part.MID, 0.3], [Part.NEAR, 0.55]]:
		var layer := LevelArt.new()
		layer.part = entry[0]
		var share: float = entry[1]
		# the stretch of this layer that can come into view, with room for wide screens
		layer.span = Rect2(world.position * share - Vector2(1700, 1100), world.size * share + Vector2(3400, 2200))
		layer.z_index = -20 + int(entry[0])
		level.add_child(layer)
		slow.append([layer, share])
	for kind in [Part.BEHIND, Part.GROUND]:
		var node := LevelArt.new()
		node.part = kind
		node.blocks = rects
		node.z_index = -3 if kind == Part.BEHIND else -2
		level.add_child(node)
	return slow


## A number from 0 to 1 that is always the same for the same two whole numbers.
static func chance(a: int, b: int) -> float:
	var n := (a * 73856093) ^ (b * 19349663) ^ 0x5bd1e995
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0


func _draw() -> void:
	match part:
		Part.GROUND: _draw_ground()
		Part.BEHIND: _draw_behind()
		Part.FAR: _draw_far()
		Part.MID: _draw_trees(Color(0.3, 0.56, 0.5), Color(0.38, 0.65, 0.55), 330.0, 1.0, 11)
		Part.NEAR: _draw_trees(Color(0.17, 0.4, 0.36), Color(0.23, 0.5, 0.4), 250.0, 1.35, 29)


# ---------------------------------------------------------------- the ground
func _draw_ground() -> void:
	for rect in blocks:
		if rect.size.y <= 40.0:
			_beam(rect)
		else:
			_masonry(rect)
	for rect in blocks:
		_edges(rect)


func _inside_other(point: Vector2, own: Rect2) -> bool:
	for rect in blocks:
		if rect != own and rect.has_point(point):
			return true
	return false


## Courses of stone in three tones; further down the wall sinks into shadow.
func _masonry(rect: Rect2) -> void:
	var row := int(floor(rect.position.y / ROW))
	while row * ROW < rect.end.y:
		var top := maxf(row * ROW, rect.position.y)
		var bottom := minf((row + 1) * ROW, rect.end.y)
		var deep := clampf((top - rect.position.y - 400.0) / 900.0, 0.0, 0.6) if rect.size.x > 200.0 else 0.0   # not for walls
		draw_rect(Rect2(rect.position.x, top, rect.size.x, bottom - top), STONE.lerp(STONE_DEEP, deep))
		var shift := BRICK * 0.5 if row % 2 != 0 else 0.0
		var col := int(floor((rect.position.x - shift) / BRICK))
		while col * BRICK + shift < rect.end.x:
			var left := maxf(col * BRICK + shift, rect.position.x)
			var right := minf((col + 1) * BRICK + shift, rect.end.x)
			var pick := chance(col, row)
			if pick < 0.22 or pick > 0.8:
				var tone := STONE_LIGHT if pick < 0.22 else STONE_DARK
				draw_rect(Rect2(left, top, right - left, bottom - top), tone.lerp(STONE_DEEP, deep))
			elif pick > 0.7 and deep < 0.5 and right - left > 60.0 and bottom - top > 40.0:
				# a crack across a stone
				var from := Vector2(left + 18.0, top + 8.0)
				draw_polyline(PackedVector2Array([from, from + Vector2(14, 12), from + Vector2(8, 22), from + Vector2(22, 34)]),
						MORTAR, 2.0)
			if left > rect.position.x + 1.0:
				draw_line(Vector2(left, top), Vector2(left, bottom), MORTAR.lerp(STONE_DEEP, deep * 0.7), 2.0)
			col += 1
		if top > rect.position.y + 1.0:
			draw_line(Vector2(rect.position.x, top), Vector2(rect.end.x, top), MORTAR.lerp(STONE_DEEP, deep * 0.7), 2.0)
		row += 1


## A wooden beam with planks and nails.
func _beam(rect: Rect2) -> void:
	draw_rect(rect, WOOD)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.3)), WOOD_LIGHT)
	draw_rect(Rect2(rect.position.x, rect.end.y - rect.size.y * 0.25, rect.size.x, rect.size.y * 0.25), WOOD_DARK)
	var x := rect.position.x + 46.0
	while x < rect.end.x - 10.0:
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), WOOD_DARK, 2.0)
		draw_circle(Vector2(x - 10.0, rect.get_center().y), 2.5, LINE)
		x += 46.0


## Contours where a block borders on air, moss and grass on open tops, vines
## under open undersides.
func _edges(rect: Rect2) -> void:
	var wood := rect.size.y <= 40.0
	var x := rect.position.x
	while x < rect.end.x - 0.5:
		var to := minf(x + STEP, rect.end.x)
		var mid := (x + to) * 0.5
		var cell := int(floor(x / STEP))
		if not _inside_other(Vector2(mid, rect.position.y - 2.0), rect):
			if wood:
				draw_line(Vector2(x, rect.position.y), Vector2(to, rect.position.y), LINE, 3.0)
			else:
				_moss(x, to, rect.position.y, cell)
		if not _inside_other(Vector2(mid, rect.end.y + 2.0), rect):
			draw_line(Vector2(x, rect.end.y), Vector2(to, rect.end.y), LINE, 3.0)
			if chance(cell, 7) < 0.3 and rect.end.y < 350.0:
				_vine(Vector2(mid, rect.end.y), 40.0 + 110.0 * chance(cell, 8), cell)
		x = to
	var y := rect.position.y
	while y < rect.end.y - 0.5:
		var to := minf(y + STEP, rect.end.y)
		var mid := (y + to) * 0.5
		for side: float in [-1.0, 1.0]:
			var edge := rect.position.x if side < 0.0 else rect.end.x
			if not _inside_other(Vector2(edge + side * 2.0, mid), rect):
				if not wood:
					# the side that catches the light, the side in shadow
					draw_rect(Rect2(edge - (0.0 if side < 0.0 else 7.0), y, 7.0, to - y),
							Color(STONE_LIGHT, 0.55) if side < 0.0 else Color(STONE_DEEP, 0.45))
				draw_line(Vector2(edge, y), Vector2(edge, to), LINE, 3.0)
		y = to


## A cushion of moss on a piece of an open top, with drips and blades of grass.
func _moss(from: float, to: float, y: float, cell: int) -> void:
	var drip := 6.0 + 16.0 * chance(cell, 1)
	draw_colored_polygon(PackedVector2Array([Vector2(from, y - 5.0), Vector2(to, y - 5.0), Vector2(to, y + 8.0),
			Vector2((from + to) * 0.5, y + 8.0 + drip), Vector2(from, y + 8.0)]), MOSS)
	draw_polyline(PackedVector2Array([Vector2(from, y + 8.0), Vector2((from + to) * 0.5, y + 8.0 + drip), Vector2(to, y + 8.0)]),
			MOSS_DARK, 2.0)
	draw_rect(Rect2(from, y - 5.0, to - from, 4.0), MOSS_LIGHT)
	draw_line(Vector2(from, y - 5.0), Vector2(to, y - 5.0), LINE, 2.5)
	if chance(cell, 2) < 0.45:
		# a tuft of grass
		var base := Vector2(from + (to - from) * chance(cell, 3), y - 5.0)
		for blade in 3:
			var lean := (blade - 1) * 7.0 + 4.0 * (chance(cell, 4 + blade) - 0.5)
			var high := 12.0 + 12.0 * chance(cell, 9 + blade)
			draw_colored_polygon(PackedVector2Array([base + Vector2(-3, 0), base + Vector2(lean, -high), base + Vector2(3, 0)]),
					MOSS_LIGHT if blade == 1 else MOSS)
	elif chance(cell, 2) > 0.94:
		# a small flower
		var at := Vector2((from + to) * 0.5, y - 16.0)
		draw_line(at, at + Vector2(0, 11), MOSS_DARK, 2.0)
		draw_circle(at, 5.0, Color(0.95, 0.42, 0.5))
		draw_circle(at, 2.0, GOLD)


## A vine with leaves hanging down from a point.
func _vine(from: Vector2, length: float, seed_nr: int) -> void:
	var points := PackedVector2Array()
	var steps := int(length / 14.0)
	for i in steps + 1:
		points.append(from + Vector2(5.0 * sin(i * 0.9 + seed_nr), i * 14.0))
	draw_polyline(points, MOSS_DARK, 3.0)
	for i in range(1, steps + 1):
		var side := 1.0 if (i + seed_nr) % 2 == 0 else -1.0
		var at := points[i]
		draw_colored_polygon(PackedVector2Array([at, at + Vector2(side * 11.0, -4.0), at + Vector2(side * 13.0, 5.0),
				at + Vector2(side * 4.0, 7.0)]), MOSS if i % 3 != 0 else MOSS_LIGHT)


# ---------------------------------------------------------------- behind the ground
## Broken columns, ferns and bushes standing on the open tops, in muted tones
## so that nothing of it reads as something to stand on.
func _draw_behind() -> void:
	for rect in blocks:
		if rect.size.y <= 40.0 or rect.size.x < 180.0:
			continue
		var x := rect.position.x + 60.0
		while x < rect.end.x - 60.0:
			var cell := int(floor(x / 120.0))
			var pick := chance(cell, 41)
			var at := Vector2(x + 50.0 * (chance(cell, 42) - 0.5), rect.position.y)
			if not _inside_other(at + Vector2(0, -30), rect) and not _inside_other(at + Vector2(0, -200), rect):
				if pick < 0.16:
					_column(at, 150.0 + 170.0 * chance(cell, 43), cell)
				elif pick < 0.5:
					_fern(at, 0.8 + 0.7 * chance(cell, 44), cell)
				elif pick < 0.62:
					_bush(at, 0.8 + 0.6 * chance(cell, 45))
			x += 120.0


func _column(foot: Vector2, height: float, seed_nr: int) -> void:
	var stone := Color(0.5, 0.58, 0.56)
	var shade := Color(0.4, 0.49, 0.5)
	var edge := Color(0.27, 0.35, 0.38)
	var body := Rect2(foot.x - 24.0, foot.y - height, 48.0, height)
	draw_rect(body, stone)
	draw_rect(Rect2(body.position.x + 30.0, body.position.y, 18.0, height), shade)
	var y := foot.y - 44.0
	while y > body.position.y + 10.0:
		draw_line(Vector2(body.position.x, y), Vector2(body.end.x, y), edge, 2.0)
		y -= 44.0
	draw_rect(body, edge, false, 3.0)
	draw_rect(Rect2(foot.x - 32.0, foot.y - 16.0, 64.0, 16.0), stone)
	draw_rect(Rect2(foot.x - 32.0, foot.y - 16.0, 64.0, 16.0), edge, false, 3.0)
	# the broken top
	var top := body.position.y
	draw_colored_polygon(PackedVector2Array([Vector2(body.position.x - 1.5, top - 2.0), Vector2(body.position.x + 14.0, top - 16.0),
			Vector2(body.position.x + 26.0, top - 5.0), Vector2(body.end.x + 1.5, top - 20.0 * chance(seed_nr, 46) - 4.0),
			Vector2(body.end.x + 1.5, top + 2.0), Vector2(body.position.x - 1.5, top + 2.0)]), stone)
	draw_polyline(PackedVector2Array([Vector2(body.position.x, top), Vector2(body.position.x + 14.0, top - 16.0),
			Vector2(body.position.x + 26.0, top - 5.0), Vector2(body.end.x, top - 20.0 * chance(seed_nr, 46) - 4.0),
			Vector2(body.end.x, top)]), edge, 3.0)
	_vine(Vector2(body.position.x + 8.0, top - 6.0), height * 0.5, seed_nr)


func _fern(foot: Vector2, size: float, seed_nr: int) -> void:
	for i in 5:
		var angle := -PI * 0.5 + (i - 2) * 0.42 + 0.2 * (chance(seed_nr, 50 + i) - 0.5)
		var tip := foot + Vector2(cos(angle), sin(angle)) * 64.0 * size + Vector2(0, 16.0 * absf(i - 2.0))
		var side := Vector2(-sin(angle), cos(angle)) * 9.0 * size
		var mid := foot.lerp(tip, 0.5)
		draw_colored_polygon(PackedVector2Array([foot, mid + side, tip, mid - side]),
				Color(0.2, 0.47, 0.34) if i % 2 == 0 else Color(0.27, 0.55, 0.36))
		draw_line(foot, tip, Color(0.14, 0.34, 0.28), 2.0)


func _bush(foot: Vector2, size: float) -> void:
	for blob in [[-34.0, -22.0, 30.0], [30.0, -24.0, 32.0], [0.0, -44.0, 38.0]]:
		draw_circle(foot + Vector2(blob[0], blob[1]) * size, blob[2] * size, Color(0.18, 0.43, 0.33))
	for blob in [[-38.0, -30.0, 16.0], [-4.0, -58.0, 20.0], [28.0, -36.0, 14.0]]:
		draw_circle(foot + Vector2(blob[0], blob[1]) * size, blob[2] * size, Color(0.27, 0.55, 0.36))


# ---------------------------------------------------------------- far away
## Two ridges in the haze and the stepped temple the way leads to.
func _draw_far() -> void:
	var sun := Vector2(span.position.x + span.size.x * 0.62, -330.0)
	draw_circle(sun, 150.0, Color(1.0, 0.97, 0.82, 0.35))
	draw_circle(sun, 96.0, Color(1.0, 0.98, 0.88, 0.9))
	_ridge(Color(0.6, 0.8, 0.8), -60.0, 190.0, 380.0, 3)
	var temple := Vector2(span.position.x + span.size.x * 0.55, 60.0)
	var tone := Color(0.5, 0.71, 0.72)
	for i in 5:
		var half := 250.0 - i * 44.0
		draw_rect(Rect2(temple.x - half, temple.y - (i + 1) * 46.0, half * 2.0, 46.0), tone)
		draw_rect(Rect2(temple.x + half - 26.0, temple.y - (i + 1) * 46.0, 26.0, 46.0), tone.darkened(0.1))
	draw_rect(Rect2(temple.x - 40.0, temple.y - 5 * 46.0 - 54.0, 80.0, 54.0), tone)
	draw_rect(Rect2(temple.x - 14.0, temple.y - 5 * 46.0 - 34.0, 28.0, 34.0), tone.darkened(0.25))
	_ridge(Color(0.47, 0.7, 0.68), 40.0, 120.0, 260.0, 17)
	draw_rect(Rect2(span.position.x, 150.0, span.size.x, span.end.y - 150.0), Color(0.47, 0.7, 0.68))


## A line of hills: base height, how high they rise, how wide one is.
func _ridge(tone: Color, base: float, rise: float, width: float, seed_nr: int) -> void:
	var points := PackedVector2Array([Vector2(span.position.x, span.end.y)])
	var i := int(floor(span.position.x / width)) - 1
	while i * width < span.end.x + width:
		points.append(Vector2(i * width, base + 40.0 * chance(i, seed_nr + 1)))
		points.append(Vector2((i + 0.5) * width, base - rise * (0.45 + 0.55 * chance(i, seed_nr))))
		i += 1
	points.append(Vector2(span.end.x + width, span.end.y))
	draw_colored_polygon(points, tone)


## A wall of jungle: trunks and crowns in two tones, solid below.
func _draw_trees(tone: Color, light: Color, height: float, size: float, seed_nr: int) -> void:
	var ground := 120.0 * size
	draw_rect(Rect2(span.position.x, ground - 60.0, span.size.x, span.end.y - ground + 60.0), tone)
	var gap := 210.0 * size
	var i := int(floor(span.position.x / gap)) - 1
	while i * gap < span.end.x + gap:
		var foot := Vector2(i * gap + gap * 0.5 * chance(i, seed_nr), ground)
		var high := height * (0.7 + 0.6 * chance(i, seed_nr + 1))
		var crown := foot + Vector2(0.0, -high)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-16.0 * size, 0), crown + Vector2(-9.0 * size, 0),
				crown + Vector2(9.0 * size, 0), foot + Vector2(16.0 * size, 0)]), tone)
		var blobs := [[0.0, 0.0, 110.0], [-92.0, 34.0, 84.0], [94.0, 26.0, 88.0], [-40.0, -58.0, 76.0], [52.0, -52.0, 70.0]]
		for blob in blobs:
			draw_circle(crown + Vector2(blob[0], blob[1]) * size, blob[2] * size, tone)
		for blob in [[-46.0, -74.0, 40.0], [44.0, -70.0, 34.0], [-104.0, 14.0, 36.0], [6.0, -22.0, 44.0]]:
			draw_circle(crown + Vector2(blob[0], blob[1]) * size, blob[2] * size, light)
		i += 1
