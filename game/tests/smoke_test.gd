extends SceneTree
## Headless movement test: plays the test course with simulated input.
## Run: godot --headless --path game -s tests/smoke_test.gd

var level: Node2D
var player: Player
var failures := 0


func _initialize() -> void:
	level = load("res://scenes/test_level.tscn").instantiate()
	root.add_child(level)
	_run()


func _run() -> void:
	await process_frame
	player = level.player
	await _test_run_and_jump()
	await _test_steps()
	await _test_rope()
	await _test_ledge()
	await _test_slide()
	await _test_wall_jump()
	await _test_swing()
	print("RESULT: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures else 0)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _reset(at: Vector2) -> void:
	for action in ["move_left", "move_right", "move_up", "move_down", "jump", "grapple"]:
		Input.action_release(action)
	player.respawn(at)
	await _frames(20)


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


func _test_run_and_jump() -> void:
	await _reset(Vector2(0, -67))
	_check(player.state == Player.State.GROUND, "lands and stands on the ground")
	Input.action_press("move_right")
	await _frames(60)
	Input.action_release("move_right")
	_check(player.global_position.x > 300.0, "runs right (x=%.0f)" % player.global_position.x)
	await _frames(30)
	_check(absf(player.velocity.x) < 1.0, "stops after releasing the key")

	var start_y := player.global_position.y
	var top := start_y
	Input.action_press("jump")
	for i in 50:
		await physics_frame
		top = minf(top, player.global_position.y)
	Input.action_release("jump")
	_check(start_y - top > 150.0, "full jump height %.0f px" % (start_y - top))

	await _frames(40)
	start_y = player.global_position.y
	top = start_y
	await _tap("jump")
	for i in 50:
		await physics_frame
		top = minf(top, player.global_position.y)
	_check(start_y - top < 110.0, "short tap gives a lower jump (%.0f px)" % (start_y - top))


func _test_steps() -> void:
	await _reset(Vector2(300, -67))
	Input.action_press("move_right")
	var slowest := 9999.0
	var stepped := false
	for i in 135:
		await physics_frame
		if player.state == Player.State.STEP:
			stepped = true
		if i > 10 and player.global_position.x < 880.0:
			slowest = minf(slowest, player.velocity.x)
	Input.action_release("move_right")
	_check(stepped and absf(player.global_position.y + 128.0 + 66.0) < 4.0,
			"runs up both 64 px steps in stride (pos=%s)" % player.global_position)
	_check(slowest > Player.MAX_SPEED * 0.1 and slowest < Player.MAX_SPEED * 0.25,
			"labours up the steps without stopping (slowest %.0f px/s)" % slowest)


func _test_rope() -> void:
	await _reset(Vector2(-300, -67))
	await _tap("jump")
	var caught := false
	for i in 40:
		await physics_frame
		if player.state == Player.State.ROPE:
			caught = true
			break
	_check(caught, "catches the hanging rope when jumping into it")
	var rope: Rope = get_nodes_in_group("rope")[0]
	var from := player._rope_at
	Input.action_press("move_up")
	await _frames(90)
	Input.action_release("move_up")
	await _frames(30)
	var top := player._rope_at
	_check(top < from - 80.0, "climbs up the rope (%.0f -> %.0f px from the top)" % [from, top])
	_check(Player.ROPE_REST.any(func(r: float) -> bool: return absf(r - player._rope_phase) < 0.01),
			"comes to rest with both hands on the rope (cycle at %.2f)" % player._rope_phase)
	Input.action_press("move_down")
	await _frames(40)
	Input.action_release("move_down")
	await _frames(30)
	_check(player._rope_at > top + 50.0, "climbs back down (%.0f px from the top)" % player._rope_at)
	var early := 0.0
	var late := 0.0
	Input.action_press("move_right")
	for i in 420:
		await physics_frame
		if i < 120:
			early = maxf(early, absf(rope.angle))
		late = maxf(late, absf(rope.angle))
	Input.action_release("move_right")
	_check(late > 0.5 and early < late * 0.7,
			"works up a swing little by little (%.2f rad after 2 s, %.2f after 7 s)" % [early, late])
	_check(player.state == Player.State.ROPE and absf(player.global_position.distance_to(rope.point_at(rope.weight_at))) < 1.0,
			"stays on the rope while it swings")
	await _tap("jump")
	await _frames(4)
	_check(player.state == Player.State.AIR and rope.rider_at == 0.0, "jump lets go of the rope")
	# the freed rope is a chain: it bends while it swings out, and keeps its length
	var bend := 0.0
	var stretch := 0.0
	for i in 90:
		await physics_frame
		var end: Vector2 = rope._at[rope._at.size() - 1]
		var drawn := 0.0
		for j in rope._at.size() - 1:
			drawn += rope._at[j].distance_to(rope._at[j + 1])
			bend = maxf(bend, absf(rope._at[j].cross(end.normalized())))
		stretch = maxf(stretch, absf(drawn / rope.length - 1.0))
	_check(bend > 12.0 and stretch < 0.04,
			"freed rope bends like a rope and keeps its length (bows %.0f px, stretches %.1f %%)" % [bend, stretch * 100.0])


func _test_ledge() -> void:
	await _reset(Vector2(1180, -67))
	Input.action_press("move_right")
	await _frames(8)
	Input.action_press("jump")
	var grabbed := false
	for i in 120:
		await physics_frame
		if player.state == Player.State.LEDGE:
			grabbed = true
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	_check(grabbed, "grabs the ledge of the 280 px wall")
	await _frames(5)
	await _tap("move_up")
	await _frames(165)
	_check(player.state == Player.State.GROUND and absf(player.global_position.y + 280.0 + 66.0) < 4.0
			and player.global_position.x > 1300.0,
			"climbs onto the ledge (pos=%s)" % player.global_position)


func _test_slide() -> void:
	await _reset(Vector2(1650, -67))
	Input.action_press("move_right")
	await _frames(30)
	Input.action_press("move_down")
	await _frames(3)
	_check(player.state == Player.State.SLIDE, "starts sliding from a run")
	var through := false
	for i in 240:
		await physics_frame
		if player.global_position.x > 2275.0:
			through = true
			break
	Input.action_release("move_down")
	await _frames(20)
	Input.action_release("move_right")
	_check(through, "slides through the 80 px tunnel (x=%.0f)" % player.global_position.x)
	_check(player.state != Player.State.SLIDE, "stands up again after the tunnel")

	# without sliding the tunnel must block the player
	await _reset(Vector2(1650, -67))
	Input.action_press("move_right")
	await _frames(120)
	Input.action_release("move_right")
	_check(player.global_position.x < 2000.0, "tunnel blocks a standing player")


func _test_wall_jump() -> void:
	await _reset(Vector2(2500, -67))
	var hold := "move_right"
	Input.action_press(hold)
	await _frames(15)
	Input.action_press("jump")
	await _frames(14)
	Input.action_release("jump")
	var reached := false
	for i in 600:
		await physics_frame
		if player.is_on_wall_only() and player.state == Player.State.AIR and player.velocity.y > -200.0:
			var away := "move_right" if player.get_wall_normal().x > 0.0 else "move_left"
			Input.action_release(hold)
			hold = away
			Input.action_press(hold)
			Input.action_press("jump")
			await _frames(10)
			Input.action_release("jump")
		if player.state == Player.State.LEDGE:
			await _tap("move_up")
		if player.is_on_floor() and player.global_position.y < -700.0:
			reached = true
			break
	Input.action_release(hold)
	_check(reached, "wall-jumps up the 700 px shaft (pos=%s, state=%s)"
			% [player.global_position, player.state_name()])


func _test_swing() -> void:
	await _reset(Vector2(2770, -767))
	await _tap("grapple")
	_check(player.state != Player.State.SWING and player.velocity.length() < 1.0,
			"the rope does not pull her while the hook is still flying")
	await _frames(14)
	_check(player.state == Player.State.SWING, "grapple hooks the first anchor")
	Input.action_press("move_right")
	var max_x := player.global_position.x
	var rope_ok := true
	var slack := 0.0                 # how deep the rope bows while she still has rope to spare
	var bow_under_load := 0.0        # ... and while it carries her through the bottom of the swing
	for i in 150:
		await physics_frame
		max_x = maxf(max_x, player.global_position.x)
		if player.state == Player.State.SWING and player._line.mode == GrappleLine.HELD:
			if player.is_on_floor():
				slack = maxf(slack, player._line.sag())
			elif player._view._load > 1.5:
				bow_under_load = maxf(bow_under_load, player._line.sag())
		if player.state == Player.State.SWING and player._anchor:
			var dist := player.global_position.distance_to(player._anchor.global_position)
			rope_ok = rope_ok and dist <= player._rope_len + 2.0
	_check(rope_ok, "rope length is respected while swinging")
	_check(slack > 15.0 and bow_under_load < 3.0,
			"grappling rope hangs slack with rope to spare and is straight under load (bows %.0f px, then %.1f px)" % [slack, bow_under_load])
	_check(max_x > 3250.0, "swings out over the chasm (max x=%.0f)" % max_x)
	await _tap("jump")
	_check(player.state == Player.State.AIR, "jump releases the rope")

	# full crossing: swing, release, hook the second anchor, land on the far side
	await _reset(Vector2(2770, -767))
	await _tap("grapple")
	await _frames(14)
	Input.action_press("move_right")
	var crossed := false
	for i in 900:
		await physics_frame
		var p := player.global_position
		if player.state == Player.State.SWING:
			var past := p.x > player._anchor.global_position.x + 150.0
			if past and player.velocity.x > 250.0 and player.velocity.y < 0.0:
				Input.action_press("jump")
				await _frames(2)
				Input.action_release("jump")
		elif player.state == Player.State.AIR and p.x > 3150.0 and p.x < 3450.0 and p.y > -1000.0:
			Input.action_press("grapple")
			await _frames(2)
			Input.action_release("grapple")
		if player.state == Player.State.LEDGE:
			await _tap("move_up")
		if player.is_on_floor() and p.x > 3900.0 and p.y < -560.0:
			crossed = true
			break
	Input.action_release("move_right")
	_check(crossed, "crosses the chasm with two swings (pos=%s, state=%s)"
			% [player.global_position, player.state_name()])
