class_name Player
extends CharacterBody2D
## Movement prototype for the heroine: run, jump, ledge grab, wall jump, slide, grapple swing.
## Drawn as a grey box until the real character rig exists.

enum State { GROUND, AIR, LEDGE, CLIMB, SLIDE, SWING, STEP, ROPE }

# Abilities can be switched off so levels can unlock them one by one.
@export var can_wall_jump := true
@export var can_slide := true
@export var can_grapple := true

const SIZE := Vector2(44, 132)
const SLIDE_SIZE := Vector2(44, 60)

const MAX_SPEED := 420.0
const ACCEL := 3000.0
const DECEL := 3600.0
const AIR_ACCEL := 2000.0
const AIR_DECEL := 900.0
const AIR_DRAG := 250.0             # slow loss of extra speed from swings and slides
const JUMP_VELOCITY := -900.0
const GRAVITY := 2400.0
const FALL_GRAVITY := 3200.0
const MAX_FALL := 1500.0
const JUMP_CUT := 0.45
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12

const WALL_SLIDE_SPEED := 220.0
const WALL_JUMP := Vector2(520, -820)
const WALL_JUMP_LOCK := 0.15
const WALL_COYOTE_TIME := 0.12

const CLIMB_TIME := 2.4
# Running up a low step in one big stride. The step clip (tools/make_climb.gd) is
# built for exactly this path, so these numbers must match the ones there.
const STEP_MAX := 80.0             # highest step she takes in stride
const STEP_MIN := 10.0
const STEP_TRIGGER := 64.0         # gap to the step at which the stride starts
const STEP_ADVANCE := 112.0        # pixels covered while she heaves herself up
const STEP_BRAKE := 0.82           # share of her speed she loses as she sets the foot on the step
const STEP_BRAKE_END := 0.35       # share of the move after which she is at her slowest
const STEP_REGAIN := 0.3           # share of her speed she wins back once she is up
const STEP_REGAIN_START := 0.75
const STEP_SLOWEST := 300.0        # a stride from a slow approach is still done at this speed
const STEP_CLIP_TIME := 0.74
const REGRAB_BLOCK := 0.30
const HAND_HEIGHT := 62.0          # hands above the body centre while hanging

const SLIDE_MIN_SPEED := 200.0
const SLIDE_BOOST := 560.0
const SLIDE_FRICTION := 700.0
const SLIDE_CRAWL := 220.0
const SLIDE_MIN_TIME := 0.25
const SLIDE_MAX_TIME := 0.9

const GRAPPLE_RANGE := 540.0
const ROPE_MIN := 140.0
const ROPE_REEL := 260.0
const SWING_PUMP := 700.0
const SWING_RELEASE_BOOST := 260.0

# Hanging ropes (scripts/rope.gd). The climbing clip (tools/make_climb.gd) covers
# ROPE_STRIDE per cycle, so that gripping hands and feet do not slide on the rope.
const ROPE_GRAB_REACH := 26.0      # how close the hands must come to the rope to catch it
const ROPE_TOP := 60.0             # closest the hands get to the top
const ROPE_FOOT_ROOM := 140.0      # rope that must stay below the hands for the feet
const ROPE_FEET := 128.0           # from her hands down to below her feet
const ROPE_STRIDE := 62.0 * 150.0 / 170.0
const ROPE_CLIMB_UP := 78.0        # pixels per second
const ROPE_CLIMB_DOWN := 125.0
const ROPE_REST := [0.06, 0.56]    # points in the cycle where both hands grip
const ROPE_PUSH := 380.0           # sideways pull she adds when working up a swing
const ROPE_JUMP := Vector2(140.0, -520.0)
const ROPE_REGRAB_BLOCK := 0.45

const PUSH_BRACE := 70.0            # pixels before a crate at which she starts to brace against it
const HURT_TIME := 1.0             # how long a hit throws her before she starts again
const HURT_THROW := Vector2(220.0, -720.0)
const HURT_FLIGHT := 0.46          # seconds the tumbling clip takes: about her time in the air

static var show_box := false         # draw the collision box in the colour of her state (for testing)
var state: State = State.AIR
var facing := 1

var _coyote := 0.0
var _buffer := 0.0
var _control_lock := 0.0
var _regrab_block := 0.0
var _wall_coyote := 0.0
var _wall_side := 0.0
var _can_cut_jump := false          # only normal jumps get shorter when the key is released
var _slide_time := 0.0
var _climb_t := 0.0
var _climb_from := Vector2.ZERO
var _climb_to := Vector2.ZERO
var _step_t := 0.0
var _step_time := STEP_CLIP_TIME
var _step_from := Vector2.ZERO
var _step_rise := 0.0
var _step_speed := 0.0
var _anchor: Node2D
const CAM_OFFSET := Vector2(0, -120)
var _cam: Camera2D
var _cam_hold := Vector2.ZERO        # where the view stays while a hit throws her
var hurt := 0.0                      # seconds left of being thrown by a hit; she cannot act
var _held: Crate                     # the crate she has hold of (grab key)
var _thrown_at: Node2D             # the anchor the hook is flying to
var _rope_len := 0.0
var _swing_airborne := false
var _last_anchor: Node2D
var _last_anchor_block := 0.0
var _rope: Rope
var _rope_at := 0.0                # distance of her hands from the top of the rope
var _rope_phase := 0.06            # where the climbing cycle stands, 0..1
var _rope_rate := 0.0              # cycles per second right now
var _rope_way := 1.0               # 1 climbing up, -1 down
var _rope_block := 0.0

var _shape := RectangleShape2D.new()
var _collider := CollisionShape2D.new()
var _view: HeroineView
var _line: GrappleLine


func _ready() -> void:
	_shape.size = SIZE
	_collider.shape = _shape
	add_child(_collider)
	floor_snap_length = 8.0

	_view = HeroineView.new()
	add_child(_view)
	_view.set_feet_offset(SIZE.y * 0.5)
	_line = GrappleLine.new()
	add_child(_line)

	_cam = Camera2D.new()
	_cam.position = CAM_OFFSET
	_cam.position_smoothing_enabled = true
	_cam.position_smoothing_speed = 7.0
	add_child(_cam)
	_cam.make_current()


func state_name() -> String:
	return State.keys()[state]


## Something hurt her: she is thrown away from it and cannot act for a moment.
func hit(from_x: float) -> void:
	respawn(global_position)
	hurt = HURT_TIME
	_cam_hold = global_position + CAM_OFFSET
	var away := signf(global_position.x - from_x)
	if away != 0.0:
		facing = -int(away)          # she is thrown backwards and lands on her back
	velocity = Vector2((away if away != 0.0 else -float(facing)) * HURT_THROW.x, HURT_THROW.y)


func respawn(at: Vector2) -> void:
	_set_crouched(false)
	hurt = 0.0
	if _view:
		_view.reset_pose()
	global_position = at
	velocity = Vector2.ZERO
	_anchor = null
	_thrown_at = null
	_held = null
	_last_anchor = null
	_leave_rope()
	_wall_coyote = 0.0
	_buffer = 0.0
	state = State.AIR


func _physics_process(delta: float) -> void:
	_coyote = maxf(_coyote - delta, 0.0)
	_buffer = maxf(_buffer - delta, 0.0)
	_control_lock = maxf(_control_lock - delta, 0.0)
	_regrab_block = maxf(_regrab_block - delta, 0.0)
	_wall_coyote = maxf(_wall_coyote - delta, 0.0)
	_last_anchor_block = maxf(_last_anchor_block - delta, 0.0)
	_rope_block = maxf(_rope_block - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		_buffer = JUMP_BUFFER
	_follow_throw()
	var dir := signf(Input.get_axis("move_left", "move_right"))
	if hurt > 0.0:
		hurt = maxf(hurt - delta, 0.0)
		_buffer = 0.0
		_held = null
		state = State.AIR
		velocity.x = move_toward(velocity.x, 0.0, (1400.0 if is_on_floor() else 200.0) * delta)
		velocity.y = minf(velocity.y + FALL_GRAVITY * delta, MAX_FALL)
		move_and_slide()
	else: match state:
		State.GROUND: _ground(delta, dir)
		State.AIR: _air(delta, dir)
		State.LEDGE: _ledge()
		State.CLIMB: _climb(delta)
		State.STEP: _step(delta)
		State.SLIDE: _slide(delta)
		State.SWING: _swing(delta, dir)
		State.ROPE: _on_rope(delta, dir)
	_show_ledge()
	# with the rope hooked but still standing on a platform she walks on and
	# holds the rope in one hand
	var hooked := state == State.SWING and is_instance_valid(_anchor)
	var on_rope := hooked and not is_on_floor()
	var hook_at: Node2D = _anchor if hooked else _thrown_at      # null: no rope out
	if state == State.ROPE and is_instance_valid(_rope):
		_view.set_rope_climb(_rope.angle, _rope_phase, _rope_rate)
	else:
		_view.set_rope(on_rope, hook_at.global_position if hook_at else Vector2.ZERO, velocity, facing, hook_at != null)
	var pulled: Crate = _held if state == State.GROUND and is_on_floor() and _held != _crate_ahead() else null
	if pulled:
		var grip := pulled.global_position + Vector2(-facing * Crate.SIZE * 0.5, 0.0)
		grip.y = pulled.global_position.y - Crate.SIZE * 0.5 + 6.0       # she grips its upper edge
		_view.set_pull(true, grip, facing)
	else:
		_view.set_pull(false)
	var crate := _crate_ahead()
	if crate == null and state == State.GROUND and is_on_floor() and velocity.x * facing > 100.0:
		crate = _crate_in_front(PUSH_BRACE)      # running up to one she braces before she is there
	if crate:
		var at := crate.global_position + Vector2(-facing * Crate.SIZE * 0.5, 0.0)
		at.y = maxf(crate.global_position.y - Crate.SIZE * 0.5 + 16.0, global_position.y + SIZE.y * 0.5 - 92.0)
		_view.set_push(true, at, facing)
	else:
		_view.set_push(false)
	_view.set_motion(velocity, is_on_floor() and (state == State.GROUND or state == State.SWING), delta)
	# a hit shows: she flashes red while she is thrown
	_view.modulate = Color(1.0, 0.45, 0.4) if hurt > 0.0 and fmod(hurt, 0.16) > 0.08 else Color.WHITE
	# the view does not follow the throw: the picture stays calm while she tumbles
	_cam.global_position = _cam_hold if hurt > 0.0 else global_position + CAM_OFFSET
	_view.update_view(_anim_name(), facing, delta,
			HURT_FLIGHT if hurt > 0.0 else (_step_time if state == State.STEP else CLIMB_TIME))
	if hook_at:
		_line.hold(hook_at.global_position, _view.rope_grip(), (_rope_len + HeroineView.HOOK_HANDS.y) if hooked else 0.0)
	else:
		_line.let_go()
	queue_redraw()


# ---------------------------------------------------------------- states
func _ground(delta: float, dir: float) -> void:
	# holding a crate (grab key) she keeps facing it: walking away pulls it along
	_held = _crate_in_front() if Input.is_action_pressed("grab") and is_on_floor() else null
	if dir != 0.0 and _held == null:
		facing = int(dir)
	var rate := ACCEL if dir != 0.0 else DECEL
	velocity.x = move_toward(velocity.x, dir * MAX_SPEED, rate * delta)
	velocity.y += GRAVITY * delta
	if _held and dir * facing <= 0.0:
		var before := global_position.x
		velocity.x = dir * _held.haul(delta) if dir != 0.0 else 0.0
		if _buffer > 0.0:
			_jump()
		move_and_slide()
		_held.follow(global_position.x - before, self)
		if not is_on_floor():
			state = State.AIR
			_coyote = COYOTE_TIME
		return

	if _buffer > 0.0:
		_jump()
	elif can_slide and Input.is_action_just_pressed("move_down") and absf(velocity.x) > SLIDE_MIN_SPEED:
		_start_slide()
		return
	elif Input.is_action_just_pressed("grapple") and _try_grapple():
		return
	elif Input.is_action_pressed("move_up") and _try_rope():
		return

	if dir != 0.0 and _try_step(dir):
		return
	# walking against a crate shoves it along: both move at the crate's pace in the same tick
	var crate := _crate_ahead()
	if crate and dir != 0.0:
		velocity.x = dir * crate.speed if crate.push(dir, delta) else 0.0
	move_and_slide()
	if state == State.GROUND and not is_on_floor():
		state = State.AIR
		_coyote = COYOTE_TIME


## The crate she is leaning against: right in front of her on the same floor,
## while she walks towards it.
func _crate_ahead() -> Crate:
	if state != State.GROUND or not is_on_floor() or Input.get_axis("move_left", "move_right") * facing <= 0.0:
		return null
	return _crate_in_front()


## The crate right in front of her on the same floor.
func _crate_in_front(further := 0.0) -> Crate:
	for node in get_tree().get_nodes_in_group("crate"):
		var crate := node as Crate
		var off := crate.global_position - global_position
		if off.x * facing > 0.0 and absf(off.x) < (SIZE.x + Crate.SIZE) * 0.5 + 8.0 + further \
				and absf(off.y) < (SIZE.y + Crate.SIZE) * 0.5 - 8.0:
			return crate
	return null


## Starts the stride up a low step when one is right ahead.
## Her speed during the move as a share of the speed she came in with.
static func step_pace(u: float) -> float:
	return 1.0 - STEP_BRAKE * smoothstep(0.0, STEP_BRAKE_END, u) \
			+ STEP_REGAIN * smoothstep(STEP_REGAIN_START, 1.0, u)


## Area under smoothstep(from, to, x) for x up to u.
static func _eased_area(from: float, to: float, u: float) -> float:
	var t := clampf((u - from) / (to - from), 0.0, 1.0)
	return (to - from) * (t * t * t - t * t * t * t * 0.5) + maxf(u - to, 0.0)


static func _step_distance(u: float) -> float:
	return u - STEP_BRAKE * _eased_area(0.0, STEP_BRAKE_END, u) \
			+ STEP_REGAIN * _eased_area(STEP_REGAIN_START, 1.0, u)


## Share of the move's distance covered after the share [param u] of its time.
static func step_progress(u: float) -> float:
	return _step_distance(u) / _step_distance(1.0)


func _try_step(dir: float) -> bool:
	var feet := global_position.y + SIZE.y * 0.5
	var front := global_position + Vector2(dir * SIZE.x * 0.5, SIZE.y * 0.5 - 6.0)
	var wall := _ray(front, front + Vector2(dir * STEP_TRIGGER, 0.0))
	if wall.is_empty():
		return false
	var above := Vector2(wall.position.x + dir * 8.0, feet - STEP_MAX - 6.0)
	if not _ray(Vector2(front.x, above.y), above).is_empty():
		return false                             # a wall, not a step
	var top := _ray(above, Vector2(above.x, feet))
	if top.is_empty():
		return false
	var rise: float = feet - top.position.y
	if rise < STEP_MIN or rise > STEP_MAX:
		return false
	var end := global_position + Vector2(dir * STEP_ADVANCE, -rise - 1.0)
	if not _is_free(end, SIZE - Vector2(4, 4)) \
			or not _is_free(global_position + Vector2(0.0, -rise - 1.0), SIZE - Vector2(4, 4)):
		return false
	facing = int(dir)
	_step_from = global_position
	_step_rise = rise + 1.0
	_step_speed = maxf(absf(velocity.x), STEP_SLOWEST)
	_step_time = STEP_ADVANCE / (_step_speed * _step_distance(1.0))
	_step_t = 0.0
	state = State.STEP
	return true


func _step(delta: float) -> void:
	_step_t = minf(_step_t + delta / _step_time, 1.0)
	global_position = _step_from + Vector2(facing * STEP_ADVANCE * step_progress(_step_t),
			-_step_rise * smoothstep(0.4, 0.9, _step_t))
	velocity = Vector2(facing * _step_speed * step_pace(_step_t), 0.0)
	if _step_t >= 1.0:
		state = State.GROUND


func _air(delta: float, dir: float) -> void:
	if _control_lock <= 0.0:
		if dir != 0.0:
			facing = int(dir)
		var rate := AIR_ACCEL if dir != 0.0 else AIR_DECEL
		if dir != 0.0 and dir == signf(velocity.x) and absf(velocity.x) > MAX_SPEED:
			rate = AIR_DRAG                      # keep momentum when steering along with it
		velocity.x = move_toward(velocity.x, dir * MAX_SPEED, rate * delta)

	var gravity := GRAVITY if velocity.y < 0.0 else FALL_GRAVITY
	velocity.y = minf(velocity.y + gravity * delta, MAX_FALL)
	if _can_cut_jump and Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT
		_can_cut_jump = false

	if _buffer > 0.0 and _coyote > 0.0:
		_jump()
	else:
		if is_on_wall_only():
			_wall_side = signf(get_wall_normal().x)
			_wall_coyote = WALL_COYOTE_TIME
			if dir != 0.0 and dir == -_wall_side:
				velocity.y = minf(velocity.y, WALL_SLIDE_SPEED)
		# the wall still counts for a moment after leaving it, so "away + jump" works reliably
		if can_wall_jump and _buffer > 0.0 and _wall_coyote > 0.0:
			velocity = Vector2(_wall_side * WALL_JUMP.x, WALL_JUMP.y)
			_can_cut_jump = false
			facing = int(_wall_side)
			_control_lock = WALL_JUMP_LOCK
			_buffer = 0.0
			_wall_coyote = 0.0

	if Input.is_action_just_pressed("grapple") and _try_grapple():
		return
	if _try_rope():
		return

	move_and_slide()
	if is_on_floor():
		_wall_coyote = 0.0
		state = State.GROUND
	elif velocity.y >= 0.0 and _regrab_block <= 0.0:
		_try_ledge_grab()


func _ledge() -> void:
	velocity = Vector2.ZERO
	if Input.is_action_just_pressed("move_up") or _buffer > 0.0:
		_buffer = 0.0
		_start_climb()
	elif Input.is_action_just_pressed("move_down"):
		_regrab_block = REGRAB_BLOCK
		state = State.AIR


func _climb(delta: float) -> void:
	_climb_t = minf(_climb_t + delta / CLIMB_TIME, 1.0)
	var t := smoothstep(0.0, 1.0, _climb_t)
	# first pull up, then step onto the ledge
	var up := clampf(t / 0.6, 0.0, 1.0)
	var across := clampf((t - 0.5) / 0.5, 0.0, 1.0)
	global_position = Vector2(lerpf(_climb_from.x, _climb_to.x, across),
			lerpf(_climb_from.y, _climb_to.y, up))
	if _climb_t >= 1.0:
		velocity = Vector2.ZERO
		state = State.GROUND


func _slide(delta: float) -> void:
	_slide_time += delta
	velocity.x = move_toward(velocity.x, 0.0, SLIDE_FRICTION * delta)
	velocity.y += GRAVITY * delta
	var room := _can_stand()
	if not room and absf(velocity.x) < SLIDE_CRAWL:
		velocity.x = facing * SLIDE_CRAWL      # keep moving until there is room to stand

	if _buffer > 0.0 and room and is_on_floor():
		_set_crouched(false)
		_jump()
	move_and_slide()

	var done := _slide_time > SLIDE_MAX_TIME or absf(velocity.x) < SLIDE_CRAWL * 0.6 \
			or (_slide_time > SLIDE_MIN_TIME and not Input.is_action_pressed("move_down"))
	if state == State.SLIDE and room and (done or not is_on_floor()):
		_set_crouched(false)
		state = State.GROUND if is_on_floor() else State.AIR


func _swing(delta: float, dir: float) -> void:
	if not is_instance_valid(_anchor):
		state = State.AIR
		return
	var pivot := _anchor.global_position
	var reel := Input.get_axis("move_up", "move_down")
	_rope_len = clampf(_rope_len + reel * ROPE_REEL * delta, ROPE_MIN, GRAPPLE_RANGE)

	var rope := global_position - pivot
	var tangent := Vector2(-rope.y, rope.x).normalized()
	if tangent.x < 0.0:
		tangent = -tangent
	if dir != 0.0:
		facing = int(dir)
	velocity += tangent * dir * SWING_PUMP * delta
	velocity.y += GRAVITY * delta

	# keep the player on the rope: correct the step so it ends inside the rope length
	var next := global_position + velocity * delta
	if (next - pivot).length() > _rope_len:
		next = pivot + (next - pivot).normalized() * _rope_len
		velocity = (next - global_position) / delta
	move_and_slide()

	if _buffer > 0.0 or Input.is_action_just_pressed("grapple"):
		if _buffer > 0.0:
			velocity.y -= SWING_RELEASE_BOOST
		_buffer = 0.0
		_last_anchor = _anchor                   # do not re-hook the anchor just released
		_last_anchor_block = 0.6
		_can_cut_jump = false
		_anchor = null
		state = State.AIR
	elif not is_on_floor():
		_swing_airborne = true
	elif _swing_airborne:                        # landed after a swing: let go
		_anchor = null
		state = State.GROUND


## Catches a hanging rope when her hands come close to it.
func _try_rope() -> bool:
	if _rope_block > 0.0:
		return false
	var hands := global_position + HeroineView.ROPE_HANDS
	for node in get_tree().get_nodes_in_group("rope"):
		var rope := node as Rope
		if rope == null or rope.rider_at > 0.0:
			continue
		var at := rope.catch_at(hands, ROPE_GRAB_REACH)
		if at < ROPE_TOP * 0.5 or at > rope.length - 10.0:
			continue
		_set_crouched(false)
		_rope = rope
		_rope_at = clampf(at, ROPE_TOP, rope.length - ROPE_FOOT_ROOM)
		_rope_phase = ROPE_REST[0]
		_rope_rate = 0.0
		_rope_way = 1.0
		# her momentum sets the rope swinging
		var weight_at := _rope_at - HeroineView.ROPE_HANDS.y
		rope.take_weight(_rope_at)
		var along := rope.direction()
		rope.ang_vel += velocity.dot(Vector2(along.y, -along.x)) / weight_at * 0.8
		rope.rider_at = _rope_at
		rope.weight_at = weight_at
		rope.held_to = _rope_at + ROPE_FEET
		_can_cut_jump = false
		state = State.ROPE
		return true
	return false


func _leave_rope() -> void:
	if is_instance_valid(_rope):
		_rope.rider_at = 0.0
	_rope = null
	_rope_block = ROPE_REGRAB_BLOCK


func _on_rope(delta: float, dir: float) -> void:
	if not is_instance_valid(_rope):
		state = State.AIR
		return
	if dir != 0.0:
		facing = int(dir)
		_rope.push(dir, ROPE_PUSH)

	# climbing: hand over hand, always finishing the reach she has begun
	var want := -Input.get_axis("move_up", "move_down")          # 1 = up
	var lowest := _rope.length - ROPE_FOOT_ROOM
	if (want > 0.0 and _rope_at <= ROPE_TOP) or (want < 0.0 and _rope_at >= lowest):
		want = 0.0
	if want != 0.0:
		_rope_way = want
	var speed := (ROPE_CLIMB_UP if _rope_way > 0.0 else ROPE_CLIMB_DOWN) / ROPE_STRIDE
	var step := speed * delta
	if want == 0.0:
		var to_rest := 1.0
		for rest: float in ROPE_REST:
			to_rest = minf(to_rest, fposmod((rest - _rope_phase) * _rope_way, 1.0))
		step = minf(step, to_rest)
	_rope_rate = step / delta * _rope_way
	_rope_phase = fposmod(_rope_phase + step * _rope_way, 1.0)
	_rope_at -= step * _rope_way * ROPE_STRIDE

	_rope.rider_at = _rope_at
	_rope.weight_at = _rope_at - HeroineView.ROPE_HANDS.y
	_rope.held_to = _rope_at + ROPE_FEET
	var to := _rope.point_at(_rope.weight_at)
	if not _is_free(to, SIZE - Vector2(6, 6)):
		# something is in the way: swing back if that helps, otherwise let go
		_rope.angle = _rope.last_angle
		_rope.ang_vel *= -0.35
		to = _rope.point_at(_rope.weight_at)
		if not _is_free(to, SIZE - Vector2(6, 6)):
			velocity = Vector2.ZERO
			_leave_rope()
			state = State.AIR
			return
	velocity = (to - global_position) / delta
	global_position = to

	if _buffer > 0.0:
		_buffer = 0.0
		velocity = velocity.limit_length(900.0) + Vector2(dir * ROPE_JUMP.x, ROPE_JUMP.y)
		_can_cut_jump = false
		_leave_rope()
		state = State.AIR


# ---------------------------------------------------------------- actions
func _jump() -> void:
	velocity.y = JUMP_VELOCITY
	_can_cut_jump = true
	_buffer = 0.0
	_coyote = 0.0
	state = State.AIR


func _start_slide() -> void:
	facing = int(signf(velocity.x))
	velocity.x = facing * maxf(absf(velocity.x), SLIDE_BOOST)
	_slide_time = 0.0
	_set_crouched(true)
	state = State.SLIDE


func _set_crouched(crouched: bool) -> void:
	_shape.size = SLIDE_SIZE if crouched else SIZE
	_collider.position.y = (SIZE.y - SLIDE_SIZE.y) * 0.5 if crouched else 0.0


func _can_stand() -> bool:
	return _is_free(global_position, SIZE - Vector2(4, 4))


func _is_free(centre: Vector2, size: Vector2) -> bool:
	var box := RectangleShape2D.new()
	box.size = size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform = Transform2D(0.0, centre)
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _ray(from: Vector2, to: Vector2) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(from, to)
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query)


func _try_ledge_grab() -> void:
	if not is_on_wall():
		return
	var side := -signf(get_wall_normal().x)
	if side == 0.0:
		return
	var reach := Vector2(side * (SIZE.x * 0.5 + 14.0), 0.0)
	var hands := global_position + Vector2(0, -HAND_HEIGHT - 8.0)
	var chest := global_position + Vector2(0, -HAND_HEIGHT + 16.0)
	if not _ray(hands, hands + reach).is_empty():
		return                                   # wall continues above the hands: no ledge
	var wall := _ray(chest, chest + reach)
	if wall.is_empty():
		return
	var top := _ray(hands + reach, hands + reach + Vector2(0, 32))
	if top.is_empty():
		return
	var ledge_y: float = top.position.y
	var stand := Vector2(wall.position.x + side * (SIZE.x * 0.5 + 4.0), ledge_y - SIZE.y * 0.5 - 1.0)
	if not _is_free(stand, SIZE - Vector2(4, 4)):
		return                                   # no room to stand on top

	facing = int(side)
	velocity = Vector2.ZERO
	_climb_to = stand
	var hang := Vector2(wall.position.x - side * (SIZE.x * 0.5 + 0.5), ledge_y + HAND_HEIGHT)
	if _is_free(hang, SIZE - Vector2(4, 4)):
		global_position = hang
		state = State.LEDGE
	else:
		_start_climb()                           # low ledge: mantle straight up


func _start_climb() -> void:
	_climb_from = global_position
	_climb_t = 0.0
	state = State.CLIMB


func _try_grapple() -> bool:
	if not can_grapple:
		return false
	var best: Node2D = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group("grapple_anchor"):
		var anchor := node as Node2D
		if anchor == null or anchor.global_position.y > global_position.y - 40.0:
			continue
		if anchor == _last_anchor and _last_anchor_block > 0.0:
			continue
		var dist := global_position.distance_to(anchor.global_position)
		if dist > GRAPPLE_RANGE:
			continue
		# prefer anchors in the direction the player faces
		var score := dist * (1.6 if (anchor.global_position.x - global_position.x) * facing < 0.0 else 1.0)
		if score < best_score and _ray(global_position, anchor.global_position).is_empty():
			best = anchor
			best_score = score
	if best == null:
		return false
	# she throws the hook; the rope carries her only once it has bitten
	_thrown_at = best
	return false


## The hook is on its way: she moves on freely until it sits in the anchor.
func _follow_throw() -> void:
	if not is_instance_valid(_thrown_at):
		_thrown_at = null
		return
	var reach := global_position.distance_to(_thrown_at.global_position)
	if (state != State.GROUND and state != State.AIR) or reach > GRAPPLE_RANGE * 1.15:
		_thrown_at = null                        # she is busy with something else, or out of rope
	elif _line.mode == GrappleLine.HELD:
		_set_crouched(false)
		_anchor = _thrown_at
		_thrown_at = null
		_rope_len = maxf(reach, ROPE_MIN)
		_swing_airborne = not is_on_floor()
		state = State.SWING


## Tells the figure where the ledge is, so that hands and feet meet it.
func _show_ledge() -> void:
	if state == State.LEDGE:
		_view.set_ledge(HeroineView.HANG, global_position + Vector2(facing * SIZE.x * 0.5, -HAND_HEIGHT))
	elif state == State.CLIMB:
		_view.set_ledge(HeroineView.CLIMB,
				_climb_to + Vector2(-facing * (SIZE.x * 0.5 + 4.0), SIZE.y * 0.5 + 1.0))
	else:
		_view.set_ledge(HeroineView.NO_LEDGE)


func _anim_name() -> String:
	if hurt > 0.0:
		return "down" if is_on_floor() and velocity.y >= 0.0 and hurt < HURT_TIME - 0.1 else "hurt"
	match state:
		State.GROUND: return "run" if absf(velocity.x) > 30.0 else "idle"
		State.AIR: return "jump" if velocity.y < 0.0 else "fall"
		State.LEDGE: return "hang"
		State.CLIMB: return "climb"
		State.SLIDE: return "slide"
		State.STEP: return "step"
		State.ROPE: return "rope"
		_:
			if is_on_floor():                        # rope hooked, feet still on a platform
				return "run" if absf(velocity.x) > 30.0 else "idle"
			return "swing"


# ---------------------------------------------------------------- placeholder look
func _draw() -> void:
	if is_on_floor() and state != State.LEDGE and state != State.CLIMB:
		# her shadow on the ground
		var feet := _collider.position + Vector2(0.0, _shape.size.y * 0.5)
		draw_set_transform(feet, 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 40.0, Color(0.02, 0.08, 0.06, 0.28))
		draw_circle(Vector2.ZERO, 26.0, Color(0.02, 0.08, 0.06, 0.22))
		draw_set_transform(Vector2.ZERO)
	if not show_box:
		return
	var colors := {
		State.GROUND: Color(0.78, 0.8, 0.84), State.AIR: Color(0.62, 0.72, 0.9),
		State.LEDGE: Color(0.95, 0.8, 0.45), State.CLIMB: Color(0.95, 0.8, 0.45),
		State.SLIDE: Color(0.6, 0.88, 0.66), State.SWING: Color(0.93, 0.56, 0.5),
		State.STEP: Color(0.78, 0.8, 0.84), State.ROPE: Color(0.93, 0.56, 0.5),
	}
	var rect := Rect2(_collider.position - _shape.size * 0.5, _shape.size)
	draw_rect(rect, Color(colors[state], 0.35), false, 2.0)      # collision box, state colour
