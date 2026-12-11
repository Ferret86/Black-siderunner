extends SceneTree
## Builds the pull-up onto a ledge ("climb") by hand, because the bought library
## has no such move. Hands and feet are placed with two-bone IK, the body follows
## a keyed path: dip, pull, change grip, press up, knee on the ledge, stand up.
## Run: godot --headless --path game -s tools/make_climb.gd -- <folder with hang.glb and idle.glb>
##
## Space: centimetres, y up, z forward. The origin is the corner of the ledge:
## y = 0 is the top of the ledge, z = 0 the face of the wall.

const OUT := "res://art/heroine/anims/climb.res"
const LENGTH := 1.85
const FPS := 30.0
const HANG_ORIGIN := Vector3(0.0, -197.75, -9.6)   # where the hanging figure's feet origin sits
const STAND_Z := 29.5                              # where she stands at the end
const ARMS := [["LeftArm", "LeftForeArm", "LeftHand"], ["RightArm", "RightForeArm", "RightHand"]]
const LEGS := [["LeftUpLeg", "LeftLeg", "LeftFoot"], ["RightUpLeg", "RightLeg", "RightFoot"]]

var sk: Skeleton3D
var hang := {}      # bone index -> Quaternion (local) in the hanging pose
var idle := {}
var hang_hips: Vector3
var idle_hips: Vector3


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("pass the folder that holds hang.glb and idle.glb")
		quit(1)
		return
	var paths := {}
	var idle_scene := _load(args[0].path_join("idle.glb"))
	_pose_from(idle_scene, idle, paths)
	idle_hips = sk.get_bone_pose_position(sk.find_bone("Hips"))
	var idle_wrists := [_pos("LeftHand"), _pos("RightHand")]
	var idle_ankles := [_pos("LeftFoot"), _pos("RightFoot")]
	var scene := _load(args[0].path_join("hang.glb"))
	_pose_from(scene, hang, paths)
	hang_hips = sk.get_bone_pose_position(sk.find_bone("Hips"))
	var wrists := [_pos("LeftHand") + HANG_ORIGIN, _pos("RightHand") + HANG_ORIGIN]
	var ankles := [_pos("LeftFoot") + HANG_ORIGIN, _pos("RightFoot") + HANG_ORIGIN]
	var end := Vector3(0, 0, STAND_Z)

	# --- the keyed path -------------------------------------------------
	var h0 := hang_hips + HANG_ORIGIN
	var hips_keys := [
		[0.00, h0], [0.12, h0 + Vector3(0, -3, -2)], [0.30, Vector3(h0.x, -62, -15)],
		[0.46, Vector3(0, -32, -14)], [0.58, Vector3(0, -16, -14)], [0.76, Vector3(0, 6, -13)],
		[1.10, Vector3(0, 20, -5)], [1.45, Vector3(0, 58, 15)], [LENGTH, idle_hips + end]]
	var pitch_keys := [[0.0, 0.0], [0.12, -5.0], [0.46, 4.0], [0.76, 30.0], [1.10, 55.0],
		[1.45, 35.0], [LENGTH, 0.0]]
	var hand_keys := []
	for s in 2:
		var x: float = wrists[s].x
		var d := 0.0 if s == 0 else 0.07          # the right hand follows a moment later
		hand_keys.append([[0.0, wrists[s]], [0.44 + d, wrists[s]],
			[0.50 + d, Vector3(x, 9, 8)], [0.56 + d, Vector3(x, 4, 20)], [1.12 + d, Vector3(x, 4, 20)],
			[1.32 + d, Vector3(x, 45, 36)], [LENGTH, idle_wrists[s] + end]])
	var la: Vector3 = ankles[0]
	var ra: Vector3 = ankles[1]
	# the legs hang behind the body while she pulls, then come up one after the other
	var foot_keys := [
		[[0.0, la], [0.12, la + Vector3(0, 2, -8)], [0.30, Vector3(la.x, -136, -20)],
			[0.46, Vector3(la.x, -106, -19)], [0.60, Vector3(la.x, -92, -20)], [0.76, Vector3(la.x, -70, -20)],
			[1.10, Vector3(la.x, -52, -21)], [1.28, Vector3(la.x, -10, -18)], [1.38, Vector3(la.x, 19, -12)],
			[1.47, Vector3(la.x, 17, 24)], [1.62, idle_ankles[0] + end + Vector3(0, 2, -5)],
			[LENGTH, idle_ankles[0] + end]],
		[[0.0, ra], [0.12, ra + Vector3(0, 3, -11)], [0.30, Vector3(ra.x, -128, -18)],
			[0.46, Vector3(ra.x, -100, -21)], [0.60, Vector3(ra.x, -84, -19)], [0.76, Vector3(ra.x, -62, -20)],
			[0.88, Vector3(ra.x, -30, -19)], [0.98, Vector3(ra.x - 3, 10, -15)], [1.04, Vector3(ra.x - 5, 18, -8)],
			[1.12, Vector3(ra.x - 6, 14, 4)], [1.62, idle_ankles[1] + end + Vector3(-3, 0, 2)],
			[LENGTH, idle_ankles[1] + end]]]

	# --- bake -----------------------------------------------------------
	var out := Animation.new()
	out.length = LENGTH
	var rot_track := {}
	for b: int in hang:
		var t := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, paths[b])
		rot_track[b] = t
	var hips := sk.find_bone("Hips")
	var pos_track := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(pos_track, paths[hips])
	var limb := {}                      # limb bones keep their solved pose from frame to frame
	for chain in ARMS + LEGS:
		for i in 2:
			var b := sk.find_bone(chain[i])
			limb[b] = hang[b]
	var steps := int(round(LENGTH * FPS))
	for i in steps + 1:
		var t := float(i) / FPS
		var to_idle := smoothstep(0.5, LENGTH, t)
		for b: int in hang:
			if not limb.has(b):
				sk.set_bone_pose_rotation(b, (hang[b] as Quaternion).slerp(idle[b], to_idle))
		for b: int in limb:
			sk.set_bone_pose_rotation(b, limb[b])
		sk.set_bone_pose_position(hips, _key(hips_keys, t))
		var pitch := deg_to_rad(_key(pitch_keys, t))
		_turn(hips, Quaternion(Vector3.RIGHT, pitch * 0.55))
		for n in ["Spine02", "Spine01", "Spine"]:
			_turn(sk.find_bone(n), Quaternion(Vector3.RIGHT, pitch * 0.15))
		_turn(sk.find_bone("neck"), Quaternion(Vector3.RIGHT, -pitch * 0.35))
		_turn(sk.find_bone("Head"), Quaternion(Vector3.RIGHT, -pitch * 0.35))
		for s in 2:
			var side := 1.0 if s == 0 else -1.0
			_place(ARMS[s], limb, _key(hand_keys[s], t), Vector3(side * 0.5, -0.6, -0.8),
					smoothstep(0.46, 0.8, t))
			_place(LEGS[s], limb, _key(foot_keys[s], t), Vector3(side * 0.2, 0.3, 1.0),   # knees bend forward
					smoothstep(0.0, 0.3, t))
		var settle := smoothstep(1.6, LENGTH, t)      # end exactly in the standing pose
		for b: int in hang:
			var q := sk.get_bone_pose_rotation(b)
			if limb.has(b):
				q = q.slerp(idle[b], settle)
			out.rotation_track_insert_key(rot_track[b], t, q)
		out.position_track_insert_key(pos_track, t, sk.get_bone_pose_position(hips))
	out.loop_mode = Animation.LOOP_NONE
	out.resource_name = "climb"
	var err := ResourceSaver.save(out, OUT)
	print("climb  %.2fs  %s" % [out.length, "ok" if err == OK else "FAILED"])
	idle_scene.free()
	scene.free()
	quit()


func _load(path: String) -> Node:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_error("cannot read " + path)
		return null
	return doc.generate_scene(state)


## Puts the skeleton of this scene into the first frame of its clip and notes the pose.
func _pose_from(scene: Node, into: Dictionary, paths: Dictionary) -> void:
	sk = scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player := scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var a := player.get_animation(player.get_animation_list()[0])
	for t in a.get_track_count():
		var path := a.track_get_path(t)
		var b := sk.find_bone(String(path).get_slice(":", 1))
		if b < 0:
			continue
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			sk.set_bone_pose_rotation(b, a.rotation_track_interpolate(t, 0.0))
			paths[b] = path
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			sk.set_bone_pose_position(b, a.position_track_interpolate(t, 0.0))
	for b in sk.get_bone_count():
		if paths.has(b):
			into[b] = sk.get_bone_pose_rotation(b)


## Global bone pose, worked out here: the skeleton is not in a scene and would
## hand back stale values.
func _g(b: int) -> Transform3D:
	var xf := Transform3D(Basis(sk.get_bone_pose_rotation(b)), sk.get_bone_pose_position(b))
	var parent := sk.get_bone_parent(b)
	return xf if parent < 0 else _g(parent) * xf


func _pos(bone: String) -> Vector3:
	return _g(sk.find_bone(bone)).origin


## Smooth curve through keys of [time, value] (Catmull-Rom, flat at both ends).
func _key(keys: Array, t: float) -> Variant:
	if t <= keys[0][0]:
		return keys[0][1]
	for i in range(keys.size() - 1):
		var t0: float = keys[i][0]
		var t1: float = keys[i + 1][0]
		if t <= t1:
			var p0: Variant = keys[i][1]
			var p1: Variant = keys[i + 1][1]
			var m0: Variant = p0 * 0.0
			var m1: Variant = p0 * 0.0
			if i > 0:
				m0 = (p1 - keys[i - 1][1]) / (t1 - keys[i - 1][0])
			if i + 2 < keys.size():
				m1 = (keys[i + 2][1] - p0) / (keys[i + 2][0] - t0)
			var d := t1 - t0
			var u := (t - t0) / d
			var u2 := u * u
			var u3 := u2 * u
			return p0 * (2 * u3 - 3 * u2 + 1) + m0 * ((u3 - 2 * u2 + u) * d) \
					+ p1 * (-2 * u3 + 3 * u2) + m1 * ((u3 - u2) * d)
	return keys[-1][1]


## Turns a bone by a rotation given in skeleton space.
func _turn(b: int, q: Quaternion) -> void:
	var g := _g(b).basis.orthonormalized()
	var parent := sk.get_bone_parent(b)
	var pb := Basis.IDENTITY
	if parent >= 0:
		pb = _g(parent).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, (pb.inverse() * (Basis(q) * g)).get_rotation_quaternion())


func _aim(b: int, child: int, dir: Vector3) -> void:
	var now := _g(child).origin - _g(b).origin
	if now.length() < 0.001 or dir.length() < 0.001:
		return
	_turn(b, Quaternion(now.normalized(), dir.normalized()))


## Places a limb. Reaching step by step from the hanging pose keeps the start
## smooth but leaves the limb twisted; reaching from the standing pose has the
## right twist for the end. standing = 0..1 mixes the two.
func _place(chain: Array, state: Dictionary, target: Vector3, pole: Vector3, standing: float) -> void:
	var a := sk.find_bone(chain[0])
	var m := sk.find_bone(chain[1])
	_reach(chain, target, pole)                     # the bones hold last frame's stepwise pose
	state[a] = sk.get_bone_pose_rotation(a)
	state[m] = sk.get_bone_pose_rotation(m)
	if standing <= 0.0:
		return
	sk.set_bone_pose_rotation(a, idle[a])
	sk.set_bone_pose_rotation(m, idle[m])
	_reach(chain, target, pole)
	sk.set_bone_pose_rotation(a, (state[a] as Quaternion).slerp(sk.get_bone_pose_rotation(a), standing))
	sk.set_bone_pose_rotation(m, (state[m] as Quaternion).slerp(sk.get_bone_pose_rotation(m), standing))
	_reach(chain, target, pole)


## Two-bone IK: the end of the chain goes to target, the middle joint bends towards pole.
func _reach(chain: Array, target: Vector3, pole: Vector3) -> void:
	var a := sk.find_bone(chain[0])
	var m := sk.find_bone(chain[1])
	var e := sk.find_bone(chain[2])
	var root := _g(a).origin
	var l1 := (_g(m).origin - root).length()
	var l2 := (_g(e).origin - _g(m).origin).length()
	var to := target - root
	var d := clampf(to.length(), absf(l1 - l2) + 0.5, l1 + l2 - 0.3)
	var dir := to.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var side := (pole - dir * pole.dot(dir)).normalized()
	var joint := root + dir * along + side * h
	_aim(a, m, joint - root)
	_aim(m, e, root + dir * d - joint)
