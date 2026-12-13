extends SceneTree
## A9 debug view test (CHANGE-BRIEF.md "Debug view", predicted failure 4 "a
## debug label outlives its zombie"). Written by Claude Code.
##
##   bash scripts/run-test.sh test_ai_debug_view.gd 60
##
## Real input only: F3 (physical 4194334) and A (physical 65) through
## Input.parse_input_event. Checks: off by default; F3 shows one label and
## one ring per zombie; each label shows the state the zombie is in, in the
## brief's colour (grey IDLE, yellow ALERT, red CHASE / ATTACK); the ring is
## visible only for an IDLE zombie and its radius is NOTICE_RANGE; the label
## follows the sentry through IDLE -> ALERT -> CHASE; a freed zombie takes
## its label and ring with it; F3 again removes every label. Headless, so
## this reads node properties; what the view looks like is the student's
## check and a strip read by Claude.
## Exit 1 on any FAIL.

const ZombieFsm := preload("res://game3d/zombie_fsm.gd")
const View := preload("res://game3d/ai_debug_view.gd")
const S := ZombieFsm.State

var _failures := 0
var game: Node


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
	var ev := InputEventKey.new()
	ev.physical_keycode = physical
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _tap_f3() -> void:
	_key(KEY_F3, true)
	await frames(2)
	_key(KEY_F3, false)
	await frames(2)


func _label(z: Node) -> Label3D:
	return z.get_node_or_null(View.LABEL) as Label3D


func _ring(z: Node) -> MeshInstance3D:
	return z.get_node_or_null(View.RING) as MeshInstance3D


func _shows(z: Node3D) -> bool:
	var l := _label(z)
	return l != null and l.text == ZombieFsm.name_of(z.state) and l.modulate.is_equal_approx(View.COLORS[z.state]) \
		and _ring(z) != null and _ring(z).visible == (z.state == S.IDLE)


func _run() -> void:
	print("\n== test_ai_debug_view ==")
	seed(5150)
	game = load("res://game3d/game.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	game.waves.active = false
	for zz in get_nodes_in_group("zombies"):
		zz.queue_free()
	await frames(3)
	var p: Node3D = game.player
	p.global_position = Vector3(4, 0, -12)
	var sentry: Node3D = game.waves.spawn_zombie("shambler", Vector3(-8, 0, -12), true)
	sentry.global_position = Vector3(-8, 0, -12)
	var chaser: Node3D = game.waves.spawn_zombie("runner", Vector3(-6, 0, -15))
	chaser.global_position = Vector3(-6, 0, -15)
	await frames(60)
	check(not game.ai_debug.enabled and _label(sentry) == null and _label(chaser) == null, "off by default: no label on any zombie")

	await _tap_f3()
	check(game.ai_debug.enabled, "F3 turns the view on")
	check(_shows(sentry), "sentry label reads %s in grey, ring visible (%s)" % [ZombieFsm.name_of(sentry.state), _label(sentry).text if _label(sentry) else "no label"])
	check(_shows(chaser), "chaser label reads %s in red, no ring (%s)" % [ZombieFsm.name_of(chaser.state), _label(chaser).text if _label(chaser) else "no label"])
	var l := _label(sentry)
	check(l != null and l.billboard == BaseMaterial3D.BILLBOARD_ENABLED and l.no_depth_test, "label is a billboard drawn over geometry")
	var torus: TorusMesh = (_ring(sentry).mesh as TorusMesh) if _ring(sentry) else null
	check(torus != null and absf((torus.inner_radius + torus.outer_radius) / 2.0 - ZombieFsm.NOTICE_RANGE) < 0.01,
		"ring radius is NOTICE_RANGE (%.2f m)" % ((torus.inner_radius + torus.outer_radius) / 2.0 if torus else -1.0))

	# Walk in (A) and watch the sentry's label follow its state.
	var seen := []
	_key(KEY_A, true)
	for i in 150:
		await frames(1)
		p.hp = p.MAX_HP
		if not _shows(sentry):
			continue # the view updates on the process frame after a decision
		var t := _label(sentry).text
		if seen.is_empty() or seen[-1] != t:
			seen.append(t)
		if sentry.state == S.CHASE:
			_key(KEY_A, false)
	_key(KEY_A, false)
	check(seen.slice(0, 3) == ["IDLE", "ALERT", "CHASE"], "the sentry's label follows IDLE -> ALERT -> CHASE (%s)" % [seen])
	check(_shows(sentry) and not _ring(sentry).visible, "once awake, the sentry's ring is hidden")

	# Freeing a zombie takes its label with it.
	var wl: WeakRef = weakref(_label(chaser))
	var wr: WeakRef = weakref(_ring(chaser))
	chaser.queue_free()
	await frames(3)
	check(wl.get_ref() == null and wr.get_ref() == null, "a freed zombie's label and ring are gone")
	await frames(10)
	check(game.ai_debug.enabled, "the view keeps running after a zombie is freed (no error)")

	await _tap_f3()
	await frames(2)
	check(not game.ai_debug.enabled and _label(sentry) == null and _ring(sentry) == null, "F3 again removes every label and ring")
	print("\n%s: %d failure(s)" % ["FAIL" if _failures else "PASS", _failures])
	quit(1 if _failures else 0)
