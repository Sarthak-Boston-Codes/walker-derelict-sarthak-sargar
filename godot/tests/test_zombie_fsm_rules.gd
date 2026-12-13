extends SceneTree
## A9 rules R1-R6 (CHANGE-BRIEF.md) through the real game loop.
## Written by Claude Code.
##
##   bash scripts/run-test.sh test_zombie_fsm_rules.gd 60     # also 30 and 144
##
## One sentry zombie (spawned as the ambush squad is: `spawn_zombie(kind,
## pos, true)`) stands in the Control Room's obstacle-free strip (z = -12).
## The player is placed once at 10 m and once at 8.01 m (fixture
## placement); every other move is real input through
## Input.parse_input_event (A = physical 65, D = physical 68, fire = mouse
## button 1, aim = mouse motion in window pixels). The test never calls
## the decision function: it watches the zombie's `state_changed` and
## `swung` signals and the positions, counted in physics frames. The global
## RNG is seeded.
##
## Timing: physics runs at 60 Hz at every --fixed-fps, and the player moves
## before the zombies in the tree, so a decision on physics frame k sees the
## player's position at the end of frame k. "Within one decision tick" is
## at most DECISION_INTERVAL / physics delta = 6 frames.
## Exit 1 on any FAIL.

const ZombieFsm := preload("res://game3d/zombie_fsm.gd")
const S := ZombieFsm.State
const STRIP_Z := -12.0
const ZOMBIE_X := -8.0

var _failures := 0
var game: Node
var player: Node
var pdt := 1.0 / 60.0
var tick_frames := 6
var _phys := 0
## end-of-frame distance by physics frame index
var _dist := {}
var _trans: Array[Dictionary] = [] # {frame, from, to, d}
var _swings: Array[int] = []
var _hurts: Array[int] = []
var z: Node3D


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func phys(n: int) -> void:
	for i in n:
		await physics_frame


func _key(physical: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = physical
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _mouse_pos(world: Vector3) -> Vector2:
	return root.get_final_transform() * game.camera.unproject_position(world)


func _aim_at(world: Vector3) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = _mouse_pos(world)
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _fire_button(pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = _mouse_pos(player.aim_point)
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _d() -> float:
	return Vector2(player.global_position.x - z.global_position.x, player.global_position.z - z.global_position.z).length()


func _n(s: int) -> String:
	return ZombieFsm.name_of(s)


## Hold `key` until `done` returns true (checked every physics frame) or
## `max_s` passes. Returns true if `done` happened.
func _hold_until(key: Key, done: Callable, max_s: float) -> bool:
	if key != KEY_NONE:
		_key(key, true)
	var f0 := _phys
	var ok := false
	while _phys - f0 < roundi(max_s / pdt):
		await phys(1)
		if done.call():
			ok = true
			break
	if key != KEY_NONE:
		_key(key, false)
	return ok


func _trans_since(f: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in _trans:
		if t.frame > f:
			out.append(t)
	return out


func _first_cross(from_f: int, test: Callable) -> int:
	var keys := _dist.keys()
	keys.sort()
	for k in keys:
		if k >= from_f and test.call(_dist[k]):
			return k
	return -1


func _run() -> void:
	print("\n== test_zombie_fsm_rules ==")
	seed(424242)
	game = load("res://game3d/game.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	game.waves.active = false
	player = game.player
	for zz in get_nodes_in_group("zombies"):
		zz.queue_free()
	await frames(3)
	pdt = player.get_physics_process_delta_time()
	tick_frames = roundi(ZombieFsm.DECISION_INTERVAL / pdt)
	print("  physics delta %.6f s, process delta %.6f s, decision tick %d physics frames" % [pdt, player.get_process_delta_time(), tick_frames])
	physics_frame.connect(func() -> void:
		_phys += 1
		if is_instance_valid(z):
			_dist[_phys - 1] = _d())
	player.hurt.connect(func() -> void: _hurts.append(_phys))

	await _starts()
	await _rules()
	print("\n%s: %d failure(s)" % ["FAIL" if _failures else "PASS", _failures])
	quit(1 if _failures else 0)


## Which zombies start IDLE (brief revision 2026-12-12).
func _starts() -> void:
	print("\n-- start states --")
	player.global_position = Vector3(-5, 0, 9.5) # Loading Bay, far from the Control Room
	await phys(3)
	var wave: Node3D = game.waves.spawn_zombie("shambler", Vector3(20, 0, 7))
	check(wave.state == S.CHASE and not wave.sentry, "R7 a wave-spawned zombie starts CHASE (%s)" % _n(wave.state))
	var n0 := get_nodes_in_group("zombies").size()
	game.waves.ambush("Control Room", 3)
	var squad := get_nodes_in_group("zombies").slice(n0)
	var all_idle := squad.size() == 3
	for q in squad:
		all_idle = all_idle and q.state == S.IDLE and q.sentry
	check(all_idle, "the ambush squad starts IDLE (%s)" % [squad.map(func(q: Node) -> String: return _n(q.state))])
	await phys(roundi(1.5 / pdt))
	var still_idle := true
	for q in squad:
		var d := Vector2(player.global_position.x - q.global_position.x, player.global_position.z - q.global_position.z).length()
		still_idle = still_idle and q.state == S.IDLE and d > ZombieFsm.NOTICE_RANGE
	check(still_idle, "the squad stays IDLE with the player beyond NOTICE_RANGE, behind the wall")
	for zz in get_nodes_in_group("zombies"):
		zz.queue_free()
	await frames(3)


func _rules() -> void:
	print("\n-- R1-R6, one sentry shambler at x = %.1f, z = %.1f --" % [ZOMBIE_X, STRIP_Z])
	player.global_position = Vector3(ZOMBIE_X + 10.0, 0, STRIP_Z)
	player.velocity = Vector3.ZERO
	await phys(2)
	z = game.waves.spawn_zombie("shambler", Vector3(ZOMBIE_X, 0, STRIP_Z), true)
	z.global_position = Vector3(ZOMBIE_X, 0, STRIP_Z)
	z.state_changed.connect(func(_z: Node3D, from: int, to: int) -> void:
		_trans.append({"frame": _phys, "from": from, "to": to, "d": _d()})
		print("  [phys %5d] %s -> %s at %.2f m" % [_phys, _n(from), _n(to), _d()]))
	z.swung.connect(func(_z: Node3D) -> void: _swings.append(_phys))
	await phys(roundi((z.RISE_TIME + 0.2) / pdt))

	# R2: IDLE at 10 m for 1 s, then at 8.01 m for 1 s.
	var f := _phys
	await phys(roundi(1.0 / pdt))
	check(z.state == S.IDLE and _trans_since(f).is_empty(), "R2 IDLE with the player standing at %.2f m for 1 s (%s)" % [_d(), _n(z.state)])
	player.global_position = Vector3(ZOMBIE_X + 8.01, 0, STRIP_Z)
	await phys(2)
	f = _phys
	await phys(roundi(1.0 / pdt))
	check(z.state == S.IDLE and _trans_since(f).is_empty(), "R2 IDLE with the player standing at %.2f m for 1 s (%s)" % [_d(), _n(z.state)])
	player.global_position = Vector3(ZOMBIE_X + 10.0, 0, STRIP_Z)
	await phys(3)

	# R1: walk in (A) until ALERT.
	f = _phys
	var alerted := await _hold_until(KEY_A, func() -> bool: return z.state != S.IDLE, 3.0)
	await _r1("first approach", f, alerted)

	# R3: ALERT lasts ALERT_TIME (within one tick), then CHASE.
	var f_alert: int = _trans[-1].frame if not _trans.is_empty() else -1
	var chased := await _hold_until(KEY_NONE, func() -> bool: return z.state != S.ALERT, 2.0)
	var t: Dictionary = _trans[-1]
	var dur: float = (t.frame - f_alert) * pdt
	check(chased and t.from == S.ALERT and t.to == S.CHASE, "R3 ALERT leads to CHASE (%s -> %s)" % [_n(t.from), _n(t.to)])
	check(dur >= ZombieFsm.ALERT_TIME - 1e-4 and dur <= ZombieFsm.ALERT_TIME + tick_frames * pdt + 1e-4,
		"R3 ALERT lasted %.3f s (ALERT_TIME %.2f s, at most one tick more)" % [dur, ZombieFsm.ALERT_TIME])

	# R4: run away (D). No state change while 8 m < d <= 12 m; IDLE within
	# one tick after d > 12 m.
	f = _phys
	var idled := await _hold_until(KEY_D, func() -> bool: return z.state == S.IDLE, 4.0)
	var since := _trans_since(f)
	var f_between := _first_cross(f, func(d: float) -> bool: return d > ZombieFsm.NOTICE_RANGE)
	var f_lost := _first_cross(f, func(d: float) -> bool: return d > ZombieFsm.LOSE_RANGE)
	var span := 0.0
	if f_between >= 0 and f_lost >= 0:
		span = (f_lost - f_between) * pdt
	check(idled and since.size() == 1 and since[0].from == S.CHASE and since[0].to == S.IDLE,
		"R4 hysteresis: one change only, CHASE -> IDLE, over the run (%s)" % [since.map(func(x: Dictionary) -> String: return "%s->%s@%.2fm" % [_n(x.from), _n(x.to), x.d])])
	check(span >= 0.3, "R4 the player spent %.2f s between 8 m and 12 m with no state change" % span)
	if idled and f_lost >= 0:
		var lag: int = since[-1].frame - f_lost
		check(since[-1].d > ZombieFsm.LOSE_RANGE and lag >= 0 and lag <= tick_frames,
			"R4 IDLE %d frame(s) after the distance passed 12 m (decided at %.2f m; at most %d)" % [lag, since[-1].d, tick_frames])
	await phys(5)

	# R1 again from the far side, then R5: let it reach the player.
	f = _phys
	alerted = await _hold_until(KEY_A, func() -> bool: return z.state != S.IDLE, 4.0)
	await _r1("second approach", f, alerted)
	var attacking := await _hold_until(KEY_NONE, func() -> bool: return z.state == S.ATTACK, 8.0)
	check(attacking, "the zombie reaches the player and enters ATTACK (%s at %.2f m)" % [_n(z.state), _d()])
	# R5: press into it (A) for 5 s; swings at least the cooldown apart.
	_swings.clear()
	_key(KEY_A, true)
	for i in roundi(5.0 / pdt):
		await phys(1)
		player.hp = player.MAX_HP # fixture: keep the player alive
	_key(KEY_A, false)
	var gaps: Array[float] = []
	for i in range(1, _swings.size()):
		gaps.append((_swings[i] - _swings[i - 1]) * pdt)
	var cycle: float = z.TYPES.shambler.windup + z.ATTACK_COOLDOWN
	var min_gap: float = gaps.min() if not gaps.is_empty() else 0.0
	print("  %d swings in 5 s, gaps %s" % [_swings.size(), gaps.map(func(g: float) -> String: return "%.3f" % g)])
	check(_swings.size() >= 3, "R5 the zombie swings repeatedly at an adjacent player (%d swings in 5 s)" % _swings.size())
	check(min_gap >= 1.0 - 1e-4 and min_gap >= cycle - 1e-4,
		"R5 swings at least ATTACK_COOLDOWN apart: shortest gap %.3f s (brief 1.0 s; game swing cycle %.2f s)" % [min_gap, cycle])

	# R6: shoot it dead with real input; then it is DEAD and does nothing.
	player.hp = player.MAX_HP
	await phys(3)
	_aim_at(z.global_position + Vector3.UP * 0.95)
	await frames(2)
	var shots0: int = player.shots_fired
	_fire_button(true)
	# Keep the cursor on the zombie (it moves while it swings and chases).
	var dead := await _hold_until(KEY_NONE, func() -> bool:
		if z.state != S.DEAD:
			_aim_at(z.global_position + Vector3.UP * 0.95)
		return z.state == S.DEAD, 3.0)
	_fire_button(false)
	print("  shots fired %d, aim_point %s, zombie at %s" % [player.shots_fired - shots0, player.aim_point, z.global_position])
	check(dead and _trans[-1].to == S.DEAD, "R6 shot with real input, the zombie becomes DEAD (%s, hp %.0f)" % [_n(z.state), z.hp])
	f = _phys
	_swings.clear()
	_hurts.clear()
	var at := z.global_position
	await phys(roundi(0.5 / pdt))
	at = z.global_position # after the 0.45 s topple slide
	var decisions0: int = z.decisions
	await phys(roundi(2.0 / pdt))
	var drift := Vector2(z.global_position.x - at.x, z.global_position.z - at.z).length()
	check(z.state == S.DEAD and _trans_since(f).is_empty(), "R6 it stays DEAD for 2.5 s with no further transition")
	check(_swings.is_empty() and _hurts.is_empty(), "R6 a dead zombie does not swing or hurt (%d swings, %d hits)" % [_swings.size(), _hurts.size()])
	check(drift < 0.01 and z.decisions == decisions0, "R6 a dead zombie does not move (%.3f m) or decide (%d new decisions)" % [drift, z.decisions - decisions0])


## R1: the IDLE -> ALERT transition happened at or after the end-of-frame
## distance first reached 8 m, and within one decision tick of it.
func _r1(label: String, f: int, alerted: bool) -> void:
	var t: Dictionary = _trans[-1] if not _trans.is_empty() else {}
	var f_cross := _first_cross(f, func(d: float) -> bool: return d <= ZombieFsm.NOTICE_RANGE)
	check(alerted and t.from == S.IDLE and t.to == S.ALERT, "R1 %s: IDLE -> ALERT (%s)" % [label, "%s -> %s" % [_n(t.get("from", -1)), _n(t.get("to", -1))]])
	if alerted and f_cross >= 0:
		var lag: int = t.frame - f_cross
		check(t.d <= ZombieFsm.NOTICE_RANGE and lag >= 0, "R1 %s: not before 8 m (decided at %.2f m, %d frame(s) after crossing)" % [label, t.d, lag])
		check(lag <= tick_frames, "R1 %s: within one decision tick of crossing 8 m (%d of at most %d frames)" % [label, lag, tick_frames])
