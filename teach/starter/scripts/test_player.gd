extends CharacterBody3D
## The player stand-in. Three ways to move it:
##  - you drive it with WASD (a real Input map, as in a game);
##  - F4 toggles "wander": it walks to random points chosen by a SEEDED
##    RandomNumberGenerator, so the same seed gives the same walk every run
##    (good for watching the debug view without touching the keyboard);
##  - the checks call walk_to() / place_at() to put it at exact distances.
## Written by Claude Code.

@export var speed := 4.0
@export var wander_seed := 7
@export var wander := false
@export var arena_half := 14.0

var rng := RandomNumberGenerator.new()
var _goal: Variant = null # Vector3 or null


func _ready() -> void:
	add_to_group("player")
	rng.seed = wander_seed


## Put the player at `p` now (checks only).
func place_at(p: Vector3) -> void:
	global_position = Vector3(p.x, global_position.y, p.z)
	velocity = Vector3.ZERO
	_goal = null


## Walk in a straight line to `p` at `speed`.
func walk_to(p: Vector3) -> void:
	_goal = Vector3(p.x, global_position.y, p.z)


func arrived() -> bool:
	return _goal == null


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_wander"):
		wander = not wander
		_goal = null
	var want := Vector3.ZERO
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input != Vector2.ZERO:
		want = Vector3(input.x, 0, input.y) * speed
		_goal = null
	else:
		if _goal == null and wander:
			_goal = Vector3(rng.randf_range(-arena_half, arena_half), global_position.y, rng.randf_range(-arena_half, arena_half))
		if _goal != null:
			var d: Vector3 = (_goal as Vector3) - global_position
			d.y = 0.0
			if d.length() <= speed * delta:
				global_position = Vector3((_goal as Vector3).x, global_position.y, (_goal as Vector3).z)
				_goal = null
			else:
				want = d.normalized() * speed
	velocity = Vector3(want.x, 0.0, want.z)
	move_and_slide()
