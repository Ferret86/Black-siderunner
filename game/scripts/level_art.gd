class_name LevelArt
extends Node2D
## The look of a level of area 1 (jungle ruin), put together from painted
## pictures in res://art/level/ (made with an image generator in the manner of
## the heroine: clear contours, flat tones, soft painted light).
## Everything here is still: it is drawn once. Five parts, each its own node:
## the sky and two bands of jungle that follow the camera only part of the
## way, ruins and plants standing behind the ground, and the ground itself.

const DIR := "res://art/level/"
const PIXELS := 1.5                                  # picture pixels per pixel of the level
const LINE := Color(0.13, 0.14, 0.16)                # contours
const STONE_DEEP := Color(0.07, 0.11, 0.14)          # far below the surface
const GOLD := Color(0.96, 0.74, 0.28)
const STEP := 24.0                                   # edges are looked at in pieces of this length
const MOSS_HEIGHT := 84.0                            # the strip of moss: its height in the level ...
const MOSS_TOP := 29.0                               # ... and how far below its top the ledge lies
const COLUMNS := ["column_face", "column_tall", "arch", "column_stump"]
const PLANTS := ["plant_fern", "plant_monstera", "plant_bush", "plant_palm", "plant_grass", "plant_flowers"]

enum Part { GROUND, BEHIND, SKY, MID, NEAR }

static var _pictures := {}

var part := Part.GROUND
var blocks: Array[Rect2] = []
var span := Rect2()                                  # what the camera can ever show of this layer


## A picture of the level's look by its file name without the ending.
static func picture(name: String) -> Texture2D:
	if not _pictures.has(name):
		var path := DIR + name + (".jpg" if name == "sky" or name == "stone" else ".png")
		_pictures[name] = load(path)
	return _pictures[name]


## Adds backdrop, scenery and ground to a level. Returns the layers that move
## slower than the camera as [node, share of the camera's way they follow].
static func build(level: Node2D, rects: Array[Rect2]) -> Array:
	var world := Rect2()
	for i in rects.size():
		world = rects[i] if i == 0 else world.merge(rects[i])
	var slow := []
	for entry in [[Part.SKY, 0.04], [Part.MID, 0.3], [Part.NEAR, 0.55]]:
		var layer := LevelArt.new()
		layer.part = entry[0]
		var share: float = entry[1]
		# the stretch of this layer that can come into view, with room for wide screens
		layer.span = Rect2(world.position * share - Vector2(1500, 760), world.size * share + Vector2(3000, 1520))
		layer.z_index = -20 + int(entry[0])
		layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		level.add_child(layer)
		slow.append([layer, share])
	for kind in [Part.BEHIND, Part.GROUND]:
		var node := LevelArt.new()
		node.part = kind
		node.blocks = rects
		node.z_index = -3 if kind == Part.BEHIND else -2
		node.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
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
		Part.SKY: _draw_sky()
		Part.MID: _draw_band("jungle_mid", -430.0, Color(0.2, 0.45, 0.42))
		Part.NEAR: _draw_band("jungle_near", -165.0, Color(0.063, 0.212, 0.196), Color(0.72, 0.82, 0.86))   # held back: she stands in front of it


# ---------------------------------------------------------------- far away
## The painted sky with mountains and the temple, large enough for the whole level.
func _draw_sky() -> void:
	var sky := picture("sky")
	var size := sky.get_size() * maxf(span.size.x / sky.get_width(), span.size.y / sky.get_height())
	draw_texture_rect(sky, Rect2(span.get_center() - size * 0.5, size), false)


## A band of jungle, repeated along the level, solid below.
func _draw_band(name: String, top: float, below: Color, tint := Color.WHITE) -> void:
	var band := picture(name)
	var size := band.get_size()
	draw_texture_rect_region(band, Rect2(span.position.x, top, span.size.x, size.y),
			Rect2(span.position.x, 1.0, span.size.x, size.y - 2.0), tint)
	draw_rect(Rect2(span.position.x, top + size.y - 1.0, span.size.x, maxf(span.end.y - top - size.y, 0.0) + 1.0), below * tint)


# ---------------------------------------------------------------- the ground
func _draw_ground() -> void:
	var stone := picture("stone")
	for rect in blocks:
		if rect.size.y <= 40.0:
			draw_texture_rect(picture("beam"), rect.grow_individual(4.0, 3.0, 4.0, 3.0), false)
			continue
		draw_texture_rect_region(stone, rect, Rect2(rect.position * PIXELS, rect.size * PIXELS))
		if rect.size.x > 200.0:
			# further down the wall sinks into shadow
			var y := rect.position.y + 300.0
			while y < rect.end.y:
				var deep := clampf((y - rect.position.y - 300.0) / 900.0, 0.0, 1.0) * 0.6
				draw_rect(Rect2(rect.position.x, y, rect.size.x, minf(60.0, rect.end.y - y)), Color(STONE_DEEP, deep))
				y += 60.0
	for rect in blocks:
		_edges(rect)


func _inside_other(point: Vector2, own: Rect2) -> bool:
	for rect in blocks:
		if rect != own and rect.has_point(point):
			return true
	return false


## Contours and light where a block borders on air, moss on open tops, vines
## under open undersides.
func _edges(rect: Rect2) -> void:
	var wood := rect.size.y <= 40.0
	var moss := picture("moss")
	var run_from := NAN                                # start of the open stretch of the top being walked along
	var x := rect.position.x
	while x < rect.end.x + STEP:
		var to := minf(x + STEP, rect.end.x)
		var mid := (x + to) * 0.5
		var cell := int(floor(x / STEP))
		var open := x < rect.end.x - 0.5 and not wood and not _inside_other(Vector2(mid, rect.position.y - 2.0), rect)
		if open and is_nan(run_from):
			run_from = x
		elif not open and not is_nan(run_from):
			# one stretch of moss, cut from the long strip where it lies in the level
			draw_texture_rect_region(moss, Rect2(run_from - 3.0, rect.position.y - MOSS_TOP, x - run_from + 6.0, MOSS_HEIGHT),
					Rect2(run_from * PIXELS, 1.0, (x - run_from + 6.0) * PIXELS, moss.get_height() - 2.0))
			run_from = NAN
		if x < rect.end.x - 0.5 and not _inside_other(Vector2(mid, rect.end.y + 2.0), rect):
			if not wood:
				draw_rect(Rect2(x, rect.end.y - 10.0, to - x, 10.0), Color(STONE_DEEP, 0.45))
				draw_line(Vector2(x, rect.end.y), Vector2(to, rect.end.y), LINE, 3.0)
			if chance(cell, 7) < 0.22 and rect.end.y < 350.0:
				var vine := picture("vine_%d" % int(chance(cell, 8) * 4.99))
				draw_texture_rect(vine, Rect2(Vector2(mid - vine.get_width() / PIXELS * 0.5, rect.end.y - 6.0),
						vine.get_size() / PIXELS), false)
		x += STEP
	if wood:
		return
	var y := rect.position.y
	while y < rect.end.y - 0.5:
		var to := minf(y + STEP, rect.end.y)
		var mid := (y + to) * 0.5
		for side: float in [-1.0, 1.0]:
			var edge := rect.position.x if side < 0.0 else rect.end.x
			if not _inside_other(Vector2(edge + side * 2.0, mid), rect):
				# the side that catches the light, the side in shadow
				draw_rect(Rect2(edge - (0.0 if side < 0.0 else 9.0), y, 9.0, to - y),
						Color(1.0, 0.98, 0.85, 0.22) if side < 0.0 else Color(STONE_DEEP, 0.42))
				draw_line(Vector2(edge, y), Vector2(edge, to), LINE, 3.0)
		y = to


# ---------------------------------------------------------------- behind the ground
## Broken columns, an arch and plants standing on the open tops, a little
## paler than the ground so that nothing of it reads as something to stand on.
func _draw_behind() -> void:
	for rect in blocks:
		if rect.size.y <= 40.0 or rect.size.x < 180.0:
			continue
		var x := rect.position.x + 70.0
		while x < rect.end.x - 70.0:
			var cell := int(floor(x / 140.0))
			var pick := chance(cell, 41)
			var foot := Vector2(x + 60.0 * (chance(cell, 42) - 0.5), rect.position.y + 6.0)
			if not _inside_other(foot + Vector2(0, -40), rect) and not _inside_other(foot + Vector2(0, -260), rect):
				var name := ""
				if pick < 0.2:
					name = COLUMNS[int(chance(cell, 43) * 3.99)]
				elif pick < 0.6:
					name = PLANTS[int(chance(cell, 44) * 5.99)]
				if name != "":
					var art := picture(name)
					var size := art.get_size() / PIXELS * (0.85 + 0.3 * chance(cell, 45))
					if chance(cell, 46) < 0.5:
						size.x = -size.x                       # mirrored
					draw_texture_rect(art, Rect2(foot - Vector2(size.x * 0.5, size.y), size), false,
							Color(0.8, 0.88, 0.9) if pick < 0.2 else Color(0.78, 0.88, 0.88))
			x += 140.0
	# a veil of haze over everything behind the ground: she and the things she
	# deals with stand out against it
	var world := Rect2()
	for i in blocks.size():
		world = blocks[i] if i == 0 else world.merge(blocks[i])
	draw_rect(world.grow(3000.0), Color(0.8, 0.93, 0.9, 0.2))
