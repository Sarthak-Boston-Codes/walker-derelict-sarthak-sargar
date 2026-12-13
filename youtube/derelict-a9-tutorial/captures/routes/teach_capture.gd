extends SceneTree
## A9 film capture in a teaching project (Claude Code). Windowed Movie Maker:
##   MODE=wander|wall|pace godot --path teach/<project> --resolution 1920x1080 --fixed-fps 30 --write-movie <abs>/<mode>.avi --script <abs>/teach_capture.gd
## wander: arena_open, the seeded wander (F4 pressed as real input), 16 s.
## wall:   arena_wall, the player walks up behind the wall; the zombie notices
##         through it and walks into the wall. 12 s.
## pace:   arena_open, zombie movement off, player paces 7.5 <-> 8.5 m (run on
##         the solution and on a one-threshold copy to show flicker). 10 s.

func _initialize() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var mode := OS.get_environment("MODE")
	var scene := "res://arena_wall.tscn" if mode == "wall" else "res://arena_open.tscn"
	var arena: Node = (load(scene) as PackedScene).instantiate()
	root.add_child(arena)
	var z: Node3D = arena.get_node("Zombie")
	var pl: Node3D = arena.get_node("Player")
	await frames(10)
	match mode:
		"wander":
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_F4
			ev.pressed = true
			Input.parse_input_event(ev)
			await frames(2)
			ev = InputEventKey.new()
			ev.physical_keycode = KEY_F4
			Input.parse_input_event(ev)
			await frames(480)
		"wall":
			pl.place_at(Vector3(0, 0, 13))
			await frames(30)
			pl.speed = 2.5
			pl.walk_to(Vector3(0.5, 0, 7.6))
			await frames(330)
		"pace":
			z.move_enabled = false
			pl.place_at(Vector3(0, 0, 10))
			await frames(20)
			pl.speed = 2.0
			for i in 5:
				pl.walk_to(Vector3(0, 0, 7.5))
				while not pl.arrived():
					await frames(1)
				pl.walk_to(Vector3(0, 0, 8.5))
				while not pl.arrived():
					await frames(1)
			await frames(15)
	quit()
