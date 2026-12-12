class_name LevelBase
extends Node2D
## Builds a level from plain lists and runs it: checkpoints, a goal, falling
## into the depths, a clock. A level script fills the lists in _init().
## The still scenery is drawn by LevelArt; what moves or changes is drawn here.

const BLOCK_COLOR := Color(0.24, 0.27, 0.31)
const EDGE_COLOR := Color(0.45, 0.5, 0.56)
const ROPE_COLOR := Color(0.9, 0.8, 0.55)
const PLATE_WIDTH := 90.0
const DOOR_OPEN_TIME := 0.5
const DOOR_SHUT_TIME := 0.25
const CRUMBLE_HOLD := 0.45                    # seconds a crumbling slab bears her before it drops
const CRUMBLE_BACK := 2.5                     # seconds until it is there again
const MARK_REACH := Vector2(70.0, 150.0)      # how close she must come to a checkpoint or the goal

var title := ""
var spawn := Vector2(0, -67)
var kill_y := 900.0
var blocks: Array[Rect2] = []                 # x, y (top), width, height
var anchors: Array[Vector2] = []              # rings for the grappling hook
var ropes := []                               # [top, length]
var checkpoints: Array[Vector2] = []          # points on the ground
var goal := Vector2.INF                       # point on the ground; INF: no goal
var signs := []                               # [point on the ground, text]
var crates: Array[Vector2] = []               # points on the ground where a crate stands
var crates_kept: Array[int] = []              # indices of crates that stop at an edge instead of falling
var doors: Array[Rect2] = []                  # gates that open while one of their plates is pressed
var plates := []                              # [point on the ground, index of the door it opens]
var spikes: Array[Rect2] = []                 # x, y (tips), width, height; touching them costs a fall
var crumbles: Array[Rect2] = []               # slabs that drop away shortly after she steps on them
var help := ""
var next_level := ""                          # scene that follows once the goal is reached

var player: Player
var reached := -1                             # index of the last checkpoint touched
var finished := false
var falls := 0
var time := 0.0
var _door_bodies: Array[StaticBody2D] = []
var _door_open: Array[float] = []             # 0 shut .. 1 open
var _plate_down: Array[bool] = []
var _crumble_bodies: Array[StaticBody2D] = []
var _crumble_t: Array[float] = []             # 0 whole; counts up from her first step: shaking, then gone
var _hurt := false                            # she was hit and is being thrown; the restart follows
var _slow := []                               # backdrop layers: [node, share of the camera's way]
var _hud: Label
var _banner: Label


func _ready() -> void:
	_slow = LevelArt.build(self, blocks)
	for rect in blocks:
		var body := StaticBody2D.new()
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		body.position = rect.get_center()
		body.add_child(collider)
		add_child(body)

	for point in anchors:
		var anchor := Node2D.new()
		anchor.position = point
		anchor.add_to_group("grapple_anchor")
		add_child(anchor)

	for entry in ropes:
		var rope := Rope.new()
		rope.position = entry[0]
		rope.length = entry[1]
		add_child(rope)

	for rect in doors:
		var body := StaticBody2D.new()
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		body.position = rect.get_center()
		body.add_child(collider)
		add_child(body)
		_door_bodies.append(body)
		_door_open.append(0.0)
	for entry in plates:
		_plate_down.append(false)
	for rect in crumbles:
		var body := StaticBody2D.new()
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		body.position = rect.get_center()
		body.add_child(collider)
		add_child(body)
		_crumble_bodies.append(body)
		_crumble_t.append(0.0)
	for i in crates.size():
		var point := crates[i]
		var crate := Crate.new()
		crate.may_fall = not crates_kept.has(i)
		crate.position = point + Vector2(0.0, -Crate.SIZE * 0.5)
		add_child(crate)

	for entry in signs:
		var text := Label.new()
		text.text = entry[1]
		text.add_theme_font_size_override("font_size", 20)
		text.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
		text.add_theme_color_override("font_outline_color", LevelArt.LINE)
		text.add_theme_constant_override("outline_size", 8)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.size = Vector2(420, 60)
		text.position = entry[0] + Vector2(-210, -300)
		add_child(text)

	player = Player.new()
	player.position = spawn
	add_child(player)

	var layer := CanvasLayer.new()
	_hud = Label.new()
	_hud.position = Vector2(24, 16)
	_hud.add_theme_font_size_override("font_size", 22)
	_hud.add_theme_color_override("font_outline_color", LevelArt.LINE)
	_hud.add_theme_constant_override("outline_size", 8)
	layer.add_child(_hud)
	_banner = Label.new()
	_banner.add_theme_font_size_override("font_size", 54)
	_banner.add_theme_color_override("font_outline_color", LevelArt.LINE)
	_banner.add_theme_constant_override("outline_size", 14)
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.position = Vector2(-400, 180)
	_banner.size = Vector2(800, 160)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_banner)
	add_child(layer)


## The far layers follow the camera only part of the way.
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		var centre := cam.get_screen_center_position()
		for entry in _slow:
			(entry[0] as Node2D).position = centre * (1.0 - float(entry[1]))


## Where she starts again: the last checkpoint, or the start of the level.
func restart_point() -> Vector2:
	return (checkpoints[reached] + Vector2(0, -67)) if reached >= 0 else spawn


func _physics_process(delta: float) -> void:
	if not finished:
		time += delta
	var at := player.global_position
	if at.y > kill_y:
		if not _hurt:
			falls += 1
		_restart()
	elif _hurt:
		if player.hurt <= 0.0:
			_restart()
	elif _on_spikes(at):
		falls += 1
		_hurt = true
		player.hit(_spikes_at(at))
	elif Input.is_action_just_pressed("restart"):
		_restart()
	for crate: Crate in get_tree().get_nodes_in_group("crate"):
		if crate.global_position.y > kill_y:
			crate.reset()              # lost in the depths: it is back where it stood
	_work_doors(delta)
	_work_crumbles(delta)
	for i in checkpoints.size():
		if i > reached and _near(at, checkpoints[i]):
			reached = i
			queue_redraw()
	if not finished and goal != Vector2.INF and _near(at, goal):
		finished = true
		_banner.text = "Geschafft!\nZeit %s   Stürze %d" % [_clock(), falls] + ("\nEnter: weiter" if next_level != "" else "")
	if finished and next_level != "" and Input.is_action_just_pressed("confirm"):
		get_tree().change_scene_to_file(next_level)
		return
	_hud.text = "%s   Zeit %s   Stürze %d   Kontrollpunkt %d/%d\n%s" % [title, _clock(), falls,
			reached + 1, checkpoints.size(), help]


func _restart() -> void:
	_hurt = false
	player.respawn(restart_point())
	for i in crumbles.size():
		_crumble_t[i] = 0.0
		_crumble_bodies[i].process_mode = Node.PROCESS_MODE_INHERIT
	queue_redraw()
	for crate: Crate in get_tree().get_nodes_in_group("crate"):
		crate.reset()


## Is the crumbling slab with this index there (whole or still shaking)?
func crumble_there(index: int) -> bool:
	return _crumble_t[index] < CRUMBLE_HOLD


## A slab starts to shake when she steps on it, drops away a moment later and
## is back after a while - but not while she is in its place.
func _work_crumbles(delta: float) -> void:
	var feet := player.global_position + Vector2(0.0, Player.SIZE.y * 0.5)
	for i in crumbles.size():
		var rect := crumbles[i]
		if _crumble_t[i] == 0.0:
			if player.is_on_floor() and absf(feet.y - rect.position.y) < 6.0 \
					and feet.x + Player.SIZE.x * 0.5 > rect.position.x and feet.x - Player.SIZE.x * 0.5 < rect.end.x:
				_crumble_t[i] = 0.001
			continue
		_crumble_t[i] += delta
		if _crumble_t[i] >= CRUMBLE_HOLD:
			_crumble_bodies[i].process_mode = Node.PROCESS_MODE_DISABLED
		if _crumble_t[i] >= CRUMBLE_HOLD + CRUMBLE_BACK \
				and not Rect2(player.global_position - Player.SIZE * 0.5, Player.SIZE).grow(4.0).intersects(rect):
			_crumble_t[i] = 0.0
			_crumble_bodies[i].process_mode = Node.PROCESS_MODE_INHERIT
		queue_redraw()


## Is the plate with this index pressed down right now?
func plate_down(index: int) -> bool:
	return _plate_down[index]


func door_open(index: int) -> float:
	return _door_open[index]


## A plate is down while she or a crate stands on it; a door is open while one
## of its plates is down. It closes quickly, but never onto her.
func _work_doors(delta: float) -> void:
	var wanted: Array[bool] = []
	wanted.resize(doors.size())
	wanted.fill(false)
	for i in plates.size():
		var plate: Vector2 = plates[i][0]
		var down := player.is_on_floor() and _on_plate(player.global_position + Vector2(0.0, Player.SIZE.y * 0.5), 22.0, plate)
		for crate: Crate in get_tree().get_nodes_in_group("crate"):
			down = down or _on_plate(crate.global_position + Vector2(0.0, Crate.SIZE * 0.5), Crate.SIZE * 0.5, plate)
		if down != _plate_down[i]:
			_plate_down[i] = down
			queue_redraw()
		if down:
			wanted[plates[i][1]] = true
	for i in doors.size():
		var rect := doors[i]
		var under := absf(player.global_position.x - rect.get_center().x) < rect.size.x * 0.5 + Player.SIZE.x * 0.5 + 4.0
		var to := 1.0 if wanted[i] or (under and _door_open[i] > 0.5) else 0.0
		var before := _door_open[i]
		_door_open[i] = move_toward(before, to, delta / (DOOR_OPEN_TIME if to > before else DOOR_SHUT_TIME))
		if _door_open[i] != before:
			_door_bodies[i].position = rect.get_center() + Vector2(0.0, -rect.size.y * _door_open[i])
			queue_redraw()


func _on_plate(feet: Vector2, half_width: float, plate: Vector2) -> bool:
	return absf(feet.y - plate.y) < 14.0 and feet.x + half_width > plate.x - PLATE_WIDTH * 0.5 \
			and feet.x - half_width < plate.x + PLATE_WIDTH * 0.5


## Does her body reach into a bed of spikes? The tips' outermost pixels forgive.
func _on_spikes(at: Vector2) -> bool:
	var body := Rect2(at - Player.SIZE * 0.5, Player.SIZE).grow(-6.0)
	for rect in spikes:
		if body.intersects(rect.grow_individual(-4.0, -6.0, -4.0, 0.0)):
			return true
	return false


## The middle of the bed of spikes nearest to her.
func _spikes_at(at: Vector2) -> float:
	var best := at.x
	var far := INF
	for rect in spikes:
		if absf(rect.get_center().x - at.x) < far:
			far = absf(rect.get_center().x - at.x)
			best = rect.get_center().x
	return best


func _near(at: Vector2, mark: Vector2) -> bool:
	return absf(at.x - mark.x) < MARK_REACH.x and at.y < mark.y and at.y > mark.y - MARK_REACH.y


func _clock() -> String:
	return "%d:%04.1f" % [int(time / 60.0), fmod(time, 60.0)]


func _draw() -> void:
	var line := LevelArt.LINE
	for rect in spikes:
		# bone-white thorns of stone
		var count := maxi(int(rect.size.x / 20.0), 1)
		var wide := rect.size.x / count
		for i in count:
			var left := rect.position.x + wide * i
			var tip := Vector2(left + wide * 0.5, rect.position.y)
			draw_colored_polygon(PackedVector2Array([Vector2(left, rect.end.y), tip, Vector2(left + wide, rect.end.y)]),
					Color(0.93, 0.9, 0.82))
			draw_colored_polygon(PackedVector2Array([Vector2(left + wide * 0.5, rect.end.y), tip, Vector2(left + wide, rect.end.y)]),
					Color(0.66, 0.64, 0.62))
			draw_polyline(PackedVector2Array([Vector2(left, rect.end.y), tip, Vector2(left + wide, rect.end.y)]), line, 2.5)
	for i in crumbles.size():
		# a cracked slab: it shakes under her, then drops and fades
		var rect := crumbles[i]
		var t := _crumble_t[i]
		var off := Vector2.ZERO
		var alpha := 1.0
		if t > 0.0 and t < CRUMBLE_HOLD:
			off = Vector2(sin(t * 90.0) * 2.0, cos(t * 70.0) * 1.5)
		elif t >= CRUMBLE_HOLD:
			var gone := t - CRUMBLE_HOLD
			off = Vector2(0.0, 1200.0 * gone * gone)
			alpha = clampf(1.0 - gone * 2.5, 0.0, 1.0)
			if alpha <= 0.0:
				continue
		var slab := Rect2(rect.position + off, rect.size)
		draw_rect(slab, Color(0.72, 0.64, 0.5, alpha))
		draw_rect(Rect2(slab.position, Vector2(slab.size.x, 7)), Color(0.86, 0.79, 0.62, alpha))
		draw_rect(Rect2(slab.position.x, slab.end.y - 8.0, slab.size.x, 8.0), Color(0.52, 0.45, 0.37, alpha))
		for k in 3:
			var x := slab.position.x + slab.size.x * (0.25 + 0.25 * k)
			draw_polyline(PackedVector2Array([Vector2(x, slab.position.y), Vector2(x - 7, slab.position.y + slab.size.y * 0.45),
					Vector2(x + 5, slab.end.y)]), Color(line, alpha), 2.5)
		draw_rect(slab, Color(line, alpha), false, 3.0)
	for point in anchors:
		# a brass ring on a stone bracket
		draw_rect(Rect2(point + Vector2(-9, -34), Vector2(18, 24)), LevelArt.STONE_DARK)
		draw_rect(Rect2(point + Vector2(-9, -34), Vector2(18, 24)), line, false, 2.5)
		draw_arc(point, 13.0, 0.0, TAU, 28, line, 9.0)
		draw_arc(point, 13.0, 0.0, TAU, 28, LevelArt.GOLD, 5.0)
		draw_arc(point, 13.0, PI * 1.1, PI * 1.6, 8, Color(1.0, 0.93, 0.66), 2.5)
	for i in doors.size():
		# a stone gate with a golden sign
		var rect := Rect2(doors[i].position + Vector2(0.0, -doors[i].size.y * _door_open[i]), doors[i].size)
		draw_rect(rect, LevelArt.STONE_DARK)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * 0.35, rect.size.y)), LevelArt.STONE)
		var y := rect.position.y + 60.0
		while y < rect.end.y - 10.0:
			draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), LevelArt.MORTAR, 2.0)
			y += 60.0
		draw_circle(rect.get_center(), 11.0, line)
		draw_circle(rect.get_center(), 8.0, LevelArt.GOLD)
		draw_rect(rect, line, false, 3.0)
	for i in plates.size():
		# a stone slab that stands proud of the floor and sinks under a weight
		var plate: Vector2 = plates[i][0]
		var high := 4.0 if _plate_down[i] else 12.0
		var slab := Rect2(plate.x - PLATE_WIDTH * 0.5, plate.y - high, PLATE_WIDTH, high + 2.0)
		draw_rect(slab, LevelArt.GOLD if _plate_down[i] else Color(0.8, 0.74, 0.6))
		draw_rect(Rect2(slab.position, Vector2(slab.size.x, 3.0)), Color(1.0, 0.93, 0.66) if _plate_down[i] else Color(0.93, 0.88, 0.74))
		draw_rect(slab, line, false, 2.5)
	for i in checkpoints.size():
		# a pole with a pennant; it lights up once she has passed it
		var foot := checkpoints[i]
		var lit := i <= reached
		draw_line(foot, foot + Vector2(0, -124), line, 9.0)
		draw_line(foot, foot + Vector2(0, -122), LevelArt.WOOD, 5.0)
		var cloth := PackedVector2Array([foot + Vector2(4, -120), foot + Vector2(60, -102), foot + Vector2(4, -84)])
		draw_colored_polygon(cloth, Color(0.93, 0.3, 0.27) if lit else Color(0.62, 0.62, 0.58))
		draw_colored_polygon(PackedVector2Array([foot + Vector2(4, -98), foot + Vector2(60, -102), foot + Vector2(4, -84)]),
				Color(0.72, 0.2, 0.22) if lit else Color(0.48, 0.49, 0.47))
		cloth.append(cloth[0])
		draw_polyline(cloth, line, 2.5)
		draw_circle(foot + Vector2(0, -126), 6.0, line)
		draw_circle(foot + Vector2(0, -126), 4.0, LevelArt.GOLD)
	if goal != Vector2.INF:
		# the gate of the ruin: two pillars, a lintel, light behind
		draw_rect(Rect2(goal + Vector2(-56, -216), Vector2(112, 216)), Color(1.0, 0.9, 0.55, 0.55))
		draw_rect(Rect2(goal + Vector2(-30, -216), Vector2(60, 216)), Color(1.0, 0.97, 0.8, 0.6))
		for side in [-1.0, 1.0]:
			var pillar := Rect2(goal + Vector2(side * 70.0 - 14.0, -220.0), Vector2(28, 220))
			draw_rect(pillar, LevelArt.STONE)
			draw_rect(Rect2(pillar.position + Vector2(18, 0), Vector2(10, 220)), LevelArt.STONE_DARK)
			draw_rect(pillar, line, false, 3.0)
		var lintel := Rect2(goal + Vector2(-100, -250), Vector2(200, 34))
		draw_rect(lintel, LevelArt.STONE_LIGHT)
		draw_rect(Rect2(lintel.position + Vector2(0, 22), Vector2(200, 12)), LevelArt.STONE_DARK)
		draw_rect(lintel, line, false, 3.0)
		draw_circle(goal + Vector2(0, -233), 9.0, line)
		draw_circle(goal + Vector2(0, -233), 6.0, LevelArt.GOLD)
