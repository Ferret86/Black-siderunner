class_name Crate
extends CharacterBody2D
## A heavy crate. The heroine pushes it by walking against it; it falls when the
## ground ends and she can stand on it.

const SIZE := 96.0
const PUSH_SPEED := 110.0          # pixels per second she shoves it along
const GRAVITY := 2400.0
const COLOR := Color(0.55, 0.42, 0.28)

var start := Vector2.ZERO          # where the level put it; it comes back here on a restart
var _fall := 0.0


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


## Shoves the crate sideways (side -1 or 1). False if something is in the way.
func push(side: float, delta: float) -> bool:
	var step := Vector2(side * PUSH_SPEED * delta, 0.0)
	if test_move(global_transform, step):
		return false
	global_position += step
	return true


func _physics_process(delta: float) -> void:
	_fall = minf(_fall + GRAVITY * delta, 1500.0)
	if move_and_collide(Vector2(0.0, _fall * delta)):
		_fall = 0.0


func _draw() -> void:
	var half := SIZE * 0.5
	draw_rect(Rect2(-half, -half, SIZE, SIZE), COLOR)
	draw_rect(Rect2(-half, -half, SIZE, SIZE), COLOR.darkened(0.4), false, 5.0)
	draw_line(Vector2(-half, -half), Vector2(half, half), COLOR.darkened(0.4), 5.0)
	draw_line(Vector2(-half, half), Vector2(half, -half), COLOR.darkened(0.4), 5.0)
