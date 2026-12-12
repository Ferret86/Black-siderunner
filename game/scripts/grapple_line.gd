class_name GrappleLine
extends Node2D
## The thin rope of the grappling hook, from the heroine's hand to the anchor.
## Thrown out, it flies to the anchor. Held, it is straight under load and
## hangs in a bow while there is rope to spare; the bow swings and settles like
## a weight on a spring. Let go, it falls back to her hand.

const POINTS := 24
const THROW_SPEED := 3200.0        # pixels per second the hook flies
const BACK_TIME := 0.22            # seconds the rope takes to come back
const SAG_SPRING := 70.0
const SAG_DAMP := 7.0
const SAG_BY_MOVE := 0.035         # how far the bow trails behind a moving hand, seconds
const COLOR := Color(0.9, 0.8, 0.55)

enum { OFF, THROWN, HELD, BACK }

var mode := OFF
var _at := PackedVector2Array()
var _anchor := Vector2.ZERO
var _hand := Vector2.ZERO
var _hand_before := Vector2.ZERO
var _length := 0.0
var _sag := Vector2.ZERO           # how far the middle of the rope hangs off the straight line
var _sag_speed := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = -1                   # behind the figure
	global_position = Vector2.ZERO
	_at.resize(POINTS + 1)


## Call every physics tick while the hook is in the anchor.
## length: how much rope there is between hand and anchor.
func hold(anchor: Vector2, hand: Vector2, length: float) -> void:
	_anchor = anchor
	_hand = hand
	_length = maxf(length, hand.distance_to(anchor))
	if mode == OFF or mode == BACK:
		mode = THROWN
		_t = 0.0
		_hand_before = hand


func let_go() -> void:
	if mode == HELD:
		mode = BACK
		_t = 0.0
	elif mode == THROWN:
		mode = OFF


## Length of the rope as drawn, in pixels.
func drawn_length() -> float:
	var sum := 0.0
	for i in POINTS:
		sum += _at[i].distance_to(_at[i + 1])
	return sum


## How far the middle of the rope hangs off the straight line, in pixels.
func sag() -> float:
	return _sag.length()


func _physics_process(delta: float) -> void:
	match mode:
		THROWN:
			_t += delta * THROW_SPEED / maxf(_hand.distance_to(_anchor), 1.0)
			# the hook pulls the rope out behind it; it ripples until it bites
			var reach := minf(_t, 1.0)
			var side := (_anchor - _hand).orthogonal().normalized()
			for i in POINTS + 1:
				var share := float(i) / POINTS
				var wave := sin(share * PI) * sin(share * 9.0 + _t * 14.0) * 7.0 * (1.0 - reach)
				_at[i] = _anchor.lerp(_hand, 1.0 - reach * (1.0 - share)) + side * wave
			if _t >= 1.0:
				mode = HELD
				_sag = Vector2.ZERO
				_sag_speed = Vector2.ZERO
		HELD:
			_bow(delta, _anchor)
		BACK:
			_t += delta / BACK_TIME
			if _t >= 1.0:
				mode = OFF
			else:
				# the far end drops out of the anchor and is pulled in
				var pull := _t * _t
				var end := _anchor.lerp(_hand, pull) + Vector2(0.0, 90.0 * sin(_t * PI) * (1.0 - pull))
				_length = end.distance_to(_hand) * 1.08
				_bow(delta, end)
	_hand_before = _hand
	queue_redraw()


func _bow(delta: float, far: Vector2) -> void:
	var span := far.distance_to(_hand)
	var spare := maxf(_length - span, 0.0)
	# a hanging rope with this much to spare bows about this deep
	var depth := sqrt(0.375 * span * spare)
	# it hangs down, and trails behind when her hand moves
	var want := Vector2(0.0, depth) - (_hand - _hand_before) / maxf(delta, 0.001) * SAG_BY_MOVE * minf(depth / 20.0, 1.0)
	_sag_speed += ((want - _sag) * SAG_SPRING - _sag_speed * SAG_DAMP) * delta
	_sag += _sag_speed * delta
	if _sag.length() > depth:              # it cannot bow further than the spare rope lets it
		_sag = _sag.normalized() * depth
		_sag_speed = _sag_speed.slide(_sag.normalized()) if depth > 0.01 else Vector2.ZERO
	for i in POINTS + 1:
		var share := float(i) / POINTS
		_at[i] = far.lerp(_hand, share) + _sag * (4.0 * share * (1.0 - share))


func _draw() -> void:
	if mode == OFF:
		return
	draw_polyline(_at, COLOR.darkened(0.45), 5.0, true)
	draw_polyline(_at, COLOR, 2.5, true)
	if mode != HELD:
		draw_circle(_at[0], 5.0, COLOR.darkened(0.3))        # the hook on its way
