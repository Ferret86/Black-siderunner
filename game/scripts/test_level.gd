extends Node2D
## Grey-box test course for the movement prototype.
## Order of obstacles: steps -> ledge climb -> slide tunnel -> wall-jump shaft -> grapple chasm.

const SPAWN := Vector2(0, -67)
const KILL_Y := 900.0

# x, y (top), width, height
const BLOCKS: Array[Rect2] = [
	Rect2(-600, 0, 5400, 400),        # ground
	Rect2(-700, -900, 100, 1300),     # left boundary
	Rect2(500, -64, 200, 64),         # steps
	Rect2(700, -128, 200, 128),
	Rect2(1300, -280, 300, 280),      # wall with ledge
	Rect2(2000, -380, 250, 300),      # low tunnel (gap of 80 px)
	Rect2(2330, -700, 70, 560),       # wall-jump shaft, left wall
	Rect2(2600, -700, 200, 700),      # wall-jump shaft, right wall
	Rect2(3900, -560, 600, 560),      # far side of the chasm
	Rect2(4800, -900, 100, 1300),     # right boundary
	Rect2(-370, -600, 140, 30),       # beam the rope hangs from
]
const ANCHORS: Array[Vector2] = [Vector2(3060, -1060), Vector2(3480, -1060)]
const ROPES := [[Vector2(-300, -570), 440.0]]      # top, length

var player: Player
var _hud: Label


func _ready() -> void:
	for rect in BLOCKS:
		var body := StaticBody2D.new()
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		body.position = rect.get_center()
		body.add_child(collider)
		add_child(body)

	for point in ANCHORS:
		var anchor := Node2D.new()
		anchor.position = point
		anchor.add_to_group("grapple_anchor")
		add_child(anchor)

	for entry in ROPES:
		var rope := Rope.new()
		rope.position = entry[0]
		rope.length = entry[1]
		add_child(rope)

	player = Player.new()
	player.position = SPAWN
	add_child(player)

	var layer := CanvasLayer.new()
	_hud = Label.new()
	_hud.position = Vector2(24, 16)
	_hud.add_theme_font_size_override("font_size", 22)
	layer.add_child(_hud)
	add_child(layer)


func _physics_process(_delta: float) -> void:
	if player.global_position.y > KILL_Y or Input.is_action_just_pressed("restart"):
		player.respawn(SPAWN)
	_hud.text = "Bewegen: A/D oder Pfeile   Springen: Leertaste   Rutschen: S im Lauf\n" \
			+ "Kante: gegen die Wand springen, dann W/Leertaste   Wandsprung: Leertaste an der Wand\n" \
			+ "Wurfhaken: E (W/S = Seil kürzen/verlängern, Leertaste = loslassen)   Neustart: R\n" \
			+ "Seil: hineinspringen, W/S = klettern, A/D = Schwung holen, Leertaste = abspringen\n" \
			+ "F1 = erstes Level   Zustand: %s" % player.state_name()


func _draw() -> void:
	for rect in BLOCKS:
		draw_rect(rect, Color(0.24, 0.27, 0.31))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6)), Color(0.45, 0.5, 0.56))
	for point in ANCHORS:
		draw_circle(point, 14, Color(0.9, 0.8, 0.55))
		draw_circle(point, 7, Color(0.24, 0.27, 0.31))
