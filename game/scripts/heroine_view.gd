class_name HeroineView
extends Node2D
## Shows the 3D heroine inside the 2D game: a small 3D scene is rendered into a
## transparent viewport and drawn as a sprite on the player.
## Uses res://art/heroine/heroine.glb when present, otherwise a stand-in figure.

const MODEL_PATH := "res://art/heroine/heroine.glb"
const ANIM_DIR := "res://art/heroine/anims"
## clips made by tools/extract_anims.gd
const CLIPS := ["idle", "run", "jump", "fall", "land", "hang", "climb", "step", "slide", "swing", "ladder", "rope"]
const BLEND := {"idle": 0.24, "run": 0.12, "jump": 0.06, "land": 0.05, "slide": 0.08, "hang": 0.1, "climb": 0.0, "step": 0.12, "rope": 0.12}
const VIEW_SIZE := Vector2i(512, 512)
const MODEL_HEIGHT := 1.7            # metres
const PIXEL_HEIGHT := 150.0          # on-screen height of the figure in game pixels
const TURN_RATE := 22.0               # radians per second at the start of a half turn
enum { NO_LEDGE, HANG, CLIMB }
const RUN_CLIP_SPEED := 388.0         # pixels per second the run clip covers at normal pace
const RUN_PACE_MIN := 0.5
const RUN_LEAN_BY_ACCEL := 0.00008    # radians of lean per px/s² of speeding up or braking
const DIP_BY_ACCEL := 0.02            # sink speed per px/s² of speeding up or braking
const DIP_SPRING := 260.0
const DIP_DAMP := 20.0
const DIP_MAX := 9.0
const RUN_LEAN_MAX := 0.22
const HANG_SHIFT := 14.0             # pixels the hanging figure moves up to the wall
const ROPE_HANDS := Vector2(0.0, -50.0)   # where the hands hold the rope, relative to the body centre
const HOOK_HANDS := Vector2(0.0, -92.0)   # where she holds the grappling rope: above her head
const LEAN_SHARE := 0.7               # how much of the rope's slant the body takes on
const LEAN_SPRING := 90.0
const LEAN_DAMP := 11.0
const BODY_FOLLOW := 7.0
const LEGS_BY_SIDE := -0.9            # legs lead when she is in front of the hook
const LEGS_BY_SPEED := 0.0006
const LEAN_MAX := 0.7                 # radians
enum { GRIP_NONE, GRIP_ONE, GRIP_BOTH }
const ARM_BONES := [["LeftArm", "LeftForeArm", "LeftHand"], ["RightArm", "RightForeArm", "RightHand"]]
const PALM := 7.0                    # cm from the wrist to the middle of the palm
const HAND_GAP := 11.0               # pixels between her two hands on the grappling rope
const ONE_HAND_REACH := 40.0         # pixels from shoulder to hand when she holds the rope standing
const GRIP_TIME := 0.14              # seconds the arms take to get to the rope
const HANG_GIVE := 8.0               # pixels her arms give on the grappling rope
const HAIR_TRAIL := 0.012             # seconds the hair tips hang behind a steady movement
const HAIR_LAG := 0.0012              # how far a jolt throws them, pixels per px/s²
const HAIR_SPRING := 160.0
const HAIR_DAMP := 11.0
const HAIR_MAX := 9.0                 # pixels
const PUSH_LEAN := 0.88              # radians she leans into a crate
const PUSH_FEET := 78.0              # pixels from the crate's face back to the line her body leans on
const PUSH_DROP := -2.0              # pixels she goes down into her knees
const PUSH_TIME := 0.24              # seconds to get into the lean
const PUSH_HEAVE := 0.04             # radians the lean gives and takes with every step
const PUSH_FRONT := 30.0             # where a foot is set down, pixels behind the crate's face
const PUSH_STRIDE := 74.0            # pixels a planted foot is left behind before it is lifted
const PUSH_PLANTED := 0.68           # share of a step the foot is on the ground
const PUSH_LIFT := 9.0               # pixels a foot is lifted on its way forward
const PUSH_TURN := 0.72              # share of a quarter turn her whole body turns to the viewer: she walks sideways
const PUSH_SIDESTEP := 0.45          # share of the stride each foot covers; the feet never cross
const PUSH_SHOULDER := 7.0           # pixels from the shoulder joint to the crate it presses on
const PUSH_HEAD := 14.0              # pixels from the middle of her head to the crate, at least
const PUSH_PALM := 3.0               # pixels from the middle of the palm to the crate it lies on
const ANKLE := 8.0                   # pixels from the sole to the ankle joint
const LEG_BONES := [["LeftUpLeg", "LeftLeg", "LeftFoot"], ["RightUpLeg", "RightLeg", "RightFoot"]]
const HAND_REACH := 0.06             # metres from the wrist to the palm
const LEDGE_FOLLOW := 18.0
const OUTLINE_ENABLED := false       # dark contour line around the figure

const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

var has_model := false
var _viewport: SubViewport
var _pivot: Node3D
var _anim: AnimationPlayer
var _current := ""
var _yaw := PI * 0.5
var _target_yaw := PI * 0.5
var _skeleton: Skeleton3D
var _hand_bones: Array[int] = []
var _hips_bone := -1
var _sprite: Sprite2D
var _base_y := 0.0
var _ledge_mode := NO_LEDGE
var _corner := Vector2.ZERO
var _lean := 0.0
var _lean_pivot := ROPE_HANDS
var _dip := 0.0                      # pixels the figure sinks into her knees
var _dip_speed := 0.0
var _run_lean := 0.0                 # lean from speeding up or braking on the ground
var _last_vx := 0.0
var _lean_speed := 0.0
var _swinging := false
var _grip_mode := GRIP_NONE          # how she holds the grappling rope right now
var _grip_hands := GRIP_NONE         # the hold her arms are in (lasts while it fades out)
var _grip_weight := 0.0              # 0..1: how far the arms have taken that hold
var _grip := Vector2.ZERO            # where the leading hand holds the rope, global pixels
var _rope_to := Vector2.ZERO
var _load := 1.0                     # what the rope carries, in body weights
var _hang := 0.0                     # pixels she hangs lower (+) or pulls herself up (-)
var _hang_speed := 0.0
var _on_rope := false                # holding a hanging rope with hands and feet
var _rope_phase := 0.0
var _rope_rate := 0.0
var _toon_mats: Array[ShaderMaterial] = []
var _head_bone := -1
var _hair := Vector2.ZERO            # pixels the hair tips trail off their place
var _hair_speed := Vector2.ZERO
var _head_at := Vector2.ZERO         # where the head was a tick ago, global pixels
var _head_speed := Vector2.ZERO
var _rope_rest := 0.0                # 0..1: how much she has settled into holding still on the rope
var _rest_time := 0.0
var _rope_hold := 0.0                # 0..1: how firmly the figure is locked to the hanging rope
var _rope_angle := 0.0
var _swing_speed := 0.0
var _swing_side := 0.0
var _legs := 0.0                     # how far the legs swing forward (+) or back (-)
var _tuck := 0.0                     # how much the knees are pulled up
var _push_on := false                # leaning against a crate
var _push := 0.0                     # 0..1: how far she is into that lean
var _push_side := 1.0
var _push_hands := Vector2.ZERO      # where her hands lie on the crate, global pixels
var _push_fix := 0.0                 # pixels the figure is moved so that the shoulder lies on the crate
var push_gaps := Vector2.ZERO        # for tests: pixels from shoulder joint (x) and head middle (y) to the crate
var _push_walk := 0.0                # where the heavy steps stand, in whole steps of one foot
var _offset := Vector2.ZERO          # extra shift of the figure while on a ledge


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.size = VIEW_SIZE
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)

	var span := MODEL_HEIGHT * 1.6           # world metres shown top to bottom
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = span
	cam.position = Vector3(0.0, MODEL_HEIGHT * 0.5, 6.0)
	cam.near = 0.1
	cam.far = 20.0
	_viewport.add_child(cam)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 30.0, 0.0)
	_viewport.add_child(sun)

	_pivot = Node3D.new()
	_viewport.add_child(_pivot)
	_load_model()
	_pivot.rotation.y = _yaw

	_sprite = Sprite2D.new()
	_sprite.texture = _viewport.get_texture()
	var px_per_m := PIXEL_HEIGHT / MODEL_HEIGHT
	_sprite.scale = Vector2.ONE * (span * px_per_m / VIEW_SIZE.y)
	add_child(_sprite)


## feet_offset: distance in pixels from this node down to the figure's feet.
func set_feet_offset(feet_offset: float) -> void:
	_base_y = feet_offset - PIXEL_HEIGHT * 0.5
	position.y = _base_y


## Tells the view where the ledge is while the heroine hangs on it or pulls herself up.
## corner: the corner of the ledge in global pixels. NO_LEDGE switches it off.
func set_ledge(mode: int, corner := Vector2.ZERO) -> void:
	_ledge_mode = mode
	_corner = corner


## Tells the view how the body moves on the ground: the steps keep pace with the
## speed, and she leans into speeding up and against braking.
func set_motion(velocity: Vector2, on_floor: bool, delta: float) -> void:
	var accel := (velocity.x - _last_vx) / maxf(delta, 0.001)
	_last_vx = velocity.x
	_run_lean = clampf(accel * RUN_LEAN_BY_ACCEL, -RUN_LEAN_MAX, RUN_LEAN_MAX) if on_floor else 0.0
	if on_floor:
		_dip_speed += minf(absf(accel), 4000.0) * DIP_BY_ACCEL * delta
	if _anim:
		_anim.speed_scale = 1.0
		if _current == "run":
			_anim.speed_scale = clampf(absf(velocity.x) / RUN_CLIP_SPEED, RUN_PACE_MIN, 1.3)
		elif _current == "rope" and _anim.current_animation == "game/rope":
			# the game decides where the climbing cycle stands, so that the grips stay put
			var length := _anim.current_animation_length
			# the player advances the clip once more before the picture is drawn
			# (while she catches the rope the clip must run, or the blend into it stalls)
			# locked on: the clip shows exactly the moment of the climb the body is at
			_anim.speed_scale = 0.0 if _rope_hold >= 1.0 else 1.0
			_anim.seek(fposmod(_rope_phase * length - _anim.speed_scale * delta, length), true)


## Leaning against a crate to shove it. hands: the point on the crate's face her
## hands press on (global pixels); side: 1 if the crate is to her right, else -1.
func set_push(on: bool, hands := Vector2.ZERO, side := 1.0) -> void:
	if on:
		if _push > 0.0 and side == _push_side:
			# every foot stays where it was planted while crate and body move on
			_push_walk += absf(hands.x - _push_hands.x) / (PUSH_STRIDE * PUSH_SIDESTEP / PUSH_PLANTED)
		_push_hands = hands
		_push_side = side
	_push_on = on


## How far she is into the lean, eased at both ends.
func _push_weight() -> float:
	return smoothstep(0.0, 1.0, _push)


## rope_to: the anchor of the grappling hook (global pixels).
## velocity: how the body moves, in pixels per second.
## hooked: the hook is in the anchor; without swinging she stands on a platform
## and holds the rope in one hand.
func set_rope(swinging: bool, rope_to := Vector2.ZERO, velocity := Vector2.ZERO, facing := 1, hooked := false) -> void:
	_swinging = swinging
	_on_rope = false
	_rope_angle = 0.0
	_swing_speed = 0.0
	_load = 1.0
	_grip_mode = (GRIP_BOTH if swinging else GRIP_ONE) if hooked else GRIP_NONE
	_rope_to = rope_to
	if swinging:
		var hands := (get_parent() as Node2D).global_position + HOOK_HANDS
		var rope := hands - rope_to
		_rope_angle = wrapf((rope_to - hands).angle() + PI * 0.5, -PI, PI)
		_swing_speed = velocity.x * facing
		_swing_side = _rope_angle * facing        # > 0: she hangs behind the hook, < 0: in front of it
		# what the rope has to carry, in body weights: her weight along the
		# rope plus what swings her round
		var along := rope.normalized()
		var round_speed := velocity.dot(along.orthogonal())
		_load = maxf(along.y, 0.0) + round_speed * round_speed / maxf(rope.length(), 1.0) / 2400.0


## Where her leading hand holds the grappling rope, in global pixels.
func rope_grip() -> Vector2:
	return _grip


## She holds a hanging rope with hands and feet and stays exactly in line with it.
## angle: the rope's slant (0 hangs straight down, positive towards +x).
## phase, rate: where the climbing cycle stands (0..1) and how fast it runs (cycles per second).
func set_rope_climb(angle: float, phase: float, rate: float) -> void:
	_swinging = true
	_on_rope = true
	_rope_angle = -angle
	_swing_speed = 0.0
	_swing_side = 0.0
	_rope_phase = phase
	_rope_rate = rate


## The body follows the slant of the rope like a weight on a spring: it lags
## behind and swings a little past, instead of being glued to the rope.
func _follow_rope(delta: float) -> void:
	var follow := clampf(BODY_FOLLOW * delta, 0.0, 1.0)
	if _on_rope:
		_lean_speed = 0.0
		# exactly in line with the rope; only the moment of catching it is eased in
		_rope_hold = minf(_rope_hold + delta / 0.15, 1.0)
		_rest_time += delta
		_rope_rest = move_toward(_rope_rest, 1.0 if _rope_rate == 0.0 and _rope_hold >= 1.0 else 0.0, delta / 0.5)
		_lean = lerp_angle(_lean, _rope_angle, _rope_hold)
		_legs = lerpf(_legs, 0.0, follow * 2.0)
		_tuck = lerpf(_tuck, 0.0, follow * 2.0)
		return
	_rope_hold = 0.0
	_rope_rest = 0.0
	var target := clampf(_rope_angle * LEAN_SHARE, -LEAN_MAX, LEAN_MAX) if _swinging else _run_lean
	_lean_speed += ((target - _lean) * LEAN_SPRING - _lean_speed * LEAN_DAMP) * delta
	_lean += _lean_speed * delta
	_legs = lerpf(_legs, clampf(_swing_side * LEGS_BY_SIDE + _swing_speed * LEGS_BY_SPEED, -0.6, 0.6) if _swinging else 0.0, follow)
	_tuck = lerpf(_tuck, clampf(_swing_side, 0.0, 1.0) if _swinging else 0.0, follow)


## Runs after the clip has posed the skeleton: adds the swing of legs and back
## and puts her hands on the grappling rope.
func _after_pose() -> void:
	if _skeleton == null:
		return
	if absf(_legs) >= 0.005 or _tuck >= 0.005:
		_swing_body()
	_rest_on_rope()
	if _push > 0.01:
		_push_pose()
	_hold_rope()                              # last: nothing may move the hands off the rope again
	_show_hair()


func _swing_body() -> void:
	# forward swing: one knee comes up, the other leg reaches ahead;
	# back swing: both legs trail with the knees bent
	var front := clampf(_legs, 0.0, 1.0)
	_bend("Spine02", -_legs * 0.15)
	_bend("Spine01", -_legs * 0.15)
	_bend("Head", _legs * 0.25)
	_bend("LeftUpLeg", -_legs * 0.9 - front * 0.6)
	_bend("RightUpLeg", -_legs * 0.55 + _tuck * 0.2)
	_bend("LeftLeg", _tuck * 1.4 + front * 1.5)
	_bend("RightLeg", _tuck * 1.0 + front * 0.2)


## Shoving a crate: the leading shoulder pressed against it, back rounded, her
## face turned to the viewer and held still, and short heavy steps with the feet far behind the body.
func _push_pose() -> void:
	var w := _push_weight()
	# her eyes stay on the work: the head does not follow the clip's looking about
	for n in ["neck", "Head"]:
		var b := _skeleton.find_bone(n)
		if b >= 0:
			_skeleton.set_bone_pose_rotation(b, _skeleton.get_bone_pose_rotation(b).slerp(
					_skeleton.get_bone_rest(b).basis.get_rotation_quaternion(), w))
	# the back stays straight: her whole body is turned sideways to the crate
	# her face stays turned to the viewer; neck and head stand upright on the
	# screen, tilted a little away from the crate so that the shoulder is in front
	var head := _skeleton.find_bone("Head")
	var to_skel := _skeleton.global_transform.basis.inverse().orthonormalized()
	for part in [["neck", 0.75, 0.6], ["Head", 0.3, 0.3]]:
		var b := _skeleton.find_bone(part[0])
		if b < 0:
			continue
		var up2 := Vector2.UP.rotated(-_push_side * part[1] - global_rotation)
		var up := Vector3(up2.x, -up2.y, 0.0)
		var face := Vector3(_push_side * part[2], 0.0, 1.0)
		face = (face - up * face.dot(up)).normalized()
		var wanted := to_skel * Basis(up.cross(face), up, face) * _skeleton.get_bone_global_rest(b).basis.orthonormalized()
		_set_bone_basis(b, _skeleton.get_bone_global_pose(b).basis.orthonormalized().slerp(wanted.orthonormalized(), w))
	var near := 1 if _target_yaw > 0.0 else 0
	var floor_y := (get_parent() as Node2D).global_position.y + _base_y + PIXEL_HEIGHT * 0.5
	for leg in 2:
		var foot := _skeleton.find_bone(LEG_BONES[leg][2])
		if foot < 0:
			continue
		var flat := _skeleton.get_bone_global_pose(foot).basis.orthonormalized()
		var u := fposmod(_push_walk + 0.5 * leg, 1.0)
		var back := u / PUSH_PLANTED                      # 0 set down .. 1 left far behind
		var lift := 0.0
		if u > PUSH_PLANTED:
			var swing := (u - PUSH_PLANTED) / (1.0 - PUSH_PLANTED)
			back = 1.0 - smoothstep(0.0, 1.0, swing)
			lift = sin(swing * PI)
		# sideways steps: the foot nearer the crate leads, the other follows, they never cross
		var from := 0.0 if leg == 1 - near else 1.0 - PUSH_SIDESTEP
		var at := Vector2(_push_hands.x - _push_side * (PUSH_FRONT + PUSH_STRIDE * (from + PUSH_SIDESTEP * back)),
				floor_y - ANKLE - lift * PUSH_LIFT)
		_step_to(leg, at, 0.0, minf(w * 3.0, 1.0))   # the feet are down first
		# the lean must not tip the soles
		_set_bone_basis(foot, Basis(to_skel * Vector3.BACK, PUSH_LEAN * _push_side * w) * flat)
	# move the whole figure until that shoulder lies on the crate; the head never gets into it
	var lead := _skeleton.find_bone(ARM_BONES[1 - near][0])
	if lead >= 0 and head >= 0:
		var crown := _skeleton.get_bone_global_pose(head)
		var gap := (_push_hands.x - _to_screen(_skeleton.get_bone_global_pose(lead).origin).x) * _push_side - PUSH_SHOULDER
		gap = minf(gap, (_push_hands.x - _to_screen(crown.origin + crown.basis.orthonormalized().y * 10.0).x) * _push_side - PUSH_HEAD)
		_push_fix += gap * _push_side * 0.5
		push_gaps = Vector2((_push_hands.x - _to_screen(_skeleton.get_bone_global_pose(lead).origin).x) * _push_side,
				(_push_hands.x - _to_screen(crown.origin + crown.basis.orthonormalized().y * 10.0).x) * _push_side)
	# both palms lie flat on the crate, fingers up, below the shoulder
	var up2 := Vector2.UP.rotated(-global_rotation)
	var up := (_skeleton.global_transform.basis.inverse() * Vector3(up2.x, -up2.y, 0.0)).normalized()
	var palm_at := _push_hands - Vector2(_push_side * PUSH_PALM, 0.0)
	for turn in 2:
		# the arm of the pressing shoulder lies along the crate, the other hand braces lower down
		var elbows := _pivot.global_transform.basis.orthonormalized().inverse()
		_reach(1 - near, palm_at + Vector2(0.0, 40.0), 0.0, elbows * Vector3(-_push_side * 0.8, -0.4, 0.3), w)
		_reach(near, palm_at + Vector2(0.0, 24.0), 0.14, elbows * Vector3(-_push_side * 0.5, -1.0, 0.4), w)
		for arm in 2:
			var hand := _skeleton.find_bone(ARM_BONES[arm][2])
			if hand >= 0:
				var along := _skeleton.get_bone_global_pose(hand).basis.orthonormalized().y
				_aim(hand, along, along.slerp(up, w))


## Where a point of the skeleton (its own space, cm) is on the screen, in global pixels.
func _to_screen(point: Vector3) -> Vector2:
	var at := _skeleton.global_transform * point
	return global_transform * (_sprite.position + Vector2(at.x, -(at.y - MODEL_HEIGHT * 0.5)) * PIXEL_HEIGHT / MODEL_HEIGHT)


## Moves one leg (0 left, 1 right) so that the ankle lies on a point given in
## global pixels; the knee bends forward.
func _step_to(leg: int, to: Vector2, depth: float, weight: float) -> void:
	var names: Array = LEG_BONES[leg]
	var a := _skeleton.find_bone(names[0])
	var m := _skeleton.find_bone(names[1])
	var e := _skeleton.find_bone(names[2])
	if a < 0 or m < 0 or e < 0:
		return
	var local := global_transform.affine_inverse() * to - _sprite.position
	var k := PIXEL_HEIGHT / MODEL_HEIGHT
	var world := Vector3(local.x / k, MODEL_HEIGHT * 0.5 - local.y / k, depth)
	var goal := _skeleton.get_bone_global_pose(e).origin.lerp(_skeleton.global_transform.affine_inverse() * world, weight)
	var pole := (_skeleton.global_transform.basis.inverse() * (_pivot.global_transform.basis * Vector3(0.0, 0.3, 1.0))).normalized()
	for pass_nr in 2:
		var root := _skeleton.get_bone_global_pose(a).origin
		var knee := _skeleton.get_bone_global_pose(m).origin
		var l1 := (knee - root).length()
		var l2 := (_skeleton.get_bone_global_pose(e).origin - knee).length()
		var span := goal - root
		var d := clampf(span.length(), absf(l1 - l2) + 0.5, (l1 + l2) * 0.995)
		var dir := span.normalized()
		var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var height := sqrt(maxf(l1 * l1 - along * along, 0.0))
		var side := (pole - dir * pole.dot(dir)).normalized()
		var joint := root + dir * along + side * height
		_aim(a, knee - root, joint - root)
		_aim(m, _skeleton.get_bone_global_pose(e).origin - _skeleton.get_bone_global_pose(m).origin,
				root + dir * d - joint)


## Gives a bone a direction in the skeleton's own space, whatever its parents do.
func _set_bone_basis(bone: int, basis: Basis) -> void:
	var pb := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.orthonormalized()
	_skeleton.set_bone_pose_rotation(bone, (pb.inverse() * basis).get_rotation_quaternion())


## Hands on the grappling rope: both while she swings, the one nearer to the
## viewer while she still stands on a platform.
func _hold_rope() -> void:
	if _grip_weight < 0.01:
		return
	var near := 1 if _target_yaw > 0.0 else 0          # the arm on the viewer's side
	var down := (_grip - _rope_to).normalized()
	if _grip_hands == GRIP_BOTH:
		# one hand above the other; the elbows point down and a little forward
		_reach(near, _grip, 0.04, Vector3(-0.5 if near == 1 else 0.5, -0.8, 0.5))
		_reach(1 - near, _grip + down * HAND_GAP, -0.04, Vector3(0.5 if near == 1 else -0.5, -0.8, 0.5))
	else:
		_reach(near, _grip, 0.12, Vector3(-0.4 if near == 1 else 0.4, -1.0, -0.2))


## Moves one arm (0 left, 1 right) so that the palm lies on a point given in
## global pixels. depth: metres towards the viewer.
func _reach(arm: int, to: Vector2, depth: float, pole: Vector3, weight := -1.0) -> void:
	var e := _skeleton.find_bone(ARM_BONES[arm][2])
	if e < 0:
		return
	var local := global_transform.affine_inverse() * to - _sprite.position
	var k := PIXEL_HEIGHT / MODEL_HEIGHT
	var world := Vector3(local.x / k, MODEL_HEIGHT * 0.5 - local.y / k, depth)
	var goal := _skeleton.global_transform.affine_inverse() * world
	goal = _palm(e).lerp(goal, _grip_weight if weight < 0.0 else weight)
	_reach_to(arm, goal, (_skeleton.global_transform.basis.inverse() * (_pivot.global_transform.basis * pole)).normalized())


## Middle of the palm of a hand bone, in the skeleton's own space (cm).
func _palm(hand_bone: int) -> Vector3:
	var hand := _skeleton.get_bone_global_pose(hand_bone)
	return hand.origin + hand.basis.orthonormalized().y * PALM


## Moves one arm so that the palm lies on a point in the skeleton's own space.
## pole_dir: the side the elbow bends to.
func _reach_to(arm: int, goal: Vector3, pole_dir: Vector3) -> void:
	var names: Array = ARM_BONES[arm]
	var a := _skeleton.find_bone(names[0])
	var m := _skeleton.find_bone(names[1])
	var e := _skeleton.find_bone(names[2])
	if a < 0 or m < 0 or e < 0:
		return
	var wrist := goal - (_palm(e) - _skeleton.get_bone_global_pose(e).origin)
	for pass_nr in 6:
		var root := _skeleton.get_bone_global_pose(a).origin
		var elbow := _skeleton.get_bone_global_pose(m).origin
		var l1 := (elbow - root).length()
		var l2 := (_skeleton.get_bone_global_pose(e).origin - elbow).length()
		var span := wrist - root
		var d := clampf(span.length(), absf(l1 - l2) + 0.5, (l1 + l2) * 0.985)
		var dir := span.normalized()
		var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var height := sqrt(maxf(l1 * l1 - along * along, 0.0))
		var side := pole_dir - dir * pole_dir.dot(dir)
		side = side.normalized() if side.length() > 0.001 else dir.cross(Vector3.RIGHT).normalized()
		var joint := root + dir * along + side * height
		_aim(a, elbow - root, joint - root)
		_aim(m, _skeleton.get_bone_global_pose(e).origin - _skeleton.get_bone_global_pose(m).origin,
				root + dir * d - joint)
		wrist += goal - _palm(e)


## Holding still on the hanging rope she is not frozen: she breathes and looks
## about. Her hands stay exactly where they hold the rope.
func _rest_on_rope() -> void:
	if _rope_rest < 0.01:
		return
	var holds := []
	for arm in 2:
		var names: Array = ARM_BONES[arm]
		var root := _skeleton.get_bone_global_pose(_skeleton.find_bone(names[0])).origin
		var elbow := _skeleton.get_bone_global_pose(_skeleton.find_bone(names[1])).origin
		var hand := _skeleton.find_bone(names[2])
		var wrist := _skeleton.get_bone_global_pose(hand).origin
		holds.append([_palm(hand), (elbow - (root + wrist) * 0.5).normalized()])
	var breath := sin(_rest_time * 1.7) * _rope_rest
	_bend("Spine02", 0.022 * breath)
	_bend("Spine01", 0.03 * breath)
	# her eyes wander: mostly up the rope, now and then out towards the viewer
	var to_viewer := -1.0 if _target_yaw > 0.0 else 1.0
	var look := smoothstep(0.2, 0.9, sin(_rest_time * 0.45)) * _rope_rest
	_turn_bone("Head", Vector3.UP, to_viewer * 0.55 * look)
	_bend("Head", 0.2 * look + 0.03 * breath)
	for arm in 2:
		_reach_to(arm, holds[arm][0], holds[arm][1])


## Turns a bone about an axis of the body (x side, y up, z forward).
func _turn_bone(bone: String, axis: Vector3, angle: float) -> void:
	var b := _skeleton.find_bone(bone)
	if b < 0:
		return
	var g := _skeleton.get_bone_global_pose(b).basis.orthonormalized()
	var pb := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(b)).basis.orthonormalized()
	_skeleton.set_bone_pose_rotation(b, (pb.inverse() * (Basis(axis, angle) * g)).get_rotation_quaternion())


## Turns a bone so that the direction it points in becomes another one.
func _aim(bone: int, from: Vector3, to: Vector3) -> void:
	if from.length() < 0.001 or to.length() < 0.001:
		return
	var turn := Quaternion(from.normalized(), to.normalized())
	var g := _skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	var pb := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.orthonormalized()
	_skeleton.set_bone_pose_rotation(bone, (pb.inverse() * (Basis(turn) * g)).get_rotation_quaternion())


## Turns a bone about the body's side axis; positive leans back / bends the knee.
func _bend(bone: String, angle: float) -> void:
	var b := _skeleton.find_bone(bone)
	if b < 0:
		return
	var g := _skeleton.get_bone_global_pose(b).basis.orthonormalized()
	var pb := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(b)).basis.orthonormalized()
	_skeleton.set_bone_pose_rotation(b,
			(pb.inverse() * (Basis(Vector3.RIGHT, angle) * g)).get_rotation_quaternion())


func _hands_height() -> float:
	var top := 0.0
	for b in _hand_bones:
		top = maxf(top, (_skeleton.global_transform * _skeleton.get_bone_global_pose(b)).origin.y)
	return (top + HAND_REACH) * PIXEL_HEIGHT / MODEL_HEIGHT


func _follow_ledge(delta: float, facing: int) -> void:
	var feet := Vector2(0.0, _base_y + PIXEL_HEIGHT * 0.5)      # model origin, relative to the body
	var target := Vector2.ZERO
	var follow := clampf(LEDGE_FOLLOW * delta, 0.0, 1.0)
	if _hand_bones.is_empty():
		pass
	elif _ledge_mode == HANG:
		# lower the figure until the hands lie on the ledge and move it up to the wall
		var corner := _corner - (get_parent() as Node2D).global_position
		target = Vector2(facing * HANG_SHIFT, corner.y + _hands_height() - feet.y)
	elif _ledge_mode == CLIMB:
		# the climb clip is made around the corner of the ledge
		target = _corner - (get_parent() as Node2D).global_position - feet
		follow = 1.0 if _current == "climb" else follow
	_offset = _offset.lerp(target, follow)
	# on the rope the figure hangs in line with it, turning about her hands
	_follow_rope(delta)
	# against a crate she leans far forward with her feet set back, and heaves with every step
	_push = move_toward(_push, 1.0 if _push_on else 0.0, delta / PUSH_TIME)
	if _push == 0.0:
		_push_fix = 0.0
	var lean := _lean
	if _push > 0.0:
		var heave := sin(_push_walk * TAU * 2.0)
		lean += _push_side * (PUSH_LEAN + PUSH_HEAVE * heave) * _push_weight()
	rotation = lean
	# on the rope she turns about her hands, on the ground about her feet
	_lean_pivot = _lean_pivot.lerp(HOOK_HANDS if _swinging else Vector2(0.0, _base_y + PIXEL_HEIGHT * 0.5),
			clampf(LEAN_SPRING * 0.1 * delta, 0.0, 1.0))
	if _on_rope:
		# the hanging rope runs through the body's centre: turn about it, with nothing added
		_lean_pivot = _lean_pivot.lerp(Vector2.ZERO, _rope_hold)
		_offset = _offset.lerp(Vector2.ZERO, _rope_hold)
		_dip *= 1.0 - _rope_hold
		_dip_speed *= 1.0 - _rope_hold
	# the knees give a little when she pushes off, brakes or plants a foot to turn
	_dip_speed += (-_dip * DIP_SPRING - _dip_speed * DIP_DAMP) * delta
	_dip = clampf(_dip + _dip_speed * delta, -2.0, DIP_MAX)
	# on the grappling rope her arms give under load: at the bottom of the
	# swing she hangs stretched out, at the top she pulls herself up a little
	var hang := remap(clampf(_load, 0.2, 2.6), 0.2, 2.6, -HANG_GIVE, HANG_GIVE * 0.4) if _swinging and not _on_rope else 0.0
	_hang_speed += ((hang - _hang) * 140.0 - _hang_speed * 15.0) * delta
	_hang += _hang_speed * delta
	position = _lean_pivot + (Vector2(0.0, _base_y + _dip + _hang) + _offset - _lean_pivot).rotated(lean) \
			+ Vector2(_push_hands.x - _push_side * PUSH_FEET + _push_fix - (get_parent() as Node2D).global_position.x, PUSH_DROP) * _push_weight()
	_place_grip(delta)
	_move_hair(delta)
	_recenter()


## The hair is a weight on a spring behind the head: it trails when she runs,
## is left behind when she starts or turns, and swings on when she stops.
func _move_hair(delta: float) -> void:
	if _head_bone < 0 or delta <= 0.0:
		return
	var joint := _skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone).origin
	var k := PIXEL_HEIGHT / MODEL_HEIGHT
	var head := global_transform * (_sprite.position + Vector2(joint.x, -(joint.y - MODEL_HEIGHT * 0.5)) * k)
	var speed := (head - _head_at) / delta
	if speed.length() > 4000.0:                 # she was put somewhere else: nothing to trail
		speed = Vector2.ZERO
		_head_speed = Vector2.ZERO
	var push := (speed - _head_speed) / delta
	_head_at = head
	_head_speed = speed
	var rest := (-speed * HAIR_TRAIL).limit_length(HAIR_MAX * 0.6)
	_hair_speed += ((rest - _hair) * HAIR_SPRING - _hair_speed * HAIR_DAMP - push * HAIR_LAG) * delta
	_hair = (_hair + _hair_speed * delta).limit_length(HAIR_MAX)


## Hands the hair's sway to the shader, in the skeleton's own space (cm).
func _show_hair() -> void:
	if _head_bone < 0 or _toon_mats.is_empty():
		return
	var head := _skeleton.get_bone_global_pose(_head_bone)
	var local := _hair.rotated(-global_rotation) / (PIXEL_HEIGHT / MODEL_HEIGHT)
	var sway := _skeleton.global_transform.basis.inverse() * Vector3(local.x, -local.y, 0.0)
	for mat in _toon_mats:
		mat.set_shader_parameter("head_pos", head.origin)
		mat.set_shader_parameter("head_inv", head.basis.orthonormalized().inverse())
		mat.set_shader_parameter("hair_sway", sway)


## Decides where the hand holds the grappling rope and how firmly.
func _place_grip(delta: float) -> void:
	var body := (get_parent() as Node2D).global_position
	if _grip_mode == GRIP_BOTH:
		_grip = body + HOOK_HANDS
	elif _grip_mode == GRIP_ONE and _skeleton:
		# held up towards the hook, an easy arm's length from the shoulder
		var near := 1 if _target_yaw > 0.0 else 0
		var joint := _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(ARM_BONES[near][0])).origin
		var k := PIXEL_HEIGHT / MODEL_HEIGHT
		var shoulder := global_transform * (_sprite.position + Vector2(joint.x, -(joint.y - MODEL_HEIGHT * 0.5)) * k)
		var want := shoulder + (_rope_to - shoulder).normalized() * ONE_HAND_REACH
		_grip = want if _grip_hands != GRIP_ONE else _grip.lerp(want, clampf(18.0 * delta, 0.0, 1.0))
	if _grip_mode != GRIP_NONE:
		if _grip_hands != _grip_mode and _grip_hands != GRIP_NONE:
			_grip_weight *= 0.5                     # changing hands: ease in again
		_grip_hands = _grip_mode
		_grip_weight = minf(_grip_weight + delta / GRIP_TIME, 1.0)
	else:
		_grip_weight = maxf(_grip_weight - delta / GRIP_TIME, 0.0)
		if _grip_weight <= 0.0:
			_grip_hands = GRIP_NONE


## The climb moves the body far away from the model origin. Keep it inside the
## small 3D picture by moving model and sprite by the same amount in opposite directions.
func _recenter() -> void:
	var shift := Vector3.ZERO
	if _skeleton and _hips_bone >= 0 and _current == "climb":
		var hips := _pivot.global_transform.basis * (_skeleton.get_bone_global_pose(_hips_bone).origin * 0.01)
		shift = Vector3(hips.x, hips.y - MODEL_HEIGHT * 0.55, 0.0)
	_pivot.position = -shift
	_sprite.position = Vector2(shift.x, -shift.y) * PIXEL_HEIGHT / MODEL_HEIGHT


## anim: idle, run, jump, fall, hang, climb, slide or swing.
## duration: for climb, the time the game takes for the move.
func update_view(anim: String, facing: int, delta: float, duration := 0.0) -> void:
	_target_yaw = PI * 0.5 if facing >= 0 else -PI * 0.5
	# she always turns towards the viewer, never showing her back; quick at
	# first, settling at the end
	var left := absf(_target_yaw - _yaw)
	_yaw = move_toward(_yaw, _target_yaw, (TURN_RATE * (0.35 + left / PI)) * delta)
	_pivot.rotation.y = _yaw * (1.0 - PUSH_TURN * _push_weight())
	_play("idle" if _push_on else anim, duration)      # her legs take the heavy steps themselves
	_follow_ledge(delta, facing)


func _play(anim: String, duration: float) -> void:
	if _anim == null or anim == _current:
		return
	var was_airborne := _current == "fall" or _current == "jump"
	_current = anim
	if not _anim.has_animation("game/" + anim):
		return
	var speed := 1.0
	if (anim == "climb" or anim == "step") and duration > 0.0:
		speed = _anim.get_animation("game/" + anim).length / duration
	if anim == "idle" and was_airborne and _anim.has_animation("game/land"):
		_anim.play("game/land", BLEND["land"])
		_anim.queue("game/idle")
		return
	_anim.play("game/" + anim, BLEND.get(anim, 0.15), speed)
	if anim == "climb":
		_anim.advance(0.0)       # pose and anchor must change in the same frame


func _load_model() -> void:
	var model: Node3D
	if ResourceLoader.exists(MODEL_PATH):
		var packed := load(MODEL_PATH) as PackedScene
		if packed:
			model = packed.instantiate() as Node3D
	if model:
		has_model = true
		_pivot.add_child(model)
		# rigged models come in metres with the feet at the origin; only fit static ones
		if model.find_children("*", "Skeleton3D", true, false).is_empty():
			_fit(model)
		_anim = _find_anim(model)
		if _anim:
			_anim.mixer_applied.connect(_after_pose)
		var skeletons := model.find_children("*", "Skeleton3D", true, false)
		if not skeletons.is_empty():
			_skeleton = skeletons[0] as Skeleton3D
			_hips_bone = _skeleton.find_bone("Hips")
			_head_bone = _skeleton.find_bone("Head")
			for bone_name in ["LeftHand", "RightHand"]:
				var b := _skeleton.find_bone(bone_name)
				if b >= 0:
					_hand_bones.append(b)
		_load_anims()
	else:
		model = _stand_in()
		_pivot.add_child(model)
	_apply_toon(model)


func _load_anims() -> void:
	if _anim == null:
		return
	var lib := AnimationLibrary.new()
	for clip_name: String in CLIPS:
		var path := "%s/%s.res" % [ANIM_DIR, clip_name]
		if ResourceLoader.exists(path):
			lib.add_animation(clip_name, load(path))
	_anim.add_animation_library("game", lib)


## Scales the model to MODEL_HEIGHT and puts its feet on the ground.
func _fit(model: Node3D) -> void:
	var box := AABB()
	var first := true
	for mesh in _meshes(model):
		var b: AABB = mesh.global_transform * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first or box.size.y <= 0.0:
		return
	var s := MODEL_HEIGHT / box.size.y
	model.scale *= s
	model.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z) * s


func _meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root)
	for child in root.get_children():
		out.append_array(_meshes(child))
	return out


func _find_anim(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := _find_anim(child)
		if found:
			return found
	return null


func _apply_toon(root: Node) -> void:
	for mesh in _meshes(root):
		if mesh.mesh == null:
			continue
		for i in mesh.mesh.get_surface_count():
			var src := mesh.get_active_material(i) as BaseMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if src:
				mat.set_shader_parameter("albedo", src.albedo_color)
				if src.albedo_texture:
					mat.set_shader_parameter("albedo_tex", src.albedo_texture)
					mat.set_shader_parameter("use_texture", true)
			if OUTLINE_ENABLED:
				var line := ShaderMaterial.new()
				line.shader = OUTLINE
				mat.next_pass = line
			mesh.set_surface_override_material(i, mat)
			_toon_mats.append(mat)


## Simple figure from basic shapes, used until the real model exists.
func _stand_in() -> Node3D:
	var root := Node3D.new()
	var skin := Color(0.85, 0.62, 0.45)
	var teal := Color(0.16, 0.42, 0.50)
	var sand := Color(0.86, 0.79, 0.62)
	var boot := Color(0.36, 0.22, 0.14)
	var hair := Color(0.92, 0.93, 0.95)
	_part(root, _capsule(0.07, 0.42), Vector3(-0.09, 0.67, 0.0), skin)
	_part(root, _capsule(0.07, 0.42), Vector3(0.09, 0.67, 0.0), skin)
	_part(root, _capsule(0.075, 0.44), Vector3(-0.09, 0.24, 0.0), boot)
	_part(root, _capsule(0.075, 0.44), Vector3(0.09, 0.24, 0.0), boot)
	_part(root, _capsule(0.15, 0.34), Vector3(0.0, 0.93, 0.0), sand)
	_part(root, _capsule(0.12, 0.30), Vector3(0.0, 1.13, 0.0), skin)
	_part(root, _capsule(0.15, 0.34), Vector3(0.0, 1.30, 0.0), teal)
	_part(root, _capsule(0.045, 0.56), Vector3(-0.21, 1.14, 0.0), skin)
	_part(root, _capsule(0.045, 0.56), Vector3(0.21, 1.14, 0.0), skin)
	var head := SphereMesh.new()
	head.radius = 0.12
	head.height = 0.25
	_part(root, head, Vector3(0.0, 1.57, 0.0), skin)
	var cap := SphereMesh.new()
	cap.radius = 0.135
	cap.height = 0.24
	_part(root, cap, Vector3(0.0, 1.61, -0.03), hair)
	return root


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	return m


func _part(root: Node3D, mesh: Mesh, at: Vector3, colour: Color) -> void:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	inst.material_override = null
	mesh.surface_set_material(0, mat)
	root.add_child(inst)
