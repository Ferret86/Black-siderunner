extends SceneTree
## Builds the pull-up onto a ledge ("climb") by hand, because the bought library
## has no such move. Hands and feet are placed with two-bone IK, the body follows
## a keyed path: dip, pull, change grip, press up, knee on the ledge, stand up.
## Run: godot --headless --path game -s tools/make_climb.gd -- <folder with hang.glb and idle.glb>
##
## Space: centimetres, y up, z forward. The origin is the corner of the ledge:
## y = 0 is the top of the ledge, z = 0 the face of the wall.

const OUT := "res://art/heroine/anims/climb.res"
const LENGTH := 1.85                               # length of the keyed story below
## The keys below were timed too fast. The clip plays them stretched:
## pairs of [clip time, story time].
const PACE := [[0.0, 0.0], [0.3, 0.24], [1.25, 0.76], [2.4, 1.85]]
const CLIP_LENGTH := 2.4
const FPS := 30.0
const HANG_ORIGIN := Vector3(0.0, -197.75, -9.6)   # where the hanging figure's feet origin sits
const STAND_Z := 29.5                              # where she stands at the end
const ARMS := [["LeftArm", "LeftForeArm", "LeftHand"], ["RightArm", "RightForeArm", "RightHand"]]
const TOES := ["LeftToeBase", "RightToeBase"]
const ROPE_FOOT_APART := 4.5          # cm from the rope to the middle of each foot
const LEGS := [["LeftUpLeg", "LeftLeg", "LeftFoot"], ["RightUpLeg", "RightLeg", "RightFoot"]]

var sk: Skeleton3D
var hang := {}      # bone index -> Quaternion (local) in the hanging pose
var idle := {}
var hang_ref := {}  # first bone of a limb -> how its bones sit in the bend plane (see _limb_ref)
var idle_ref := {}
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
	for chain in ARMS + LEGS:
		idle_ref[chain[0]] = _limb_ref(chain)
	var scene := _load(args[0].path_join("hang.glb"))
	_pose_from(scene, hang, paths)
	hang_hips = sk.get_bone_pose_position(sk.find_bone("Hips"))
	var wrists := [_pos("LeftHand") + HANG_ORIGIN, _pos("RightHand") + HANG_ORIGIN]
	var ankles := [_pos("LeftFoot") + HANG_ORIGIN, _pos("RightFoot") + HANG_ORIGIN]
	for chain in ARMS + LEGS:
		hang_ref[chain[0]] = _limb_ref(chain)
	var end := Vector3(0, 0, STAND_Z)

	# --- the keyed path -------------------------------------------------
	var h0 := hang_hips + HANG_ORIGIN
	var hips_keys := [
		[0.00, h0], [0.14, h0 + Vector3(0, -1, -3)], [0.24, h0 + Vector3(0, 4, -3)], [0.34, Vector3(h0.x, -64, -15)],
		[0.46, Vector3(0, -32, -14)], [0.58, Vector3(0, -16, -14)], [0.76, Vector3(0, 4, -13)],
		[1.10, Vector3(0, 16, -5)], [1.45, Vector3(0, 58, 15)], [LENGTH, idle_hips + end]]
	var pitch_keys := [[0.0, 0.0], [0.12, -5.0], [0.46, 4.0], [0.76, 30.0], [1.10, 55.0],
		[1.45, 35.0], [LENGTH, 0.0]]
	var hand_keys := []
	for s in 2:
		var x: float = wrists[s].x
		var d := 0.0 if s == 0 else 0.10          # the right hand follows a moment later
		hand_keys.append([[0.0, wrists[s]], [0.42 + d, wrists[s]],
			[0.53 + d, Vector3(x, 11, 8)], [0.64 + d, Vector3(x, 5, 20)], [1.10 + d, Vector3(x, 5, 20)],
			[1.36 + d, Vector3(x, 46, 36)], [LENGTH, idle_wrists[s] + end]])
	var la: Vector3 = ankles[0]
	var ra: Vector3 = ankles[1]
	# the legs hang behind the body while she pulls, then come up one after the other
	var foot_keys := [
		[[0.0, la], [0.12, la + Vector3(0, 2, -8)], [0.30, Vector3(la.x, -136, -20)],
			[0.46, Vector3(la.x, -106, -19)], [0.60, Vector3(la.x, -92, -20)], [0.76, Vector3(la.x, -70, -20)],
			[1.10, Vector3(la.x, -52, -21)], [1.28, Vector3(la.x + 6, -10, -18)], [1.38, Vector3(la.x + 8, 19, -10)],
			[1.47, Vector3(la.x + 4, 17, 24)], [1.62, idle_ankles[0] + end + Vector3(0, 2, -5)],
			[LENGTH, idle_ankles[0] + end]],
		[[0.0, ra], [0.12, ra + Vector3(0, 3, -11)], [0.30, Vector3(ra.x, -128, -18)],
			[0.46, Vector3(ra.x, -100, -21)], [0.60, Vector3(ra.x, -84, -19)], [0.76, Vector3(ra.x, -62, -20)],
			[0.88, Vector3(ra.x - 10, -34, -20)], [0.97, Vector3(ra.x - 24, -4, -17)], [1.04, Vector3(ra.x - 24, 16, -8)],
			[1.12, Vector3(ra.x - 8, 14, 4)], [1.62, idle_ankles[1] + end + Vector3(-3, 0, 2)],
			[LENGTH, idle_ankles[1] + end]]]

	# --- bake -----------------------------------------------------------
	var out := Animation.new()
	out.length = CLIP_LENGTH
	var rot_track := {}
	for b: int in hang:
		var t := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, paths[b])
		rot_track[b] = t
	var hips := sk.find_bone("Hips")
	var pos_track := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(pos_track, paths[hips])
	var limb := {}                      # the bones that are placed by IK
	for chain in ARMS + LEGS:
		for i in 2:
			var b := sk.find_bone(chain[i])
			limb[b] = hang[b]
	var steps := int(round(CLIP_LENGTH * FPS))
	for i in steps + 1:
		var t := _story_time(float(i) / FPS)
		var to_idle := smoothstep(0.5, LENGTH, t)
		for b: int in hang:
			if not limb.has(b):
				sk.set_bone_pose_rotation(b, (hang[b] as Quaternion).slerp(idle[b], to_idle))
		sk.set_bone_pose_position(hips, _key(hips_keys, t))
		var pitch := deg_to_rad(_key(pitch_keys, t))
		_turn(hips, Quaternion(Vector3.RIGHT, pitch * 0.55))
		for n in ["Spine02", "Spine01", "Spine"]:
			_turn(sk.find_bone(n), Quaternion(Vector3.RIGHT, pitch * 0.15))
		_turn(sk.find_bone("neck"), Quaternion(Vector3.RIGHT, -pitch * 0.35))
		_turn(sk.find_bone("Head"), Quaternion(Vector3.RIGHT, -pitch * 0.35))
		var from_hang := smoothstep(0.05, 0.35, t)
		var to_stand := smoothstep(1.35, LENGTH, t)
		for s in 2:
			var side := 1.0 if s == 0 else -1.0
			# elbows point back and down; never quite straight, a locked elbow snaps when it bends
			_place(ARMS[s], _key(hand_keys[s], t), Vector3(side * 0.5, -0.6, -0.8),
					from_hang, to_stand, smoothstep(0.46, 0.85, t), 0.97)
			# knees bend forward
			# ... except while a leg is lifted over the edge: there the foot passes
			# close to the hip, and the leg swings out to the side with the knee up
			# (only the right leg; the left follows when the hips are already high)
			var lifted := 0.0 if s == 0 else smoothstep(0.78, 0.92, t) * (1.0 - smoothstep(1.12, 1.3, t))
			_place(LEGS[s], _key(foot_keys[s], t), Vector3(side * 0.2, 0.3, 1.0).lerp(Vector3(side * 0.1, 1.0, 0.1), lifted),
					from_hang, to_stand, smoothstep(0.0, 0.4, t), 0.995)
		var settle := smoothstep(1.6, LENGTH, t)      # end exactly in the standing pose
		for b: int in hang:
			var q := sk.get_bone_pose_rotation(b)
			if limb.has(b):
				q = q.slerp(idle[b], settle)
			out.rotation_track_insert_key(rot_track[b], float(i) / FPS, q)
		out.position_track_insert_key(pos_track, float(i) / FPS, sk.get_bone_pose_position(hips))
	out.loop_mode = Animation.LOOP_NONE
	out.resource_name = "climb"
	var err := ResourceSaver.save(out, OUT)
	print("climb  %.2fs  %s" % [out.length, "ok" if err == OK else "FAILED"])
	_make_step(paths)
	_make_rope(paths)
	idle_scene.free()
	scene.free()
	quit()


# ------------------------------------------------------------------ rope
## Climbing a hanging rope, as a loop. The rope runs straight up through the
## model's origin. One cycle lifts her by ROPE_STRIDE: a gripping hand or foot
## moves down with the rope at exactly that pace, so it never slides (player.gd
## moves her by the same amount per cycle). Each hand grips for most of the cycle
## and then reaches up; the feet clamp the rope, push, and are drawn up twice per cycle.
const ROPE_OUT := "res://art/heroine/anims/rope.res"
const ROPE_CYCLE := 1.0
const ROPE_STRIDE := 62.0                 # centimetres per cycle, as in player.gd
const ROPE_HAND_TOP := 148.0              # height of the palm at the end of a reach
const ROPE_HAND_GRIP := 0.62              # share of the cycle a hand holds on
const ROPE_FOOT_TOP := 34.0
const ROPE_FOOT_GRIP := 0.6


func _make_rope(paths: Dictionary) -> void:
	var out := Animation.new()
	out.length = ROPE_CYCLE
	var rot_track := {}
	for b: int in paths:
		var t := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, paths[b])
		rot_track[b] = t
	var hips := sk.find_bone("Hips")
	var pos_track := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(pos_track, paths[hips])
	var steps := 60
	var worst_palm := 0.0
	var worst_foot := 0.0
	for b: int in idle:
		sk.set_bone_pose_rotation(b, idle[b])
	var foot_rest := []
	for s in 2:
		foot_rest.append(_g(sk.find_bone(LEGS[s][2])).basis.orthonormalized())
	for i in steps + 1:
		var phase := float(i) / steps
		var turn := phase * TAU
		for b: int in idle:
			sk.set_bone_pose_rotation(b, idle[b])
		# the body hangs a little behind the rope, rises with each pull and sways
		# towards the hand that carries her
		sk.set_bone_pose_position(hips, Vector3(1.5 * sin(turn), 84.0 + 2.5 * sin(turn * 2.0 - 0.6), -33.0))
		_turn(hips, Quaternion(Vector3.UP, deg_to_rad(4.0) * sin(turn)) * Quaternion(Vector3.RIGHT, deg_to_rad(5.0)))
		for n in ["Spine02", "Spine01"]:
			_turn(sk.find_bone(n), Quaternion(Vector3.UP, deg_to_rad(5.0) * sin(turn))
					* Quaternion(Vector3.RIGHT, deg_to_rad(2.0 + 2.5 * sin(turn * 2.0))))
		# she looks up the rope, a bit more while a hand reaches
		_turn(sk.find_bone("Head"), Quaternion(Vector3.RIGHT, deg_to_rad(-24.0 - 6.0 * sin(turn * 2.0 + 1.0))))
		for s in 2:
			var side := 1.0 if s == 0 else -1.0
			var hand_phase := fposmod(phase + 0.5 * s, 1.0)
			# where the middle of the palm has to be: on the rope while it grips,
			# a little off it while the open hand reaches up
			var grip := Vector3(0.0, ROPE_HAND_TOP - ROPE_STRIDE * hand_phase, 0.0)
			if hand_phase > ROPE_HAND_GRIP:
				var reach := smoothstep(0.0, 1.0, (hand_phase - ROPE_HAND_GRIP) / (1.0 - ROPE_HAND_GRIP))
				var low := ROPE_HAND_TOP - ROPE_STRIDE * ROPE_HAND_GRIP
				# the open hand slides up along the rope, it never leaves it
				grip = Vector3(side * 3.0 * sin(reach * PI), lerpf(low, ROPE_HAND_TOP, reach), 0.0)
			var elbow := Vector3(side * 0.9, -0.6, -0.25)
			var wrist := grip + Vector3(side * 3.0, -6.0, -5.0)
			for pass_nr in 5:
				_place(ARMS[s], wrist, elbow, 1.0, 0.0, 1.0, 0.97)
				wrist += grip - _palm(s)
			_place(ARMS[s], wrist, elbow, 1.0, 0.0, 1.0, 0.97)
			if hand_phase <= ROPE_HAND_GRIP:
				worst_palm = maxf(worst_palm, (_palm(s) - grip).length())
			var foot_phase := fposmod(phase * 2.0 + 0.25 + 0.06 * s, 1.0)
			# the rope runs between the boots: the middle of each foot, halfway
			# from ankle to toes, sits right beside it
			var hold := Vector3(side * ROPE_FOOT_APART, ROPE_FOOT_TOP - 0.5 * ROPE_STRIDE * foot_phase - 5.0 * s, 0.0)
			if foot_phase > ROPE_FOOT_GRIP:
				var draw := smoothstep(0.0, 1.0, (foot_phase - ROPE_FOOT_GRIP) / (1.0 - ROPE_FOOT_GRIP))
				var low := ROPE_FOOT_TOP - 0.5 * ROPE_STRIDE * ROPE_FOOT_GRIP - 5.0 * s
				hold.y = lerpf(low, ROPE_FOOT_TOP - 5.0 * s, draw)
			var foot := sk.find_bone(LEGS[s][2])
			var toes := sk.find_bone(TOES[s])
			var ankle := hold
			for pass_nr in 4:
				_place(LEGS[s], ankle, Vector3(side * 0.75, 0.1, 1.0), 1.0, 0.0, 1.0, 0.98)
				# toes point down along the rope, always at the same angle
				var parent := _g(sk.get_bone_parent(foot)).basis.orthonormalized()
				sk.set_bone_pose_rotation(foot, (parent.inverse() * (Basis(Vector3.RIGHT, deg_to_rad(35.0))
						* foot_rest[s])).get_rotation_quaternion())
				var middle := (_g(foot).origin + _g(toes).origin) * 0.5
				ankle.x += hold.x - middle.x
				ankle.z += hold.z - middle.z
				if pass_nr == 3:
					worst_foot = maxf(worst_foot, Vector2(hold.x - middle.x, hold.z - middle.z).length())
		for b: int in paths:
			out.rotation_track_insert_key(rot_track[b], phase * ROPE_CYCLE, sk.get_bone_pose_rotation(b))
		out.position_track_insert_key(pos_track, phase * ROPE_CYCLE, sk.get_bone_pose_position(hips))
	# pin every joint's place in its parent too: other clips leave the limbs a
	# touch longer or shorter, and hands and feet would then miss the rope
	for b: int in paths:
		if b == hips:
			continue
		var t := out.add_track(Animation.TYPE_POSITION_3D)
		out.track_set_path(t, paths[b])
		out.position_track_insert_key(t, 0.0, sk.get_bone_pose_position(b))
		out.position_track_insert_key(t, ROPE_CYCLE, sk.get_bone_pose_position(b))
	out.loop_mode = Animation.LOOP_LINEAR
	out.resource_name = "rope"
	var err := ResourceSaver.save(out, ROPE_OUT)
	print("rope  %.2fs  %s   gripping palms at most %.1f cm off the rope, feet %.1f cm" % [out.length,
			"ok" if err == OK else "FAILED", worst_palm, worst_foot])


## Middle of the palm of hand s (0 left, 1 right).
func _palm(s: int) -> Vector3:
	var hand := _g(sk.find_bone(ARMS[s][2]))
	return hand.origin + hand.basis.orthonormalized().y * 7.0


# ------------------------------------------------------------------ step
## The stride up a low step, taken at a run: the lead foot is set high onto the
## step, the body is pushed up over it, the other leg swings through. Arms and
## back keep running. The body follows the path the game moves it along
## (player.gd, STEP_*), so the planted feet stay where they are.
const STEP_OUT := "res://art/heroine/anims/step.res"
const STEP_TIME := 0.74
const STEP_FPS := 60.0
const PX := 150.0 / 170.0                 # game pixels per centimetre
const STEP_HEIGHT := 64.0 / PX            # the clip is made for a 64 px step
const STEP_START := -80.0 / PX            # body centre in front of the step when the stride starts
const STEP_ADVANCE := 112.0 / PX
const ANKLE := 13.5                       # height of the ankle joint when the foot stands


func _make_step(paths: Dictionary) -> void:
	var run := load("res://art/heroine/anims/run.res") as Animation
	if run == null:
		print("step: run.res missing, run tools/extract_anims.gd first")
		return
	# The stride ends late in the left foot's stance, the foot a little behind the body,
	# and covers 0.4 of a run cycle: on the way in the left foot is swinging forward.
	var end_t := 0.0
	var best := 1e9
	for i in 80:
		_apply(run, run.length * i / 80.0)
		var f := _pos("LeftFoot")
		_apply(run, run.length * (i + 1) / 80.0)
		var moving_back := _pos("LeftFoot").z < f.z
		var miss := absf(f.z + 26.0) + (0.0 if moving_back else 1000.0)
		if miss < best:
			best = miss
			end_t = run.length * i / 80.0
	var run_span := run.length * 0.75
	var rear_t := fposmod(end_t - run_span, run.length)
	_apply(run, rear_t)
	var body0 := _step_body(0.0)
	var l0 := _pos("LeftFoot") + body0
	var r0 := _pos("RightFoot") + body0
	_apply(run, end_t)
	var body1 := _step_body(1.0)
	var l1 := _pos("LeftFoot") + body1
	var r1 := _pos("RightFoot") + body1
	var ground := -STEP_HEIGHT + ANKLE
	# The run can be in any phase when the step begins. Start with the feet close under
	# her, the left one just lifted, so that no leg has to snap forward from far behind.
	l0 = Vector3(l0.x, ground + 14.0, body0.z - 8.0)
	r0 = Vector3(r0.x, ground, body0.z + 20.0)
	var plant := l1.z                      # the foot stays where it is set down until the end
	print("step  left foot in %s  planted at z=%.0f  out %s   right in %s out %s" % [l0, plant, l1, r0, r1])
	# the left foot is lifted in plain sight and set down right at the edge
	var lead := [[0.0, l0], [0.2, Vector3(l0.x, ANKLE + 8, plant - 22)],
		[0.35, Vector3(l0.x, ANKLE, plant)], [1.0, Vector3(l1.x, ANKLE, plant)]]
	# the right foot carries her until the body has passed it, then swings up after her
	var off := 0.0
	while off < 0.4 and _step_body(off).z - r0.z < 26.0:
		off += 0.01
	off = maxf(off, 0.06)
	print("step  right foot leaves the ground at %.2f" % off)
	var trail := [[0.0, r0], [off * 0.5, Vector3(r0.x, ground, r0.z)], [off, Vector3(r0.x, ground + 3, r0.z)],
		[off + 0.2, Vector3(r0.x, ground + 36, r0.z + 30)], [0.82, Vector3(r0.x, ANKLE + 14, -4)], [1.0, r1]]

	var out := Animation.new()
	out.length = STEP_TIME
	var rot_track := {}
	for b: int in paths:
		var t := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, paths[b])
		rot_track[b] = t
	var hips := sk.find_bone("Hips")
	var pos_track := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(pos_track, paths[hips])
	# The run twists the trunk with every stride. On a back bent as far as here that twist
	# lifts one shoulder out of the silhouette, so the trunk is held at the stride's average.
	var trunk := ["Hips", "Spine02", "Spine01", "neck", "LeftShoulder", "RightShoulder"]
	var level := {}
	for n: String in trunk:
		var sum := Vector4.ZERO
		var first := Quaternion.IDENTITY
		for k in 24:
			_apply(run, run.length * k / 24.0)
			var q := sk.get_bone_pose_rotation(sk.find_bone(n))
			if k == 0:
				first = q
			elif q.dot(first) < 0.0:
				q = -q
			sum += Vector4(q.x, q.y, q.z, q.w)
		level[n] = Quaternion(sum.x, sum.y, sum.z, sum.w).normalized()
	var steps := int(round(STEP_TIME * STEP_FPS))
	for i in steps + 1:
		var u := float(i) / steps
		_apply(run, fposmod(rear_t + run_span * u, run.length))
		var steady := smoothstep(0.08, 0.32, u) * (1.0 - smoothstep(0.72, 0.96, u))
		for n: String in trunk:
			var bone := sk.find_bone(n)
			sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(level[n], steady))
		var body := _step_body(u)
		# sink into the lead leg as it takes the weight, lean into the push
		var load_up := smoothstep(0.15, 0.36, u) * (1.0 - smoothstep(0.64, 0.97, u))
		var windup := _bump(u, 0.04, 0.26, 0.46)      # arms and shoulders drawn back before the push
		var drive := _bump(u, 0.34, 0.62, 1.0)        # ... and thrown forward and up with it
		var open_up := _bump(u, 0.6, 0.84, 1.0)       # chest comes up as she arrives on top
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3(0, -9.0 * load_up, 5.0 * load_up))
		_turn(hips, Quaternion(Vector3.RIGHT, deg_to_rad(36.0) * load_up))
		# the back rounds over the leading knee, then straightens (no twist: on a back
		# bent this far it lifts one shoulder out of the silhouette)
		for n in ["Spine02", "Spine01"]:          # the run clip does not key "Spine"
			var curl := deg_to_rad(5.0) * load_up - deg_to_rad(5.0) * open_up
			_turn(sk.find_bone(n), Quaternion(Vector3.RIGHT, curl))
		# level whatever tilt is left between the shoulders
		var across := _pos("LeftArm") - _pos("RightArm")
		_turn(sk.find_bone("Spine02"), Quaternion(Vector3.BACK, -atan2(across.y, across.x) * steady))
		# eyes on the edge while the foot goes up, then ahead again
		var look := deg_to_rad(14.0) * _bump(u, 0.0, 0.2, 0.42) - deg_to_rad(20.0) * load_up \
				- deg_to_rad(6.0) * open_up
		_turn(sk.find_bone("Head"), Quaternion(Vector3.RIGHT, look))
		for n in ["LeftArm", "RightArm"]:
			_turn(sk.find_bone(n), Quaternion(Vector3.RIGHT, deg_to_rad(8.0) * windup - deg_to_rad(30.0) * drive))
		for n in ["LeftForeArm", "RightForeArm"]:
			_turn(sk.find_bone(n), Quaternion(Vector3.RIGHT, -deg_to_rad(28.0) * drive))
		# both hands are set flat on the step and take weight during the push;
		# the far one (her left) lands a moment later and a little further back
		for h in 2:
			var late := 0.03 if h == 0 else 0.0
			var prop := smoothstep(0.2 + late, 0.36 + late, u) * (1.0 - smoothstep(0.66, 0.84, u))
			if prop <= 0.0:
				continue
			var free := {}
			for n: String in ARMS[h]:
				free[n] = sk.get_bone_pose_rotation(sk.find_bone(n))
			var out_x := 21.0 if h == 0 else -20.0
			var palm := Vector3(out_x, 7.0, plant + (24.0 if h == 0 else 32.0)) - body
			_place(ARMS[h], palm, Vector3(signf(out_x) * 1.0, -0.2, -0.35), 1.0, 0.0, 1.0, 0.97)
			for n: String in ARMS[h]:
				var bone := sk.find_bone(n)
				sk.set_bone_pose_rotation(bone, (free[n] as Quaternion).slerp(sk.get_bone_pose_rotation(bone), prop))
		for s in 2:
			var side := 1.0 if s == 0 else -1.0
			var target: Vector3 = _key(lead if s == 0 else trail, u) - body
			var knee := Vector3(side * 0.15, 0.8, 1.0)
			if s == 0:
				# folded this tightly the leading knee would poke up past her back:
				# it goes out to the side of the chest instead
				knee = knee.lerp(Vector3(side * 1.0, 0.25, 0.75), steady)
			_place(LEGS[s], target, knee, 1.0, 0.0, 1.0, 0.995)
		for b: int in paths:
			out.rotation_track_insert_key(rot_track[b], u * STEP_TIME, sk.get_bone_pose_rotation(b))
		out.position_track_insert_key(pos_track, u * STEP_TIME, sk.get_bone_pose_position(hips))
	out.loop_mode = Animation.LOOP_NONE
	out.resource_name = "step"
	var err := ResourceSaver.save(out, STEP_OUT)
	print("step  %.2fs  %s" % [out.length, "ok" if err == OK else "FAILED"])


## Where the body's feet origin is during the stride, relative to the corner of the step.
func _bump(u: float, from: float, peak: float, to: float) -> float:
	return smoothstep(from, peak, u) * (1.0 - smoothstep(peak, to, u))


func _step_body(u: float) -> Vector3:
	return Vector3(0.0, -STEP_HEIGHT * (1.0 - smoothstep(0.4, 0.9, u)),
			STEP_START + STEP_ADVANCE * Player.step_progress(u))


func _apply(a: Animation, t: float) -> void:
	for tr in a.get_track_count():
		var b := sk.find_bone(String(a.track_get_path(tr)).get_slice(":", 1))
		if b < 0:
			continue
		if a.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
			sk.set_bone_pose_rotation(b, a.rotation_track_interpolate(tr, t))
		elif a.track_get_type(tr) == Animation.TYPE_POSITION_3D:
			sk.set_bone_pose_position(b, a.position_track_interpolate(tr, t))


func _story_time(clip_time: float) -> float:
	for i in range(PACE.size() - 1):
		if clip_time <= PACE[i + 1][0]:
			return remap(clip_time, PACE[i][0], PACE[i + 1][0], PACE[i][1], PACE[i + 1][1])
	return LENGTH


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


## A frame for a limb bone: y along the bone, x across the plane the limb bends in.
func _frame(normal: Vector3, along: Vector3) -> Basis:
	var y := along.normalized()
	var x := (normal - y * normal.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


## Notes how the two bones of a limb sit relative to the plane it bends in, in the
## pose the skeleton has now. With this the bones can be put back without twist
## for any other position of the limb.
func _limb_ref(chain: Array) -> Dictionary:
	var a := sk.find_bone(chain[0])
	var m := sk.find_bone(chain[1])
	var pa := _g(a).origin
	var pm := _g(m).origin
	var pe := _g(sk.find_bone(chain[2])).origin
	var dir := (pe - pa).normalized()
	var side := (pm - pa) - dir * (pm - pa).dot(dir)
	if side.length() < 0.3:                      # dead straight: no bend to read
		side = Vector3.BACK - dir * Vector3.BACK.dot(dir)
	side = side.normalized()
	var normal := dir.cross(side)
	return {
		"a": (_frame(normal, pm - pa).inverse() * _g(a).basis.orthonormalized()).get_rotation_quaternion(),
		"m": (_frame(normal, pe - pm).inverse() * _g(m).basis.orthonormalized()).get_rotation_quaternion(),
		"pole": side}


## Two-bone IK: the end of the chain goes to target, the middle joint bends towards
## a pole that starts as in the hanging pose, becomes `pole` and ends as in the
## standing pose. standing = 0..1: whose twist the bones take.
func _place(chain: Array, target: Vector3, pole: Vector3, from_hang: float, to_stand: float,
		standing: float, max_stretch: float) -> void:
	var a := sk.find_bone(chain[0])
	var m := sk.find_bone(chain[1])
	var e := sk.find_bone(chain[2])
	var h: Dictionary = hang_ref[chain[0]]
	var st: Dictionary = idle_ref[chain[0]]
	var bend: Vector3 = (h["pole"] as Vector3).lerp(pole.normalized(), from_hang).lerp(st["pole"], to_stand)
	var root := _g(a).origin
	var l1 := (_g(m).origin - root).length()
	var l2 := (_g(e).origin - _g(m).origin).length()
	var to := target - root
	var d := clampf(to.length(), absf(l1 - l2) + 0.5, (l1 + l2) * max_stretch)
	var dir := to.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var height := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var side := (bend - dir * bend.dot(dir)).normalized()
	var joint := root + dir * along + side * height
	var normal := dir.cross(side)
	_set_global(a, _frame(normal, joint - root) * Basis((h["a"] as Quaternion).slerp(st["a"], standing)))
	_set_global(m, _frame(normal, root + dir * d - joint) * Basis((h["m"] as Quaternion).slerp(st["m"], standing)))


func _set_global(b: int, basis: Basis) -> void:
	var pb := _g(sk.get_bone_parent(b)).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, (pb.inverse() * basis).get_rotation_quaternion())
