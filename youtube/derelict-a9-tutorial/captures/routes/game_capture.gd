extends SceneTree
## A9 film capture in the game (Claude Code). Windowed Movie Maker run:
##   godot --path godot --resolution 1920x1080 --fixed-fps 30 --write-movie <abs>/game.avi --script <abs>/game_capture.gd
## Waves off; two sentries placed in the Control Room by the script
## (spawn_zombie(kind, pos, true)); every other action is real input: F3,
## A (walk in), mouse aim and fire. SCRIPTED CAPTURE.

var game: Node
var p: Node3D


func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _key(k: Key, on: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.pressed = on
	Input.parse_input_event(ev)


func _aim(world: Vector3) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * game.camera.unproject_position(world)
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _fire(on: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = on
	ev.position = root.get_final_transform() * game.camera.unproject_position(p.aim_point)
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _run() -> void:
	seed(9)
	game = load("res://game3d/game.tscn").instantiate()
	root.add_child(game)
	await frames(5)
	game.waves.active = false
	for z in get_nodes_in_group("zombies"):
		z.queue_free()
	p = game.player
	p.global_position = Vector3(6, 0, -12)
	var a: Node3D = game.waves.spawn_zombie("shambler", Vector3(-6, 0, -12), true)
	var b: Node3D = game.waves.spawn_zombie("runner", Vector3(-8, 0, -15.5), true)
	a.global_position = Vector3(-6, 0, -12)
	b.global_position = Vector3(-8, 0, -15.5)
	await frames(45)
	_aim(a.global_position + Vector3.UP)
	_key(KEY_F3, true); await frames(2); _key(KEY_F3, false)
	print("t=%d F3" % Engine.get_process_frames())
	await frames(45)
	_key(KEY_A, true)
	var n := 0
	while a.state == 0 and n < 120:
		_aim(a.global_position + Vector3.UP)
		await frames(1); n += 1
	await frames(6)
	_key(KEY_A, false)
	print("t=%d alert" % Engine.get_process_frames())
	for i in 120:
		p.hp = p.MAX_HP
		_aim(a.global_position + Vector3.UP)
		await frames(1)
		if a.state == 3:
			break
	await frames(40)
	_fire(true)
	for i in 150:
		p.hp = p.MAX_HP
		var t: Node3D = a if a.state != 4 else b
		if a.state == 4 and b.state == 4:
			break
		_aim(t.global_position + Vector3.UP)
		await frames(1)
	_fire(false)
	print("t=%d done states %d %d" % [Engine.get_process_frames(), a.state, b.state])
	await frames(60)
	quit()
