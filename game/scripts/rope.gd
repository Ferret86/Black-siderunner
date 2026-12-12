class_name Rope
extends Node2D
## A rope hanging from this node's position. It swings like a pendulum; the
## player can hold on to it, climb it and work up a swing.

const GRAVITY := 2400.0
const DAMPING := 0.35              # how fast a swing dies down, per second
const MAX_ANGLE := 1.05            # radians; pushing does nothing beyond this
const TAIL_SPRING := 40.0
const TAIL_DAMP := 5.0
const COLOR := Color(0.9, 0.8, 0.55)

@export var length := 440.0

var angle := 0.0                   # 0 hangs straight down, positive swings towards +x
var ang_vel := 0.0
var last_angle := 0.0
var rider_at := 0.0                # distance of the rider's hands from the top, 0 = nobody on it
var weight_at := 0.0               # distance of the rider's centre of mass from the top
var held_to := 0.0                 # the rope is straight down to here: the rider's feet clamp it
var _push := 0.0
var _tail := 0.0                   # angle of the loose end below the rider
var _tail_vel := 0.0


func _ready() -> void:
	add_to_group("rope")
	z_index = -1                   # behind the figure: her near arm and leg cover it


func direction() -> Vector2:
	return Vector2(sin(angle), cos(angle))


## Point on the rope, in global pixels, this far from the top.
func point_at(distance: float) -> Vector2:
	return global_position + direction() * distance


## The rider throws her weight to one side (-1 or 1). It only helps while the
## rope moves that way or hangs still, so holding a direction builds up a swing.
func push(side: float, strength: float) -> void:
	if side * ang_vel > -0.12 and absf(angle) < MAX_ANGLE:
		_push = side * strength


func _physics_process(delta: float) -> void:
	last_angle = angle
	var arm := weight_at if rider_at > 0.0 else length * 0.6
	ang_vel += (-GRAVITY * sin(angle) + _push * cos(angle)) / arm * delta
	ang_vel -= ang_vel * DAMPING * delta
	angle += ang_vel * delta
	_push = 0.0
	# the loose end trails behind the part that carries the weight
	_tail_vel += ((angle - _tail) * TAIL_SPRING - _tail_vel * TAIL_DAMP) * delta
	_tail += _tail_vel * delta
	queue_redraw()


func _draw() -> void:
	var points := PackedVector2Array([Vector2.ZERO])
	var taut := minf(held_to, length) if rider_at > 0.0 else 0.0
	var at := Vector2.ZERO
	if taut > 0.0:
		at = direction() * taut
		points.append(at)
	var parts := 10
	var rest := length - taut
	for i in parts:
		var along := lerpf(angle, _tail, (i + 1.0) / parts) if taut > 0.0 else lerpf(angle, _tail, 0.5 * (i + 1.0) / parts)
		at += Vector2(sin(along), cos(along)) * rest / parts
		points.append(at)
	draw_polyline(points, COLOR.darkened(0.45), 7.0, true)
	draw_polyline(points, COLOR, 4.0, true)
	draw_circle(at, 6.0, COLOR.darkened(0.2))                # knot at the end
	draw_circle(Vector2.ZERO, 8.0, COLOR.darkened(0.45))
