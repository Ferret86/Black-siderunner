extends SceneTree
## Plays level 1 from start to goal with simple rules, to prove it can be done.
## Run: godot --headless --path game -s tests/level_1_test.gd

var level: LevelBase
var player: Player
var failures := 0
var gate_opened := false
var gate_shut_again := false


func _initialize() -> void:
	level = load("res://scenes/level_1.tscn").instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	player = level.player
	await _play()
	_check(level.reached == level.checkpoints.size() - 1, "passes all %d checkpoints (got %d)"
			% [level.checkpoints.size(), level.reached + 1])
	_check(level.finished, "reaches the gate (at %s after %.1f s, %d falls)" % [player.global_position, level.time, level.falls])
	_check(level.falls == 0, "without falling")
	_check(gate_opened and gate_shut_again, "the gate opens while she stands on the plate and shuts when she walks on")
	await _climb_out_of_dip()
	await _spikes_and_edges()
	await _scorpion()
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


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	await physics_frame
	Input.action_release(action)


## Walking into the scorpion costs a fall and puts her back at the checkpoint
## before it; it warns before it stings.
func _scorpion() -> void:
	var falls: int = level.falls
	var warned := false
	level.reached = 0
	level._restart()
	Input.action_press("move_right")
	for i in 240:
		await physics_frame
		if level._scorpions[0].state == Scorpion.State.THREAT:
			warned = true
		if level.falls > falls:
			break
	Input.action_release("move_right")
	_check(level.falls == falls + 1 and player.hurt > 0.0, "the scorpion costs a fall and throws her (falls %d)" % (level.falls - falls))
	_check(warned, "it rears up before it stings")
	for i in 90:
		await physics_frame
	_check(player.global_position.distance_to(Vector2(1790, -67)) < 40.0, "she starts again at the checkpoint before it (at %s)" % player.global_position.round())


## Walking into the spikes costs a fall and puts her back at the checkpoint;
## the crate stops at the edge of the terrace and comes back when it is lost.
func _spikes_and_edges() -> void:
	var falls: int = level.falls
	level.reached = 1
	player.respawn(Vector2(2900, -67))
	Input.action_press("move_right")
	for i in 60:
		await physics_frame
		if level.falls > falls:
			break
	Input.action_release("move_right")
	_check(player.hurt > 0.0 and player.velocity.x < 0.0 and player.velocity.y < 0.0,
			"the spikes throw her back (velocity %s)" % player.velocity.round())
	for i in 60:
		await physics_frame
	_check(level.falls == falls + 1 and absf(player.global_position.x - 2900.0) < 150.0,
			"spikes cost a fall and put her back at the checkpoint (falls %d, at %s)" % [level.falls - falls, player.global_position.round()])
	# standing on a crumbling slab drops her; the slab is back after the restart
	falls = level.falls
	level.reached = 7
	player.respawn(Vector2(9480, -960 - 67))
	var dropped := false
	for i in 200:
		await physics_frame
		dropped = dropped or not level.crumble_there(0)
		if level.falls > falls:
			break
	await physics_frame
	_check(dropped and level.falls == falls + 1 and level.crumble_there(0) and absf(player.global_position.x - 9290.0) < 10.0,
			"a crumbling slab drops her and is whole again after the restart (falls %d, at %s)"
			% [level.falls - falls, player.global_position.round()])
	var crate: Crate = level.get_tree().get_nodes_in_group("crate")[0]
	crate.global_position = Vector2(6900, -1100 - Crate.SIZE * 0.5)
	player.respawn(Vector2(7000, -1100 - 67))
	Input.action_press("move_left")
	for i in 400:
		await physics_frame
	Input.action_release("move_left")
	_check(absf(crate.global_position.y - (-1100.0 - Crate.SIZE * 0.5)) < 2.0 and absf(crate.global_position.x - 6748.0) < 3.0,
			"the crate stops at the edge of the terrace (at %s)" % crate.global_position.round())
	# holding it (grab key) and walking away pulls it along, in both directions
	for side: float in [1.0, -1.0]:
		crate.reset()
		player.respawn(crate.global_position + Vector2(side * 80.0, Crate.SIZE * 0.5 - 67.0))
		for i in 20:
			await physics_frame
		var toward := "move_left" if side > 0.0 else "move_right"
		var away := "move_right" if side > 0.0 else "move_left"
		await _tap(toward)
		Input.action_press("grab")
		var from := crate.global_position.x
		Input.action_press(away)
		for i in 90:
			await physics_frame
		Input.action_release(away)
		Input.action_release("grab")
		var gap := absf(player.global_position.x - crate.global_position.x) - (Player.SIZE.x + Crate.SIZE) * 0.5
		_check((crate.global_position.x - from) * side > 60.0 and gap < 9.0,
				"pulls the crate to the %s (%.0f px, gap %.1f)" % ["right" if side > 0.0 else "left", crate.global_position.x - from, gap])
	crate.global_position = Vector2(8600, 0)             # over the chasm
	for i in 120:
		await physics_frame
	_check(crate.global_position.distance_to(crate.start) < 2.0, "a crate lost in the chasm is back in its place")
	crate.reset()


## Falling into the dip under the first ring must cost nothing: she gets out again.
func _climb_out_of_dip() -> void:
	player.respawn(Vector2(6400, -830 - 67))
	for i in 20:
		await physics_frame
	Input.action_press("move_right")
	var out := false
	for i in 600:
		await physics_frame
		var p := player.global_position
		if player.is_on_floor() and p.y > -1000.0 and p.x > 6570.0 and p.x < 6600.0:
			Input.action_press("jump")
		if player.state == Player.State.LEDGE:
			Input.action_release("jump")
			await _tap("move_up")
		if player.is_on_floor() and p.y < -1100.0 and p.x > 6720.0:
			out = true
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	_check(out, "climbs out of the dip under the first ring (at %s)" % player.global_position.round())


func _play() -> void:
	var hooks_thrown := 0
	var crate_side := 0               # 0 coming up to the crate, 1 shoving it back, 2 done
	var last_mark := -2
	var jump_frames := 0
	for i in 5400:
		await physics_frame
		if level.finished:
			break
		if level.reached != last_mark:
			last_mark = level.reached
			print("      checkpoint %d at %.1f s" % [level.reached + 1, level.time])
		var p := player.global_position
		var on_floor := player.is_on_floor()
		var right := true
		var left := false
		var up := false
		match player.state:
			Player.State.LEDGE:
				up = true
			Player.State.ROPE:
				var rope: Rope = player._rope
				if rope.length < 600.0:
					# the rope over the pit: work up a swing, let go on the way forward
					if rope.angle > 0.5 and rope.ang_vel > 0.0:
						await _tap("jump")
				else:
					# the long rope: up until her feet are above the cliff, then across
					var high_enough := p.y < -1100.0 - 66.0 - 60.0
					up = not high_enough
					right = high_enough
					if high_enough and rope.angle > 0.2 and rope.ang_vel >= 0.0:
						await _tap("jump")
			Player.State.SWING:
				var past := p.x > player._anchor.global_position.x + 150.0
				if past and player.velocity.x > 250.0 and player.velocity.y < 0.0:
					await _tap("jump")
			Player.State.AIR:
				if p.x > 8450.0 and p.x < 8750.0 and p.y > -1400.0:
					await _tap("grapple")
			Player.State.GROUND:
				if on_floor:
					# jumps: the two gaps, the two ledges, into the rope over the pit
					for edge: float in [1480.0, 2480.0, 2850.0, 3180.0, 3590.0, 4275.0]:
						if p.x > edge and p.x < edge + 25.0:
							jump_frames = 24          # a full jump: the key is held
					# a scorpion in her way: over it
					for scorpion: Scorpion in level._scorpions:
						var gap: float = scorpion.position.x - p.x
						if absf(scorpion.position.y - (p.y + 66.0)) < 20.0 and gap > 60.0 and gap < 175.0:
							jump_frames = 24
					if p.y < -500.0 and p.y > -700.0 and p.x > 5370.0 and p.x < 5500.0:
						right = false                 # under the long rope: take hold of it
						up = true
					# the two places where she throws the hook from standing
					for k in 2:
						var spot: float = [6060.0, 8060.0][k]
						if p.y < -1100.0 and p.x > spot and p.x < spot + 40.0 and hooks_thrown == k:
							hooks_thrown += 1
							_hold("move_right", false)
							await _tap("grapple")
							for wait in 14:
								await physics_frame
					# the gate: over the crate, shove it back onto the plate, through
					if p.y < -1100.0 and p.x > 6900.0 and p.x < 7760.0:
						var crate: Crate = level.get_tree().get_nodes_in_group("crate")[0]
						if level.plate_down(0) and p.x < 7200.0:
							gate_opened = gate_opened or level.door_open(0) > 0.9
						if crate_side == 0:
							gate_shut_again = gate_shut_again or (p.x > 7250.0 and level.door_open(0) == 0.0)
							if p.x > 7290.0 and p.x < 7315.0:
								jump_frames = 24
							if p.x > crate.global_position.x + 60.0:
								crate_side = 1
						elif crate_side == 1:
							right = false
							left = true
							if level.plate_down(0) and crate.global_position.x < 7110.0:
								crate_side = 2
		jump_frames -= 1
		_hold("jump", jump_frames > 0)
		_hold("move_right", right)
		_hold("move_left", left)
		_hold("move_up", up)
	for action in ["move_right", "move_left", "move_up", "jump"]:
		_hold(action, false)
