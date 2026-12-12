extends SceneTree
## Plays level 2 from start to goal, to prove the crate puzzle can be solved.
## Run: godot --headless --path game -s tests/level_2_test.gd

var level: LevelBase
var player: Player
var failures := 0


func _initialize() -> void:
	level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	player = level.player
	var crates := level.get_tree().get_nodes_in_group("crate")
	var first: Crate = crates[0]
	var second: Crate = crates[1]

	# without a crate the wall is out of reach
	player.respawn(Vector2(-120, -67))
	await _frames(10)
	_hold("move_right", true)
	_hold("jump", true)
	var caught := false
	for i in 80:
		await physics_frame
		caught = caught or player.state != Player.State.GROUND and player.state != Player.State.AIR
	_hold("jump", false)
	_hold("move_right", false)
	_check(not caught and player.global_position.y > -80.0, "the wall cannot be climbed without the crate")
	player.respawn(level.spawn)
	await _frames(10)
	# the crate in the niche cannot be reached from behind: pull it out
	_hold("move_left", true)
	await _frames(60)
	_hold("move_left", false)
	_check(absf(first.global_position.x - -552.0) < 1.0, "walking against the crate in the niche does not move it")
	_hold("grab", true)
	_hold("move_right", true)
	await _until(func() -> bool: return first.global_position.x > -380.0, 400)
	_hold("grab", false)
	_hold("move_right", false)
	_check(first.global_position.x > -380.0, "pulls the crate out of the niche (to x %d)" % first.global_position.x)
	# over it, then shove it to the wall
	_hold("move_left", true)
	_hold("jump", true)
	await _frames(24)
	_hold("jump", false)
	await _until(func() -> bool: return player.is_on_floor() and player.global_position.x < first.global_position.x - 60.0, 120)
	_hold("move_left", false)
	_hold("move_right", true)
	await _until(func() -> bool: return first.global_position.x > -49.0, 600)
	_check(absf(first.global_position.x - -48.0) < 1.5, "shoves it to the wall (x %.1f)" % first.global_position.x)
	# without the crate the wall is out of reach; with it she gets up
	_hold("move_right", false)
	_hold("move_left", true)
	await _frames(12)
	_hold("move_left", false)
	_hold("move_right", true)
	_hold("jump", true)
	await _until(func() -> bool: return player.is_on_floor() and player.global_position.y < -150.0, 90)
	_hold("jump", false)
	_check(player.global_position.y < -150.0, "jumps onto the crate (at %s)" % player.global_position.round())
	await _frames(4)
	_hold("jump", true)
	await _until(func() -> bool: return player.state == Player.State.LEDGE, 90)
	_hold("jump", false)
	_check(player.state == Player.State.LEDGE, "catches the top of the wall from the crate")
	_hold("move_up", true)
	await _until(func() -> bool: return player.is_on_floor() and player.global_position.y < -440.0, 300)
	_hold("move_up", false)
	_check(level.reached == 0 or player.global_position.y < -440.0, "stands on the wall (at %s)" % player.global_position.round())
	# the second crate goes over the edge and lands at the foot of the wall
	await _until(func() -> bool: return second.global_position.y > -60.0 and second.speed == 0.0, 900)
	_check(second.global_position.y > -60.0, "the second crate goes over the edge (lands at %s)" % second.global_position.round())
	_check(not level.plate_down(0), "it does not land on the plate by itself")
	# she follows, gets to its far side and pulls it onto the plate
	await _until(func() -> bool: return player.is_on_floor() and player.global_position.y > -80.0 \
			and player.global_position.x > second.global_position.x + 66.0, 300)
	_hold("move_right", false)
	_hold("move_left", true)
	await _until(func() -> bool: return player.global_position.x < second.global_position.x + 76.0, 120)
	_hold("move_left", false)
	_hold("grab", true)
	_hold("move_right", true)
	await _until(func() -> bool: return level.plate_down(0) and second.global_position.x > 1000.0, 600)
	_hold("grab", false)
	_check(level.plate_down(0), "pulls it onto the plate (crate at x %d)" % second.global_position.x)
	await _until(func() -> bool: return level.finished, 600)
	_hold("move_right", false)
	_check(level.finished, "reaches the goal (at %s after %.1f s, %d falls)" % [player.global_position.round(), level.time, level.falls])
	print("RESULT: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _hold(action: String, on: bool) -> void:
	if on != Input.is_action_pressed(action):
		if on:
			Input.action_press(action)
		else:
			Input.action_release(action)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _until(done: Callable, most: int) -> void:
	for i in most:
		await physics_frame
		if done.call():
			return
