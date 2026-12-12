extends SceneTree
## A9 repeat-run determinism (CHANGE-BRIEF.md predicted failure 5).
## Written by Claude Code.
##
##   bash scripts/run-test.sh test_zombie_fsm_determinism.gd 60
##
## The same scripted scenario runs twice, each in a fresh game, after
## seed(SEED): the wave director runs (random spawn points, kinds and
## jitter), a sentry squad is spawned by `waves.ambush()`, and the player
## walks a fixed pattern by real input (A / D / W / S). Every physics frame
## the trace records each zombie's state and position (to 1 mm). The two
## traces must be identical, state for state and frame for frame.
## Exit 1 on any FAIL.

const ZombieFsm := preload("res://game3d/zombie_fsm.gd")
const SEED := 20261212
## [key, seconds held]
const WALK := [[KEY_D, 0.8], [KEY_NONE, 0.6], [KEY_W, 0.5], [KEY_A, 1.2], [KEY_NONE, 0.8], [KEY_S, 0.4], [KEY_D, 1.0], [KEY_NONE, 1.2]]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _key(physical: Key, pressed: bool) -> void:
	if physical == KEY_NONE:
		return
	var ev := InputEventKey.new()
	ev.physical_keycode = physical
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _run() -> void:
	print("\n== test_zombie_fsm_determinism ==")
	var a := await _trace()
	var b := await _trace()
	print("  run 1: %d frames, %d zombie-frames, %d transitions" % [a.frames, a.rows.size(), a.trans])
	print("  run 2: %d frames, %d zombie-frames, %d transitions" % [b.frames, b.rows.size(), b.trans])
	var first_diff := -1
	for i in mini(a.rows.size(), b.rows.size()):
		if a.rows[i] != b.rows[i]:
			first_diff = i
			break
	if first_diff >= 0:
		print("  first difference at row %d:\n    %s\n    %s" % [first_diff, a.rows[first_diff], b.rows[first_diff]])
	check(a.trans >= 4, "the scenario exercises the FSM (%d transitions)" % a.trans)
	check(a.states.size() >= 3, "it visits several states (%s)" % [a.states.keys()])
	check(a.rows.size() == b.rows.size() and first_diff < 0, "two seeded runs give identical traces (%d rows)" % a.rows.size())
	print("\n%s: %d failure(s)" % ["FAIL" if _failures else "PASS", _failures])
	quit(1 if _failures else 0)


func _trace() -> Dictionary:
	seed(SEED)
	var pf0 := Engine.get_physics_frames()
	var game: Node = load("res://game3d/game.tscn").instantiate()
	root.add_child(game)
	# Align on the game's own clock: count physics ticks, not process frames
	# (a 10-process-frame wait gave 9 physics ticks in one run and 10 in the
	# other, and the wave director's timer drifted by one tick).
	while Engine.get_physics_frames() - pf0 < 10:
		await physics_frame
	print("  physics ticks during setup %d, wave timer %.4f s" % [Engine.get_physics_frames() - pf0, game.waves._timer])
	var p: Node3D = game.player
	var pdt: float = p.get_physics_process_delta_time()
	game.waves.ambush("Assembly Hall", 3)
	# Sentries on the player's walk (fixed positions; the start is (-5, 9.5)).
	for at in [Vector3(5, 0, 9.5), Vector3(-6, 0, 1.0), Vector3(6, 0, 3.0)]:
		var q: Node3D = game.waves.spawn_zombie("shambler", at, true)
		q.global_position = at
	var rows: Array[String] = []
	var states := {}
	var trans := [0]
	var hooked := {}
	var n := 0
	for step in WALK:
		_key(step[0], true)
		for i in roundi(step[1] / pdt):
			await physics_frame
			n += 1
			p.hp = p.MAX_HP
			for z in game.get_tree().get_nodes_in_group("zombie_ai"):
				if not hooked.has(z):
					hooked[z] = true
					z.state_changed.connect(func(_z: Node3D, _f: int, _t: int) -> void: trans[0] += 1)
				states[ZombieFsm.name_of(z.state)] = true
				rows.append("%d %s %s %s" % [n, z.kind, ZombieFsm.name_of(z.state), z.global_position.snapped(Vector3.ONE * 0.001)])
		_key(step[0], false)
	# Let the wave director spawn too (FIRST_DELAY 4 s), then a little more.
	for i in roundi(2.0 / pdt):
		await physics_frame
		n += 1
		p.hp = p.MAX_HP
		for z in game.get_tree().get_nodes_in_group("zombie_ai"):
			if not hooked.has(z):
				hooked[z] = true
				z.state_changed.connect(func(_z: Node3D, _f: int, _t: int) -> void: trans[0] += 1)
			states[ZombieFsm.name_of(z.state)] = true
			rows.append("%d %s %s %s" % [n, z.kind, ZombieFsm.name_of(z.state), z.global_position.snapped(Vector3.ONE * 0.001)])
	game.queue_free()
	await frames(5)
	return {"rows": rows, "frames": n, "trans": trans[0], "states": states}
