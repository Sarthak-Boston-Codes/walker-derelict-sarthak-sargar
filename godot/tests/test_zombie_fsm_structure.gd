extends SceneTree
## A9 structure test (CHANGE-BRIEF.md "FSM is the only writer of the
## state", predicted failure 1 "two authorities over the zombie's
## movement"). Written by Claude Code.
##
##   bash scripts/run-test.sh test_zombie_fsm_structure.gd 60
##
## Source checks: the rules in zombie_fsm.gd are pure; `state` is assigned
## in exactly one place (`_apply()` in zombie.gd); `_decide()` runs only from
## the physics tick and the killing hit; the old per-frame decision
## (`_tick_state`, the RISING / WINDUP / RECOVER states) is gone; the chase
## velocity has one caller, gated on CHASE; no other game script writes a
## zombie's state; the debug view only reads. Runtime checks: every change of
## `state` seen over a run comes with a `state_changed` signal; decisions
## run once per DECISION_INTERVAL of physics time; the F3 action exists and
## F3 is bound to nothing else; the debug view is off by default.
## Exit 1 on any FAIL.

const ZombieFsm := preload("res://game3d/zombie_fsm.gd")
const S := ZombieFsm.State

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


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## The body of `func name(` up to the next top-level `func `.
func _body(src: String, fname: String) -> String:
	var i := src.find("\nfunc %s(" % fname)
	if i < 0:
		return ""
	var j := src.find("\nfunc ", i + 1)
	return src.substr(i, (j - i) if j > 0 else -1)


func _count(src: String, pattern: String) -> int:
	return RegEx.create_from_string(pattern).search_all(src).size()


func _run() -> void:
	print("\n== test_zombie_fsm_structure ==")
	_source_checks()
	await _runtime_checks()
	print("\n%s: %d failure(s)" % ["FAIL" if _failures else "PASS", _failures])
	quit(1 if _failures else 0)


func _source_checks() -> void:
	print("\n-- source --")
	var fsm := _src("res://game3d/zombie_fsm.gd")
	var zsrc := _src("res://game3d/zombie.gd")
	check(ZombieFsm.NAMES == ["IDLE", "ALERT", "CHASE", "ATTACK", "DEAD"] and S.size() == 5,
		"five states in order: %s" % [ZombieFsm.NAMES])
	check(is_equal_approx(ZombieFsm.DECISION_INTERVAL, 0.1) and is_equal_approx(ZombieFsm.NOTICE_RANGE, 8.0)
		and is_equal_approx(ZombieFsm.LOSE_RANGE, 12.0) and is_equal_approx(ZombieFsm.ALERT_TIME, 0.5),
		"constants: DECISION_INTERVAL 0.1 s, NOTICE_RANGE 8 m, LOSE_RANGE 12 m, ALERT_TIME 0.5 s")
	check(ZombieFsm.NOTICE_RANGE < ZombieFsm.LOSE_RANGE, "hysteresis: NOTICE_RANGE < LOSE_RANGE")
	check(fsm.contains("static func decide("), "decide() is static (no instance state)")
	var decide := _body(fsm.replace("static func", "func"), "decide")
	check(_count(decide, "\\b\\w+(\\.\\w+)*\\s*[-+*/]?=[^=]") == 1 and decide.contains("var d: float = ctx.distance"),
		"decide() assigns only its local `d` (%d assignment(s))" % _count(decide, "\\b\\w+(\\.\\w+)*\\s*[-+*/]?=[^=]"))
	check(not fsm.contains("player") or _count(fsm, "player\\.\\w+\\s*=") == 0, "zombie_fsm.gd never writes the player")
	check(_count(fsm, "_player|get_tree|get_node") == 0, "zombie_fsm.gd reads only its context (no nodes)")

	var writes := RegEx.create_from_string("(?m)^\\s*state\\s*=[^=]").search_all(zsrc)
	check(writes.size() == 1 and _body(zsrc, "_apply").contains("\tstate = next"),
		"zombie.gd assigns `state` in one place, inside _apply() (%d assignment(s))" % writes.size())
	check(_count(zsrc, "\\bState\\.(RISING|WINDUP|RECOVER)\\b") == 0 and not zsrc.contains("func _tick_state"),
		"the old per-frame decision is gone (no _tick_state, no RISING / WINDUP / RECOVER states)")
	var callers := []
	for fn in ["_physics_process", "_process", "hit", "_ready", "_apply", "_enter_dead", "_tick_swing", "_chase_velocity"]:
		if _body(zsrc, fn).contains("_decide()"):
			callers.append(fn)
	check(callers == ["_physics_process", "hit"], "_decide() runs from _physics_process (the tick) and hit() (the killing hit) only: %s" % [callers])
	var phys := _body(zsrc, "_physics_process")
	check(phys.contains("_decide_acc += delta") and phys.contains("ZombieFsm.DECISION_INTERVAL"),
		"the decision timer is accumulated in _physics_process")
	check(not _body(zsrc, "_process").contains("_decide"), "_process does not decide")
	check(_count(zsrc, "_chase_velocity\\(delta\\)") == 1 and phys.contains("if state == ZombieFsm.State.CHASE and") and phys.contains("desired = _chase_velocity(delta)"),
		"one mover: _chase_velocity() has one caller, gated on CHASE")
	check(_count(zsrc, "(?m)^\\s*velocity\\s*=") == 1, "velocity is assigned once (in _physics_process)")

	# No other game script writes a zombie's state.
	var other := []
	var dir := DirAccess.open("res://game3d")
	for f in dir.get_files():
		if not f.ends_with(".gd") or f == "zombie.gd" or f == "game.gd":
			continue
		var s := _src("res://game3d/" + f)
		if _count(s, "\\.state\\s*=[^=]") > 0:
			other.append(f)
	# game.gd has its own `state` (PLAYING / DEAD / WON); it must not write a zombie's.
	var gsrc := _src("res://game3d/game.gd")
	if _count(gsrc, "\\b(z|zombie|zz)\\.state\\s*=[^=]") > 0:
		other.append("game.gd")
	check(other.is_empty(), "no other game script writes a zombie's state %s" % [other])
	var view := _src("res://game3d/ai_debug_view.gd")
	check(_count(view, "\\bz\\.\\w+\\s*[-+*/]?=[^=]") == 0 and _count(view, "\\.state\\s*=") == 0,
		"the debug view only reads zombies (no z.<field> = ...)")


func _runtime_checks() -> void:
	print("\n-- runtime --")
	var ev: Array = InputMap.action_get_events("toggle_ai_debug") if InputMap.has_action("toggle_ai_debug") else []
	var f3 := ev.size() == 1 and ev[0] is InputEventKey and (ev[0] as InputEventKey).physical_keycode == KEY_F3
	check(f3, "input map: toggle_ai_debug is physical F3 (%d event(s))" % ev.size())
	var others := []
	for a in InputMap.get_actions():
		if a == "toggle_ai_debug" or String(a).begins_with("ui_"):
			continue
		for e in InputMap.action_get_events(a):
			if e is InputEventKey and ((e as InputEventKey).physical_keycode == KEY_F3 or (e as InputEventKey).keycode == KEY_F3):
				others.append(a)
	check(others.is_empty(), "F3 is bound to no other game action %s" % [others])

	seed(77)
	var game: Node = load("res://game3d/game.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	game.waves.active = false
	for zz in get_nodes_in_group("zombies"):
		zz.queue_free()
	await frames(3)
	check(game.ai_debug != null and not game.ai_debug.enabled, "the debug view exists and is off by default")
	var p: Node3D = game.player
	p.global_position = Vector3(2, 0, -12)
	var sentry: Node3D = game.waves.spawn_zombie("shambler", Vector3(-8, 0, -12), true)
	var chaser: Node3D = game.waves.spawn_zombie("runner", Vector3(-6, 0, -9))
	sentry.global_position = Vector3(-8, 0, -12)
	chaser.global_position = Vector3(-6, 0, -9)
	var signalled := {}
	var unsignalled := []
	for z in [sentry, chaser]:
		signalled[z] = [z.state]
		z.state_changed.connect(func(zz: Node3D, _from: int, to: int) -> void: signalled[zz].append(to))
	var last := {sentry: sentry.state, chaser: chaser.state}
	var pdt: float = p.get_physics_process_delta_time()
	var n := roundi(4.0 / pdt)
	var dec0 := 0
	var phys0 := 0
	for i in n:
		await physics_frame
		if i == roundi(1.0 / pdt):
			p.global_position = Vector3(-2, 0, -12) # inside NOTICE_RANGE of the sentry
			dec0 = sentry.decisions
			phys0 = i
		for z in [sentry, chaser]:
			if not is_instance_valid(z):
				continue
			if z.state != last[z]:
				if signalled[z].is_empty() or signalled[z][-1] != z.state:
					unsignalled.append("%s %s" % [z.kind, ZombieFsm.name_of(z.state)])
				last[z] = z.state
		p.hp = p.MAX_HP
	var seen: Array = signalled[sentry].map(func(s: int) -> String: return ZombieFsm.name_of(s))
	print("  sentry states: %s; runner states: %s" % [seen, signalled[chaser].map(func(s: int) -> String: return ZombieFsm.name_of(s))])
	check(unsignalled.is_empty() and seen.size() >= 3, "every state change came through _apply() (state_changed); none unsignalled %s" % [unsignalled])
	var expect := (n - phys0) * pdt / ZombieFsm.DECISION_INTERVAL
	var got: int = sentry.decisions - dec0
	check(absf(got - expect) <= 1.5, "decisions run once per DECISION_INTERVAL of physics time (%d in %.2f s, expected %.1f)" % [got, (n - phys0) * pdt, expect])
	check(get_nodes_in_group("zombie_ai").all(func(z: Node) -> bool: return z.get_node_or_null("AiDebugLabel") == null),
		"with the view off, no zombie carries a debug label")
	game.queue_free()
	await frames(3)
