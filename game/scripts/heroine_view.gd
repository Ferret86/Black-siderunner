class_name HeroineView
extends Node2D
## Shows the 3D heroine inside the 2D game: a small 3D scene is rendered into a
## transparent viewport and drawn as a sprite on the player.
## Uses res://art/heroine/heroine.glb when present, otherwise a stand-in figure.

const MODEL_PATH := "res://art/heroine/heroine.glb"
const ANIM_DIR := "res://art/heroine/anims"
## animation files: name used in the game -> file in ANIM_DIR
const ANIM_FILES := {"idle": "idle.glb", "run": "run.glb"}
const VIEW_SIZE := Vector2i(512, 512)
const MODEL_HEIGHT := 1.7            # metres
const PIXEL_HEIGHT := 150.0          # on-screen height of the figure in game pixels
const TURN_SPEED := 14.0
const OUTLINE_ENABLED := false     # dark contour line around the figure

const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

## animation name per player state; first one found in the model is used
const ANIMS := {
	"idle": ["idle", "Idle"],
	"run": ["run", "Run", "RunFast", "Running"],
	"jump": ["jump", "Jump", "Regular_Jump"],
	"fall": ["fall", "Fall", "jump", "Jump"],
	"hang": ["hang", "Hang", "idle", "Idle"],
	"climb": ["climb", "Climb", "idle", "Idle"],
	"slide": ["slide", "Slide", "run", "Run"],
	"swing": ["swing", "Swing", "fall", "jump", "Jump"],
}

var has_model := false
var _viewport: SubViewport
var _pivot: Node3D
var _anim: AnimationPlayer
var _current := ""
var _yaw := PI * 0.5
var _target_yaw := PI * 0.5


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

	var sprite := Sprite2D.new()
	sprite.texture = _viewport.get_texture()
	var px_per_m := PIXEL_HEIGHT / MODEL_HEIGHT
	sprite.scale = Vector2.ONE * (span * px_per_m / VIEW_SIZE.y)
	add_child(sprite)


## feet_offset: distance in pixels from this node down to the figure's feet.
func set_feet_offset(feet_offset: float) -> void:
	position.y = feet_offset - PIXEL_HEIGHT * 0.5


func update_view(anim: String, facing: int, delta: float) -> void:
	_target_yaw = PI * 0.5 if facing >= 0 else -PI * 0.5
	_yaw = lerp_angle(_yaw, _target_yaw, clampf(TURN_SPEED * delta, 0.0, 1.0))
	_pivot.rotation.y = _yaw
	if _anim == null or anim == _current:
		return
	_current = anim
	for candidate: String in ANIMS.get(anim, []):
		for full: String in ["game/" + candidate, candidate]:
			if _anim.has_animation(full):
				_anim.play(full, 0.15)
				return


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
		_load_anims()
	else:
		model = _stand_in()
		_pivot.add_child(model)
	_apply_toon(model)


## Copies the clips from the separate animation files into the model's player.
func _load_anims() -> void:
	if _anim == null:
		return
	var lib := AnimationLibrary.new()
	for anim_name: String in ANIM_FILES:
		var path: String = ANIM_DIR + "/" + ANIM_FILES[anim_name]
		if not ResourceLoader.exists(path):
			continue
		var scene := (load(path) as PackedScene).instantiate()
		var player := _find_anim(scene)
		if player:
			for clip_name in player.get_animation_list():
				var clip := player.get_animation(clip_name).duplicate() as Animation
				clip.loop_mode = Animation.LOOP_LINEAR
				_keep_in_place(clip)
				lib.add_animation(anim_name, clip)
				break
		scene.free()
	_anim.add_animation_library("game", lib)


## Removes forward travel from a clip so the game code alone moves the figure.
func _keep_in_place(clip: Animation) -> void:
	for t in clip.get_track_count():
		if clip.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		if not String(clip.track_get_path(t)).ends_with(":Hips"):
			continue
		var first: Vector3 = clip.track_get_key_value(t, 0)
		for k in clip.track_get_key_count(t):
			var v: Vector3 = clip.track_get_key_value(t, k)
			clip.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))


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
