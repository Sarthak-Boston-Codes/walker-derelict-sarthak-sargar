extends SceneTree
## A9 cost of the zombie FSM decision layer (CHANGE-BRIEF.md "Budget": at
## most 0.02 ms per zombie per frame at 30 zombies, 60 fps). Written by
## Claude Code. One case per process; `tools/a9_cost.py` runs every case
## three times in fresh processes, all with --fixed-fps 60:
##
##   "$GODOT" --headless --fixed-fps 60 --path godot --script res://tests/cost_fsm.gd -- --case=<case>
##
## The A6 method: frame CPU = wall time between consecutive frames, read by
## a clock node that runs first in each frame (under --fixed-fps the
## headless loop is not throttled); 60 warm-up frames, 300 timed frames.
## Debug view off (asserted). Cases:
##   empty        an empty scene (the control)
##   game0        the game, waves off, no zombies
##   game30_idle  + 30 sentry zombies, the player out of range: they decide
##                every 0.1 s but nothing moves
##   game30_chase + 30 wave zombies chasing a player held alive: the whole
##                zombie (navigation, movement, swings, FSM)
##   decide       the decision layer alone: 30 sentry zombies, physics off,
##                each zombie's real _decide() called 2000 times and timed
##                (60 000 calls; the IDLE path: gather context, decide(),
##                _apply() with no change); and ZombieFsm.decide() alone
##                with a prebuilt context. Per frame per zombie = time per
##                decision x decisions per frame (60 fps physics, 0.1 s
##                tick: 1/6).
## Prints one line "RESULT {json}" for the runner. Exit 0 unless a case
## cannot run.

const ZombieFsm := preload("res://game3d/zombie_fsm.gd")
const WARM := 60
const FRAMES := 300
const N := 30


class Clock extends Node:
	var last := 0
	var samples: PackedFloat64Array = []
	var on := false

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = -1000 # first in the frame: measures frame to frame

	func _process(_d: float) -> void:
		var now := Time.get_ticks_usec()
		if on and last > 0:
			samples.append((now - last) / 1000.0)
		last = now


var _case := "empty"
var _game: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			_case = a.substr(7)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _stats(a: PackedFloat64Array) -> Dictionary:
	var s := 0.0
	for x in a:
		s += x
	var mean := s / a.size()
	var v := 0.0
	for x in a:
		v += (x - mean) * (x - mean)
	var sorted := Array(a)
	sorted.sort()
	return {"mean": mean, "sd": sqrt(v / a.size()), "median": sorted[int(a.size() * 0.5)], "p95": sorted[int(a.size() * 0.95)], "n": a.size()}


func _load_game() -> void:
	seed(30)
	_game = load("res://game3d/game.tscn").instantiate()
	root.add_child(_game)
	await _frames(10)
	_game.waves.active = false
	for z in get_nodes_in_group("zombies"):
		z.queue_free()
	await _frames(3)
	if _game.ai_debug.enabled:
		push_error("debug view is on while timing")


## 30 positions in the Assembly Hall and Boiler Room (east), 5 x 6 grid.
func _grid(i: int) -> Vector3:
	return Vector3(14.0 + (i % 6) * 2.6, 0, -12.0 + (i / 6) * 3.0 + (14.0 if i / 6 >= 3 else 0.0))


func _spawn(sentry: bool) -> Array:
	var out := []
	for i in N:
		var at := _grid(i)
		var z: Node3D = _game.waves.spawn_zombie("shambler" if i % 3 else "runner", at, sentry)
		z.global_position = at
		out.append(z)
	return out


func _time_frames(tick := Callable()) -> Dictionary:
	var clock := Clock.new()
	root.add_child(clock)
	await _frames(WARM)
	clock.on = true
	for i in FRAMES:
		if tick.is_valid():
			tick.call()
		await process_frame
	clock.on = false
	var st := _stats(clock.samples)
	clock.queue_free()
	return st


func _run() -> void:
	var out := {"case": _case}
	match _case:
		"empty":
			var n := Node3D.new()
			root.add_child(n)
			out.frame = await _time_frames()
		"game0":
			await _load_game()
			_game.player.global_position = Vector3(-5, 0, 9.5)
			out.frame = await _time_frames()
		"game30_idle":
			await _load_game()
			_game.player.global_position = Vector3(-5, 0, 9.5) # Loading Bay: > 12 m from every sentry
			var zs := _spawn(true)
			await _frames(60) # past the rise
			var d0 := 0
			for z in zs:
				d0 += z.decisions
			out.frame = await _time_frames()
			var d1 := 0
			var idle := 0
			for z in zs:
				d1 += z.decisions
				idle += 1 if z.state == ZombieFsm.State.IDLE else 0
			out.decisions_per_frame = float(d1 - d0) / float(WARM + FRAMES)
			out.idle = idle
		"game30_chase":
			await _load_game()
			_game.player.global_position = Vector3(22, 0, 3)
			var zs := _spawn(false)
			var p: Node = _game.player
			out.frame = await _time_frames(func() -> void: p.hp = p.MAX_HP)
			var by_state := {}
			for z in zs:
				if is_instance_valid(z):
					by_state[ZombieFsm.name_of(z.state)] = by_state.get(ZombieFsm.name_of(z.state), 0) + 1
			out.states = by_state
		"decide":
			await _load_game()
			_game.player.global_position = Vector3(-5, 0, 9.5)
			var zs := _spawn(true)
			await _frames(60)
			for z in zs:
				z.set_physics_process(false)
				z.set_process(false)
			var calls := 0
			var t0 := Time.get_ticks_usec()
			for z in zs:
				for k in 2000:
					z._decide()
					calls += 1
			var t1 := Time.get_ticks_usec()
			var still_idle := zs.all(func(z: Node) -> bool: return z.state == ZombieFsm.State.IDLE)
			var ctx := {"alive": true, "player_alive": true, "distance": 10.0, "lose_range": 12.0, "time_in_state": 0.3,
				"attack_range": 1.35, "can_swing": true, "swing_done": true}
			var t2 := Time.get_ticks_usec()
			var s := ZombieFsm.State.CHASE
			for k in 60000:
				s = ZombieFsm.decide(ZombieFsm.State.CHASE, ctx)
			var t3 := Time.get_ticks_usec()
			out.calls = calls
			out.us_per_decide_call = float(t1 - t0) / calls
			out.us_per_pure_decide = float(t3 - t2) / 60000.0
			out.still_idle = still_idle
			out.pure_result = ZombieFsm.name_of(s)
	print("RESULT " + JSON.stringify(out))
	quit(0)
