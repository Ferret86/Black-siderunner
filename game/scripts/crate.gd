class_name Crate
extends CharacterBody2D
## A heavy crate. The heroine pushes it by walking against it; it gets going
## slowly, can be shoved over an edge and falls, and she can stand on it.

const SIZE := 96.0
const PUSH_SPEED := 70.0           # top speed
const PUSH_START := 260.0          # pixels per second² it gets going: it is heavy
const GRAVITY := 2400.0
const COLOR := Color(0.55, 0.42, 0.28)

var start := Vector2.ZERO          # where the level put it; it comes back here on a restart
var may_fall := true               # false: it stops at an edge instead of going over
var speed := 0.0                   # how fast it is being shoved right now
var _fall := 0.0
var _pushed := false


func _ready() -> void:
	add_to_group("crate")
	var shape := RectangleShape2D.new()
	shape.size = Vector2(SIZE, SIZE)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)
	start = position


func reset() -> void:
	position = start
	_fall = 0.0
	speed = 0.0


## Shoves the crate sideways (side -1 or 1). False if something is in the way.
func push(side: float, delta: float) -> bool:
	if not test_move(global_transform, Vector2(0.0, 4.0)):
		return false                   # in the air there is nothing to shove against
	speed = minf(speed + PUSH_START * delta, PUSH_SPEED)
	var step := Vector2(side * speed * delta, 0.0)
	# a crate that must stay up: no push once its leading edge has reached a drop
	var ahead := global_transform.translated(step + Vector2(side * SIZE, 0.0))
	if test_move(global_transform, step) or not (may_fall or test_move(ahead, Vector2(0.0, 6.0))):
		speed = 0.0
		return false
	global_position += step
	_pushed = true
	return true


## She pulls: the crate gets going. Returns the speed she may walk away at;
## follow() then takes it after her.
func haul(delta: float) -> float:
	if not test_move(global_transform, Vector2(0.0, 4.0)):
		return 0.0
	speed = minf(speed + PUSH_START * delta, PUSH_SPEED)
	_pushed = true
	return speed


## Moves the crate after the one who pulls it, by the way she really went.
func follow(by: float, puller: PhysicsBody2D) -> void:
	add_collision_exception_with(puller)
	if not test_move(global_transform, Vector2(by, 0.0)):
		global_position.x += by
	remove_collision_exception_with(puller)


func _physics_process(delta: float) -> void:
	if not _pushed:
		speed = 0.0
	_pushed = false
	_fall = minf(_fall + GRAVITY * delta, 1500.0)
	if move_and_collide(Vector2(0.0, _fall * delta)):
		_fall = 0.0


func _draw() -> void:
	# planks in a frame with a brace, in three tones and a dark contour
	var half := SIZE * 0.5
	var box := Rect2(-half, -half, SIZE, SIZE)
	draw_rect(box, LevelArt.WOOD)
	for i in range(1, 4):
		draw_line(Vector2(-half + SIZE * i / 4.0, -half), Vector2(-half + SIZE * i / 4.0, half), LevelArt.WOOD_DARK, 2.0)
	draw_line(Vector2(-half + 8, half - 8), Vector2(half - 8, -half + 8), LevelArt.LINE, 15.0)
	draw_line(Vector2(-half + 8, half - 8), Vector2(half - 8, -half + 8), LevelArt.WOOD_LIGHT, 10.0)
	for side in [[-half, -half, SIZE, 12.0], [-half, half - 12.0, SIZE, 12.0], [-half, -half, 12.0, SIZE], [half - 12.0, -half, 12.0, SIZE]]:
		var bar := Rect2(side[0], side[1], side[2], side[3])
		draw_rect(bar, LevelArt.WOOD_LIGHT if bar.position.y < 0.0 and bar.size.y < 20.0 else LevelArt.WOOD_DARK.lightened(0.25))
		draw_rect(bar, LevelArt.LINE, false, 2.0)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		draw_circle(corner * (half - 6.0), 2.5, LevelArt.LINE)
	draw_rect(box, LevelArt.LINE, false, 3.0)
