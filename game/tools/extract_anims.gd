extends SceneTree
## Turns the animated GLB files from Meshy into small animation resources.
## The GLBs each carry the full mesh and texture again, so only the clips are kept.
## Run: godot --headless --path game -s tools/extract_anims.gd -- <folder with the GLBs>
## Expected files: idle run jump hang slide swing ladder hurt (.glb)

const OUT := "res://art/heroine/anims"
const STAND_MARGIN := 2.0     # cm above standing hip height that counts as "on the ground"
const HURT_STAND := 95.0      # cm: hip height the thrown figure starts from
const HURT_LOW := 45.0        # cm: hip height she has come down to when she meets the ground


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("pass the folder that holds the GLB files")
		quit(1)
		return
	var src: String = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for clip_name in ["idle", "run", "hang", "swing", "ladder"]:
		var a := _read(src, clip_name)
		if a:
			_fix_hips(a, true)
			_save(a, clip_name, true)
	var jump := _read(src, "jump")
	if jump:
		var hips := _hips_track(jump)
		var stand: float = jump.track_get_key_value(hips, 0).y
		var apex_i := 0
		for k in jump.track_get_key_count(hips):
			if jump.track_get_key_value(hips, k).y > jump.track_get_key_value(hips, apex_i).y:
				apex_i = k
		var takeoff_i := 0
		for k in apex_i:
			if jump.track_get_key_value(hips, k).y <= stand + STAND_MARGIN:
				takeoff_i = k
		var touch_i := jump.track_get_key_count(hips) - 1
		for k in range(apex_i, jump.track_get_key_count(hips)):
			if jump.track_get_key_value(hips, k).y <= stand + STAND_MARGIN:
				touch_i = k
				break
		var t0 := jump.track_get_key_time(hips, takeoff_i)
		var t1 := jump.track_get_key_time(hips, apex_i)
		var t2 := jump.track_get_key_time(hips, touch_i)
		print("jump: takeoff %.2f apex %.2f touchdown %.2f end %.2f" % [t0, t1, t2, jump.length])
		var up := _cut(jump, t0, t1)
		_fix_hips(up, false, stand)
		_save(up, "jump", false)
		# the way down of the same jump is the falling pose; its last frame is held
		var down := _cut(jump, t1, t2)
		_fix_hips(down, false, stand)
		_save(down, "fall", false)
		var land := _cut(jump, t2, jump.length)
		_fix_hips(land, true)
		_save(land, "land", false)
	var slide := _read(src, "slide")
	if slide:
		var hips := _hips_track(slide)
		var stand: float = slide.track_get_key_value(hips, 0).y
		var low := stand
		for k in slide.track_get_key_count(hips):
			low = minf(low, slide.track_get_key_value(hips, k).y)
		var limit := low + (stand - low) * 0.35
		var first := -1.0
		var last := 0.0
		for k in slide.track_get_key_count(hips):
			if slide.track_get_key_value(hips, k).y < limit:
				if first < 0.0:
					first = slide.track_get_key_time(hips, k)
				last = slide.track_get_key_time(hips, k)
		print("slide: low from %.2f to %.2f of %.2f" % [first, last, slide.length])
		var down := _cut(slide, maxf(first - 0.2, 0.0), (first + last) * 0.5)
		_fix_hips(down, true)
		_save(down, "slide", false)
	# hit and thrown into the air ("BeHit_FlyUp"): the flight, in which the game
	# moves the body, and lying on her back afterwards
	var hurt := _read(src, "hurt")
	if hurt:
		var hips := _hips_track(hurt)
		var apex_i := 0
		for k in hurt.track_get_key_count(hips):
			if hurt.track_get_key_value(hips, k).y > hurt.track_get_key_value(hips, apex_i).y:
				apex_i = k
		var ground_i := apex_i
		while ground_i < hurt.track_get_key_count(hips) - 1 and hurt.track_get_key_value(hips, ground_i).y > HURT_LOW:
			ground_i += 1
		var t1 := hurt.track_get_key_time(hips, apex_i)
		var t2 := hurt.track_get_key_time(hips, ground_i)
		print("hurt: apex %.2f ground %.2f end %.2f" % [t1, t2, hurt.length])
		var fly := _cut(hurt, 0.0, t2)
		var ft := _hips_track(fly)
		var first: Vector3 = fly.track_get_key_value(ft, 0)
		for k in fly.track_get_key_count(ft):
			var time := fly.track_get_key_time(ft, k)
			var h := lerpf(HURT_STAND, HURT_LOW, smoothstep(t1, t2, time))
			fly.track_set_key_value(ft, k, Vector3(first.x, h, first.z))
		_save(fly, "hurt", false)
		var down := _cut(hurt, t2, hurt.length)
		_fix_hips(down, true)
		_save(down, "down", false)
	# the pull-up onto a ledge ("climb") is built by tools/make_climb.gd
	quit()


func _read(folder: String, clip_name: String) -> Animation:
	var path := folder.path_join(clip_name + ".glb")
	if not FileAccess.file_exists(path):
		print("missing ", path)
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_error("cannot read " + path)
		return null
	var scene := doc.generate_scene(state)
	var player := scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var anim := player.get_animation(player.get_animation_list()[0]).duplicate(true) as Animation
	scene.free()
	return anim


func _hips_track(a: Animation) -> int:
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and String(a.track_get_path(t)).ends_with(":Hips"):
			return t
	return -1


## Keeps the figure in place: sideways and forward travel is removed, because the
## game moves the body. With keep_height the up/down motion of the clip stays.
func _fix_hips(a: Animation, keep_height: bool, height := 0.0) -> void:
	var t := _hips_track(a)
	if t < 0:
		return
	var first: Vector3 = a.track_get_key_value(t, 0)
	for k in a.track_get_key_count(t):
		var v: Vector3 = a.track_get_key_value(t, k)
		a.track_set_key_value(t, k, Vector3(first.x, v.y if keep_height else height, first.z))


func _cut(a: Animation, from: float, to: float) -> Animation:
	var out := Animation.new()
	out.length = to - from
	for t in a.get_track_count():
		var nt := out.add_track(a.track_get_type(t))
		out.track_set_path(nt, a.track_get_path(t))
		out.track_set_interpolation_type(nt, a.track_get_interpolation_type(t))
		for k in a.track_get_key_count(t):
			var time := a.track_get_key_time(t, k)
			if time >= from - 0.001 and time <= to + 0.001:
				out.track_insert_key(nt, time - from, a.track_get_key_value(t, k))
	return out


func _save(a: Animation, clip_name: String, loop: bool) -> void:
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	a.resource_name = clip_name
	var err := ResourceSaver.save(a, OUT.path_join(clip_name + ".res"))
	print("%s  %.2fs  loop=%s  %s" % [clip_name, a.length, loop, "ok" if err == OK else "FAILED"])
