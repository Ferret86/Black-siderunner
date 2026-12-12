class_name Rope
extends Node2D
## A rope hanging from this node's position. The rope itself is a chain of
## short links that bends, whips and settles under its own weight. A rider's
## weight pulls the part above her taut, so she swings on it like a pendulum;
## she can climb it and work up a swing.

const GRAVITY := 2400.0
const DAMPING := 0.35              # how fast a swing dies down, per second
const MAX_ANGLE := 1.05            # radians; pushing does nothing beyond this
const LINK := 14.0                 # length of one link of the chain, pixels
const STEPS := 3                   # the chain is moved in thirds of a tick: it stretches less
const SOLVER_PASSES := 12
const AIR_DRAG := 1.4              # share of a link's speed lost per second
const TENSION := 0.12               # how fast a load straightens the rope, per step
const MAX_BEND := 0.22              # radians a rope can turn over one link
const TAIL_CALM := 7.0               # per second: how firmly the end below a rider is calmed
const BREEZE := 26.0               # a faint draught keeps the free rope alive
const COLOR := Color(0.9, 0.8, 0.55)

@export var length := 440.0

var angle := 0.0                   # 0 hangs straight down, positive swings towards +x
var ang_vel := 0.0
var last_angle := 0.0
var rider_at := 0.0                # distance of the rider's hands from the top, 0 = nobody on it
var weight_at := 0.0               # distance of the rider's centre of mass from the top
var held_to := 0.0                 # the rope is straight down to here: the rider's feet clamp it
var _push := 0.0
var _at := PackedVector2Array()    # the links' joints, relative to the top
var _before := PackedVector2Array()
var _along := PackedFloat32Array() # each joint's distance from the top along the rope
var _held := PackedByteArray()     # joints the rider keeps in line between hands and feet
var _time := 0.0


func _ready() -> void:
	add_to_group("rope")
	z_index = -1                   # behind the figure: her near arm and leg cover it
	var links := maxi(int(round(length / LINK)), 2)
	for i in links + 1:
		_along.append(length * i / links)
		_at.append(Vector2(0.0, _along[i]))
		_before.append(_at[i])
		_held.append(0)


func direction() -> Vector2:
	return Vector2(sin(angle), cos(angle))


## Point on the rope, in global pixels, this far from the top.
func point_at(distance: float) -> Vector2:
	return global_position + direction() * distance


## Where on the free rope a hand at this place (global pixels) can take hold:
## the distance from the top, or -1.0 if the rope is out of reach.
func catch_at(hand: Vector2, reach: float) -> float:
	var local := hand - global_position
	var best := -1.0
	var nearest := reach
	for i in _at.size() - 1:
		var link := _at[i + 1] - _at[i]
		var share := clampf((local - _at[i]).dot(link) / maxf(link.length_squared(), 0.001), 0.0, 1.0)
		var gap := local.distance_to(_at[i] + link * share)
		if gap <= nearest:
			nearest = gap
			best = lerpf(_along[i], _along[i + 1], share)
	return best


## A rider takes hold this far from the top: from here on her weight decides
## how the rope swings. It carries on with the slant and speed it has there.
func take_weight(distance: float) -> void:
	var i := clampi(int(distance / (length / (_at.size() - 1))), 0, _at.size() - 2)
	var share := inverse_lerp(_along[i], _along[i + 1], distance)
	var here := _at[i].lerp(_at[i + 1], share)
	var speed := (here - _before[i].lerp(_before[i + 1], share)) * Engine.physics_ticks_per_second * STEPS
	angle = atan2(here.x, here.y)
	ang_vel = speed.dot(Vector2(cos(angle), -sin(angle))) / maxf(distance, 1.0)
	last_angle = angle


## The rider throws her weight to one side (-1 or 1). It only helps while the
## rope moves that way or hangs still, so holding a direction builds up a swing.
func push(side: float, strength: float) -> void:
	if side * ang_vel > -0.12 and absf(angle) < MAX_ANGLE:
		_push = side * strength


func _physics_process(delta: float) -> void:
	_time += delta
	last_angle = angle
	if rider_at > 0.0:
		ang_vel += (-GRAVITY * sin(angle) + _push * cos(angle)) / weight_at * delta
		ang_vel -= ang_vel * DAMPING * delta
		angle += ang_vel * delta
	_push = 0.0
	for part in STEPS:
		_move_links(delta / STEPS)
	if rider_at <= 0.0:
		# nobody on it: the chain alone decides where the rope is
		var middle := _at[int(_at.size() * 0.6)]
		angle = atan2(middle.x, middle.y)
		ang_vel = wrapf(angle - last_angle, -PI, PI) / delta
	queue_redraw()


func _move_links(delta: float) -> void:
	var ridden := rider_at > 0.0
	var line := direction()
	var feet := minf(held_to, length)
	var keep := 1.0 - AIR_DRAG * delta
	var pull := Vector2(BREEZE * sin(_time * 0.9) * sin(_time * 0.37 + 1.3), GRAVITY) * delta * delta
	var last := _at.size() - 1
	var carried := Vector2(line.y, -line.x) * (ang_vel * feet * delta)
	for i in range(1, last + 1):
		var was := _at[i]
		if ridden and _along[i] >= rider_at and _along[i] <= feet:
			_held[i] = 1                       # between her hands and feet: in line with her
			_at[i] = line * _along[i]
			# it moves with her, and keeps that speed when she lets go
			was = _at[i] - Vector2(line.y, -line.x) * (ang_vel * _along[i] * delta)
		else:
			_held[i] = 0
			var move := (_at[i] - _before[i]) * keep
			if ridden and _along[i] > feet:
				# the short end below her is heavy and limp: it is carried along
				# by her feet and hangs from them, it does not lash about
				move = move.lerp(carried, TAIL_CALM * delta)
			_at[i] += move + pull
			if ridden and _along[i] < rider_at:
				# her weight pulls the rope above her straight within a few moments
				_at[i] = _at[i].lerp(line * _along[i], TENSION)
		_before[i] = was
	for pass_nr in SOLVER_PASSES:
		for i in last:
			if i > 0 and _held[i] == 1 and _held[i + 1] == 1:
				continue
			var fixed_a := i == 0 or _held[i] == 1
			var fixed_b := _held[i + 1] == 1
			var link := _at[i + 1] - _at[i]
			var now := link.length()
			if now < 0.001:
				continue
			var fix := link * ((now - (_along[i + 1] - _along[i])) / now)
			if fixed_a:
				_at[i + 1] -= fix
			elif fixed_b:
				_at[i] += fix
			else:
				_at[i] += fix * 0.5
				_at[i + 1] -= fix * 0.5
		if ridden:
			# her hands and feet hold the rope between two joints
			for i in last + 1:
				if _held[i] == 1 or i == 0:
					continue
				if _along[i] < rider_at and (i == last or _along[i + 1] >= rider_at):
					_tie(i, line * rider_at, rider_at - _along[i])
				elif _along[i] > feet and _along[i - 1] <= feet:
					_tie(i, line * feet, _along[i] - feet)

		# a rope has some body: it curves, it never folds at a point - not at
		# her feet either, where it leaves in the direction she holds it
		var from := Vector2.ZERO
		var heading := Vector2.ZERO            # zero: free to turn, as at the top
		for i in range(1, last + 1):
			if _held[i] == 1:
				from = _at[i]
				heading = line
				continue
			if ridden and _along[i] > feet and _along[i - 1] <= feet:
				from = line * feet
				heading = line
			var link := _at[i] - from
			var size := link.length()
			if size > 0.001:
				if heading != Vector2.ZERO:
					var bend := heading.angle_to(link)
					var most := MAX_BEND * size / LINK
					if absf(bend) > most:
						link = heading.rotated(signf(bend) * most) * size
						_at[i] = from + link
				heading = link / size
			from = _at[i]


func _tie(i: int, to: Vector2, distance: float) -> void:
	var gap := _at[i] - to
	var now := gap.length()
	if now > 0.001:
		_at[i] = to + gap * (distance / now)


func _draw() -> void:
	var points := PackedVector2Array()
	var ridden := rider_at > 0.0
	var line := direction()
	var feet := minf(held_to, length)
	var gripped := false
	for i in _at.size():
		if ridden and _along[i] >= rider_at:
			if not gripped:
				gripped = true                 # exactly through her hands and feet
				points.append(line * rider_at)
				points.append(line * feet)
			if _along[i] <= feet:
				continue
		points.append(_at[i])
	draw_polyline(points, COLOR.darkened(0.45), 7.0, true)
	draw_polyline(points, COLOR, 4.0, true)
	draw_circle(points[points.size() - 1], 6.0, COLOR.darkened(0.2))   # knot at the end
	draw_circle(Vector2.ZERO, 8.0, COLOR.darkened(0.45))
