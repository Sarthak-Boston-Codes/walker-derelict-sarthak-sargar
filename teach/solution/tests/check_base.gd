extends SceneTree
## Shared helpers for the exercise checks. You do not need to edit this.
## Each check loads an arena, watches the zombie's state_changed and swung
## signals through the real game loop (60 physics ticks per second), moves
## the test player, and either prints "ALL CHECKS PASSED" (exit 0) or one
## "ASSERTION FAILED: ..." line saying what went wrong (exit 1).
## Written by Claude Code.

const Fsm := preload("res://scripts/zombie_fsm.gd")

var arena: Node
var zombie: CharacterBody3D
var player: CharacterBody3D
var pdt := 1.0 / 60.0
var tick := 6 # physics frames per decision tick
var phys := 0
var trans: Array[Dictionary] = [] # {frame, from, to, d}
var swings: Array[int] = []
var failed := false


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await run_check()
	if not failed:
		print("ALL CHECKS PASSED")
		quit(0)


## Overridden by each check.
func run_check() -> void:
	pass


func load_arena(path: String) -> void:
	if arena != null:
		arena.queue_free()
		await process_frame
	trans.clear()
	swings.clear()
	arena = (load(path) as PackedScene).instantiate()
	root.add_child(arena)
	zombie = arena.get_node("Zombie")
	player = arena.get_node("Player")
	zombie.move_enabled = false # only the player changes the distance
	zombie.global_position = Vector3.ZERO
	zombie.state_changed.connect(func(from: int, to: int) -> void:
		trans.append({"frame": phys, "from": from, "to": to, "d": zombie.distance_to_target()}))
	zombie.swung.connect(func() -> void: swings.append(phys))
	if not physics_frame.is_connected(_count):
		physics_frame.connect(_count)
	await ticks(2)
	pdt = zombie.get_physics_process_delta_time()
	tick = roundi(Fsm.DECISION_INTERVAL / pdt)


func _count() -> void:
	phys += 1


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func wait_s(t: float) -> void:
	await ticks(roundi(t / pdt))


func name_of(s: int) -> String:
	return Fsm.name_of(s)


func dist() -> float:
	return zombie.distance_to_target()


## Put the player exactly `d` metres from the zombie (along +z).
func put_player(d: float) -> void:
	player.place_at(zombie.global_position + Vector3(0, 0, d))
	await ticks(1)


## Walk the player to `d` metres from the zombie at `speed` m/s.
func walk_player(d: float, speed := 4.0) -> void:
	player.speed = speed
	player.walk_to(zombie.global_position + Vector3(0, 0, d))
	var f := 0
	while not player.arrived() and f < 2000:
		await ticks(1)
		f += 1


func changes_since(frame: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in trans:
		if t.frame > frame:
			out.append(t)
	return out


## Fail with `msg` unless `ok`. Returns ok, so a check can stop: if not expect(...): return
func expect(ok: bool, msg: String) -> bool:
	if ok:
		return true
	if not failed:
		failed = true
		print("ASSERTION FAILED: " + msg)
		quit(1)
	return false


func note(msg: String) -> void:
	print("  ok: " + msg)
