extends SceneTree
## Pins for A9 (CHANGE-BRIEF.md R7, "wave zombies start in CHASE and behave
## as before"). Written by Claude Code and committed passing against the
## unmodified zombie, before any FSM change; re-run after it.
##
##   bash scripts/run-test.sh test_pins_zombie.gd 60     # also 30 and 144
##
## Only observable behaviour is pinned (positions, the player's `hurt`
## signal, group membership, `died`), never the zombie's enum, so the same
## file runs unchanged before and after the FSM. Zombies are spawned the way
## the wave director spawns them (`waves.spawn_zombie()`), in the Assembly
## Hall's obstacle-free strip (z = 2). The global RNG is seeded.
##
## Tolerance: the brief (revision 2026-12-12) puts decisions on a 0.1 s
## tick, so the onset of a swing and the gap between swings may be up to
## one decision interval later than today. Pins allow exactly that, plus
## two physics frames of measurement slack, and nothing else.
##
## Pins:
##  A  chase starts at spawn: no horizontal movement during the 0.7 s rise,
##     then the zombie closes in at once (moving within 3 frames of the rise
##     ending, at least 0.5 m closer 0.5 s later).
##  B  attack range: the first hit lands windup .. windup + 0.1 s (+2
##     frames) after the zombie first comes within `reach`, and only while
##     the player is within reach + 0.45 m.
##  C  cadence: with the player pressing into the zombie (real input), hits
##     are at least windup + 0.9 s apart and at most that + 0.1 s + 2 frames.
##  D  death: 3 hits leave a shambler alive, the 4th kills it (2 for a
##     runner): same frame out of the "zombies" group, `died` once, no more
##     damage to an adjacent player, no chasing, freed within 5.2 s.
##  E  long range (added in Phase 5, see A9-LOG): a zombie spawned 19 m
##     from a standing player keeps closing in for 6 s (wave zombies hunt
##     across the map; they do not give up at any distance).
## Exit 1 on any FAIL.

const SHAMBLER := {"reach": 1.35, "windup": 0.5, "cycle": 1.4, "hits": 4}
const RUNNER := {"reach": 1.2, "windup": 0.25, "cycle": 1.15, "hits": 2}
const RISE_TIME := 0.7
const DECISION_SLACK := 0.1
const STRIP_Z := 2.0

var _failures := 0
var game: Node
var player: Node
var pdt := 1.0 / 60.0
var _phys := 0
var _hurts: Array[int] = []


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


func secs(t: float) -> void:
	await phys(roundi(t / pdt))


func _key(physical: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = physical
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _clear_zombies() -> void:
	for z in get_nodes_in_group("zombies"):
		z.queue_free()
	await frames(3)


func _place_player(x: float) -> void:
	player.global_position = Vector3(x, 0, STRIP_Z)
	player.velocity = Vector3.ZERO
	player.hp = player.MAX_HP
	await phys(3)


func _spawn(kind: String, x: float) -> Node3D:
	var z: Node3D = game.waves.spawn_zombie(kind, Vector3(x, 0, STRIP_Z))
	z.global_position = Vector3(x, 0, STRIP_Z) # remove the spawn jitter
	return z


func _run() -> void:
	print("\n== test_pins_zombie ==")
	seed(9001)
	game = load("res://game3d/game.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	game.waves.active = false
	player = game.player
	await _clear_zombies()
	pdt = player.get_physics_process_delta_time()
	print("  physics delta %.6f s, process delta %.6f s" % [pdt, player.get_process_delta_time()])
	physics_frame.connect(func() -> void: _phys += 1)
	player.hurt.connect(func() -> void: _hurts.append(_phys))

	for spec in [["shambler", SHAMBLER], ["runner", RUNNER]]:
		await _pin_a(spec[0], spec[1])
		await _pin_b(spec[0], spec[1])
		await _pin_c(spec[0], spec[1])
		await _pin_d(spec[0], spec[1])
		await _pin_e(spec[0], spec[1])

	print("\n%s: %d failure(s)" % ["FAIL" if _failures else "PASS", _failures])
	quit(1 if _failures else 0)


## A: no movement while rising, then straight into the chase.
func _pin_a(kind: String, _s: Dictionary) -> void:
	print("\n-- A chase starts at spawn (%s) --" % kind)
	await _clear_zombies()
	await _place_player(28.0)
	var z := _spawn(kind, 18.0)
	var start := z.global_position
	var f0 := _phys
	var first_move := -1
	var dist_at_rise := 0.0
	var max_rise_drift := 0.0
	var n := roundi((RISE_TIME + 0.6) / pdt)
	for i in n:
		await phys(1)
		var t := (_phys - f0) * pdt
		var drift := _flat(z.global_position, start)
		if t < RISE_TIME - pdt * 0.5:
			max_rise_drift = maxf(max_rise_drift, drift)
		elif first_move < 0 and drift > 0.01:
			first_move = _phys - f0
		if dist_at_rise == 0.0 and t >= RISE_TIME:
			dist_at_rise = _flat(z.global_position, player.global_position)
	var dist_end := _flat(z.global_position, player.global_position)
	check(max_rise_drift < 0.01, "A %s does not move while rising (max drift %.3f m in %.2f s)" % [kind, max_rise_drift, RISE_TIME])
	var t_move := first_move * pdt
	check(first_move > 0 and t_move >= RISE_TIME - pdt * 0.5 and t_move <= RISE_TIME + 3 * pdt + 1e-4,
		"A %s starts moving when the rise ends (%.3f s after spawn; rise %.2f s)" % [kind, t_move, RISE_TIME])
	check(dist_at_rise - dist_end >= 0.5, "A %s closes in after the rise (%.2f m -> %.2f m in 0.6 s)" % [kind, dist_at_rise, dist_end])


## B: the first hit comes windup after reaching `reach`, from within reach.
func _pin_b(kind: String, s: Dictionary) -> void:
	print("\n-- B attack range and onset (%s) --" % kind)
	await _clear_zombies()
	await _place_player(28.0)
	var z := _spawn(kind, 24.0)
	_hurts.clear()
	var f_reach := -1
	var hurt_dist := -1.0
	var f0 := _phys
	while _phys - f0 < roundi(6.0 / pdt) and _hurts.is_empty():
		await phys(1)
		var d := _flat(z.global_position, player.global_position)
		if f_reach < 0 and d < s.reach:
			f_reach = _phys
		if not _hurts.is_empty() and hurt_dist < 0.0:
			hurt_dist = d
	check(f_reach >= 0 and not _hurts.is_empty(), "B %s reaches the player and hits (reach at frame %d, hit at %s)" % [kind, f_reach - f0, _hurts.map(func(h: int) -> int: return h - f0)])
	if f_reach >= 0 and not _hurts.is_empty():
		var lag: float = (_hurts[0] - f_reach) * pdt
		var hi: float = s.windup + DECISION_SLACK + 2 * pdt
		check(lag >= s.windup - pdt - 1e-4 and lag <= hi + 1e-4,
			"B %s first hit %.3f s after coming within reach %.2f m (window %.3f .. %.3f s)" % [kind, lag, s.reach, s.windup - pdt, hi])
		check(hurt_dist <= s.reach + 0.45 + 0.05, "B %s hits only from within reach + 0.45 m (%.2f m at the hit)" % [kind, hurt_dist])


## C: hits while the player keeps pressing into the zombie.
func _pin_c(kind: String, s: Dictionary) -> void:
	print("\n-- C attack cadence (%s) --" % kind)
	await _clear_zombies()
	await _place_player(28.0)
	var z := _spawn(kind, 26.0)
	await secs(RISE_TIME + 0.1)
	_hurts.clear()
	_key(KEY_A, true) # walk -x, into the zombie
	var f0 := _phys
	while _phys - f0 < roundi(5.0 / pdt):
		await phys(1)
		player.hp = player.MAX_HP # keep the player alive; hp is not pinned here
	_key(KEY_A, false)
	var gaps: Array[float] = []
	for i in range(1, _hurts.size()):
		gaps.append((_hurts[i] - _hurts[i - 1]) * pdt)
	print("  %d hits in 5 s, gaps %s" % [_hurts.size(), gaps.map(func(g: float) -> String: return "%.3f" % g)])
	check(_hurts.size() >= 3, "C %s lands at least 3 hits in 5 s against a player pressing in (%d)" % [kind, _hurts.size()])
	var lo: float = s.cycle - pdt
	var hi: float = s.cycle + DECISION_SLACK + 2 * pdt
	var ok := not gaps.is_empty()
	for g in gaps:
		ok = ok and g >= lo - 1e-4 and g <= hi + 1e-4
	check(ok, "C %s hits are %.2f s apart (windup %.2f + recover 0.9), each gap in %.3f .. %.3f s" % [kind, s.cycle, s.windup, lo, hi])
	if is_instance_valid(z):
		z.queue_free()


## D: hits to kill, and what a dead zombie does.
func _pin_d(kind: String, s: Dictionary) -> void:
	print("\n-- D death (%s) --" % kind)
	await _clear_zombies()
	await _place_player(28.0)
	var z := _spawn(kind, 22.0)
	await secs(RISE_TIME + 0.2)
	var died := [0]
	z.died.connect(func(_z: Node3D) -> void: died[0] += 1)
	var kills0: int = game.waves.kills
	for i in s.hits - 1:
		z.hit(1.0, z.global_position + Vector3.UP, Vector3.RIGHT, Vector3.LEFT)
	check(z.is_in_group("zombies") and died[0] == 0, "D %s survives %d hit(s)" % [kind, s.hits - 1])
	z.hit(1.0, z.global_position + Vector3.UP, Vector3.RIGHT, Vector3.LEFT)
	check(not z.is_in_group("zombies") and died[0] == 1 and game.waves.kills == kills0 + 1,
		"D %s: hit %d kills it on the same frame (out of group, died x%d, kills +%d)" % [kind, s.hits, died[0], game.waves.kills - kills0])
	# Stand right next to the corpse: it must not hurt or follow.
	await phys(1)
	var corpse_xz := Vector2(z.global_position.x, z.global_position.z)
	player.global_position = z.global_position + Vector3(0.9, 0, 0)
	await phys(2)
	_hurts.clear()
	var moved := 0.0
	var t0 := _phys
	var freed_at := -1
	while _phys - t0 < roundi(5.4 / pdt):
		await phys(1)
		if not is_instance_valid(z):
			freed_at = _phys - t0
			break
		if _phys - t0 > roundi(0.5 / pdt): # after the 0.45 s topple slide
			moved = maxf(moved, (Vector2(z.global_position.x, z.global_position.z) - corpse_xz).length())
	check(_hurts.is_empty(), "D %s: a dead zombie does no damage to an adjacent player (%d hits)" % [kind, _hurts.size()])
	check(moved <= 0.7, "D %s: a dead zombie does not chase (moved %.2f m, the topple slide is 0.6 m)" % [kind, moved])
	check(freed_at > 0 and freed_at * pdt <= 5.2, "D %s: the corpse is freed %.2f s after death (topple 0.45 + 3.0 + sink 1.5)" % [kind, freed_at * pdt])


## E: spawned far away, it still comes for the player.
func _pin_e(kind: String, _s: Dictionary) -> void:
	print("
-- E long-range chase (%s) --" % kind)
	await _clear_zombies()
	await _place_player(30.5)
	var z := _spawn(kind, 11.5)
	var d0 := _flat(z.global_position, player.global_position)
	await secs(RISE_TIME + 0.1)
	var d1 := _flat(z.global_position, player.global_position)
	var closing := true
	var dprev := d1
	for i in 6:
		await secs(0.5)
		var d := _flat(z.global_position, player.global_position)
		closing = closing and (d < dprev - 0.3 or d < 2.0)
		dprev = d
	check(closing, "E %s spawned %.1f m away keeps closing in (%.1f m after the rise -> %.1f m 3 s later)" % [kind, d0, d1, dprev])
