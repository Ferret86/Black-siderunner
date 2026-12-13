class_name Scorpion
extends Node2D
## A big scorpion of the jungle ruin. It walks up and down its stretch of
## ground. When it sees the heroine near, it turns to her, rears up as a
## warning and whips its sting forward. Touching it costs a fall; there is no
## fighting it, she jumps over it.

const SPEED := 62.0                # pixels per second
const SEES_AHEAD := 210.0          # how far it notices her in front ...
const SEES_BEHIND := 110.0         # ... and behind its back
const THREAT_TIME := 0.45          # rearing up: the warning before the sting
const STRIKE_TIME := 0.28
const REST_TIME := 0.7             # after a strike it needs a moment
const BODY := Vector2(92.0, 50.0)  # what hurts of it, standing on the ground
const STING_REACH := 58.0          # how much further forward the strike hurts
const STING_HEIGHT := 84.0
const SCALE := 0.3                 # picture pixels to pixels of the level
const STEP_TIME := 0.17            # seconds per walking picture

enum State { WALK, THREAT, STRIKE, REST }

var from_x := 0.0                  # the stretch it walks
var to_x := 0.0
var facing := 1
var state := State.WALK
var _t := 0.0
var _walked := 0.0
var _start := Vector2.ZERO


func place(foot: Vector2, stretch: float) -> void:
	_start = foot
	from_x = foot.x
	to_x = foot.x + stretch
	reset()


func reset() -> void:
	position = _start + Vector2((to_x - from_x) * 0.5, 0.0)
	facing = -1                    # it comes towards her first
	state = State.WALK
	_t = 0.0
	queue_redraw()


## One tick. her: the middle of the heroine's body.
func work(delta: float, her: Vector2) -> void:
	_t += delta
	var ahead := (her.x - position.x) * facing
	var level_with := her.y > position.y - 150.0 and her.y < position.y + 10.0
	match state:
		State.WALK:
			position.x += facing * SPEED * delta
			_walked += SPEED * delta
			if (facing > 0 and position.x >= to_x) or (facing < 0 and position.x <= from_x):
				position.x = clampf(position.x, from_x, to_x)
				facing = -facing
			if level_with and ahead < 0.0 and ahead > -SEES_BEHIND:
				facing = -facing              # she is right behind it: it turns round
			elif level_with and ahead >= 0.0 and ahead < SEES_AHEAD:
				_enter(State.THREAT)
		State.THREAT:
			if _t >= THREAT_TIME:
				_enter(State.STRIKE)
		State.STRIKE:
			if _t >= STRIKE_TIME:
				_enter(State.REST)
		State.REST:
			if _t >= REST_TIME:
				_enter(State.WALK)
	queue_redraw()


func _enter(next: State) -> void:
	state = next
	_t = 0.0


## Does it hurt a body filling this rectangle?
func hurts(body: Rect2) -> bool:
	var own := Rect2(position.x - BODY.x * 0.5, position.y - BODY.y, BODY.x, BODY.y)
	if own.intersects(body):
		return true
	if state == State.STRIKE and _t > 0.06:
		var sting := Rect2(position.x + (BODY.x * 0.5 if facing > 0 else -BODY.x * 0.5 - STING_REACH),
				position.y - STING_HEIGHT, STING_REACH, STING_HEIGHT - 20.0)
		return sting.intersects(body)
	return false


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 58.0, Color(0.02, 0.08, 0.06, 0.28))
	var name := "scorpion_walk_a"
	var shift := Vector2.ZERO
	match state:
		State.WALK:
			var step := int(_walked / (SPEED * STEP_TIME))
			name = "scorpion_walk_a" if step % 2 == 0 else "scorpion_walk_b"
			shift.y = -1.5 if step % 2 == 0 else 0.0
		State.THREAT:
			name = "scorpion_threat"
			shift.x = -8.0 * minf(_t / 0.15, 1.0)           # it leans back before it strikes
			shift.y = 1.5 * sin(_t * 40.0)                   # and trembles
		State.STRIKE:
			name = "scorpion_strike"
			shift.x = 16.0 * sin(minf(_t / STRIKE_TIME, 1.0) * PI)
		State.REST:
			name = "scorpion_strike" if _t < 0.15 else "scorpion_walk_a"
	var art := LevelArt.picture(name)
	var size := art.get_size() * SCALE
	draw_set_transform(Vector2(shift.x * facing, shift.y), 0.0, Vector2(facing, 1.0))
	draw_texture_rect(art, Rect2(-size.x * 0.5, -size.y + 3.0, size.x, size.y), false)
	draw_set_transform(Vector2.ZERO)
