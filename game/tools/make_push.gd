extends SceneTree
## Carries the shoulder-push pose from a Mixamo FBX over to the heroine's skeleton
## and saves it as two one-pose clips: push_r (as given, left shoulder leading,
## pushing to the right) and push_l (mirrored, for pushing to the left).
## Run: godot --headless --path game -s tools/make_push.gd -- <folder with idle.glb and push_pose.fbx>
##
## The source rests in a T-pose, the heroine with her arms down. So every bone is
## first laid where the source bone lies at rest, and then gets the same turn the
## source bone has away from its rest.

const OUT := "res://art/heroine/anims/push_%s.res"
const MAP := {
	"Hips": "Hips", "Spine": "Spine", "Spine01": "Spine1", "Spine02": "Spine2", "neck": "Neck", "Head": "Head",
	"LeftShoulder": "LeftShoulder", "LeftArm": "LeftArm", "LeftForeArm": "LeftForeArm", "LeftHand": "LeftHand",
	"RightShoulder": "RightShoulder", "RightArm": "RightArm", "RightForeArm": "RightForeArm", "RightHand": "RightHand",
	"LeftUpLeg": "LeftUpLeg", "LeftLeg": "LeftLeg", "LeftFoot": "LeftFoot", "LeftToeBase": "LeftToeBase",
	"RightUpLeg": "RightUpLeg", "RightLeg": "RightLeg", "RightFoot": "RightFoot", "RightToeBase": "RightToeBase",
}
## the bone whose joint tells which way a bone points ("" = points like the bone before it)
const NEXT := {
	"LeftShoulder": "LeftArm", "LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "LeftHand": "",
	"RightShoulder": "RightArm", "RightArm": "RightForeArm", "RightForeArm": "RightHand", "RightHand": "",
	"LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "LeftFoot": "LeftToeBase", "LeftToeBase": "",
	"RightUpLeg": "RightLeg", "RightLeg": "RightFoot", "RightFoot": "RightToeBase", "RightToeBase": "",
}
const GROUND := ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("pass the folder that holds idle.glb and push_pose.fbx")
		quit(1)
		return
	var gltf := GLTFDocument.new()
	var gstate := GLTFState.new()
	gltf.append_from_file(args[0].path_join("idle.glb"), gstate)
	var mine := gltf.generate_scene(gstate)
	var fbx := FBXDocument.new()
	var fstate := FBXState.new()
	fbx.append_from_file(args[0].path_join("push_pose.fbx"), fstate)
	var theirs := fbx.generate_scene(fstate)
	root.add_child(mine)
	root.add_child(theirs)
	var sk := mine.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var src := theirs.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player := theirs.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.play(player.get_animation_list()[0])
	player.seek(0.0, true)
	player.pause()
	await process_frame
	# track paths of the heroine's bones, taken from her idle clip
	var paths := {}
	var idle_player := mine.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var idle := idle_player.get_animation(idle_player.get_animation_list()[0])
	for t in idle.get_track_count():
		var path := idle.track_get_path(t)
		if path.get_subname_count() > 0:
			paths[sk.find_bone(path.get_subname(0))] = path
	var from_src := src.global_transform.basis.orthonormalized()
	var to_mine := sk.global_transform.basis.orthonormalized().inverse()
	for mirrored in [false, true]:
		sk.reset_bone_poses()
		var lay := Quaternion.IDENTITY                 # lays the bone where the source bone rests
		for b in sk.get_bone_count():                  # parents come before their children
			var bone := sk.get_bone_name(b)
			if not MAP.has(bone):
				continue
			var other: String = MAP[bone]
			other = _side(other, mirrored)
			var s := src.find_bone("mixamorig_" + other)
			if s < 0:
				s = src.find_bone("mixamorig:" + other)
			if s < 0:
				push_error("no bone for " + bone)
				continue
			# how far the bone is turned out of its rest direction, seen from outside the skeleton
			var turn := (from_src * src.get_bone_global_pose(s).basis.orthonormalized()
					* src.get_bone_global_rest(s).basis.orthonormalized().inverse() * from_src.inverse()).get_rotation_quaternion()
			if mirrored:
				turn = Quaternion(turn.x, -turn.y, -turn.z, turn.w)
			if NEXT.has(bone):
				if NEXT[bone] != "":
					var mine_to := sk.get_bone_global_rest(sk.find_bone(NEXT[bone])).origin - sk.get_bone_global_rest(b).origin
					var s_next := src.find_bone(src.get_bone_name(s).replace(other, _side(NEXT[bone], mirrored)))
					var src_to := from_src * (src.get_bone_global_rest(s_next).origin - src.get_bone_global_rest(s).origin)
					if mirrored:
						src_to.x = -src_to.x
					lay = Quaternion((to_mine.inverse() * mine_to).normalized(), src_to.normalized())
			else:
				lay = Quaternion.IDENTITY
			var wanted := to_mine * Basis(turn) * Basis(lay) * to_mine.inverse() * sk.get_bone_global_rest(b).basis.orthonormalized()
			var parent := sk.get_bone_parent(b)
			var above := sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
			sk.set_bone_pose_rotation(b, (above.inverse() * wanted).get_rotation_quaternion())
		# down until the lowest foot stands where it stands at rest
		var hips := sk.find_bone("Hips")
		var low := 1e9
		for n: String in GROUND:
			var g := sk.find_bone(n)
			low = minf(low, sk.get_bone_global_pose(g).origin.y - sk.get_bone_global_rest(g).origin.y)
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) - Vector3(0.0, low, 0.0))
		var out := Animation.new()
		out.length = 1.0
		out.loop_mode = Animation.LOOP_LINEAR
		for b in sk.get_bone_count():
			if not paths.has(b):
				continue
			var t := out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(t, paths[b])
			out.rotation_track_insert_key(t, 0.0, sk.get_bone_pose_rotation(b))
			# other clips leave the joints a little off their places: pin them
			var p := out.add_track(Animation.TYPE_POSITION_3D)
			out.track_set_path(p, paths[b])
			out.position_track_insert_key(p, 0.0, sk.get_bone_pose_position(b))
		var side := "l" if mirrored else "r"
		ResourceSaver.save(out, OUT % side)
		var report := "push_%s:" % side
		for n in ["Hips", "LeftArm", "RightArm", "Head", "LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
			report += " %s %s" % [n, (sk.get_bone_global_pose(sk.find_bone(n)).origin).snappedf(0.1)]
		print(report)
	quit()


func _side(bone: String, mirrored: bool) -> String:
	if not mirrored:
		return bone
	return bone.replace("Left", "#").replace("Right", "Left").replace("#", "Right")
