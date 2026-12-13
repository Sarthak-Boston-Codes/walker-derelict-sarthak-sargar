extends CharacterBody3D
## The zombie's body: the decision timer, movement and the swing counter.
## You do not need to edit this file; the brain is zombie_fsm.gd.
##
## Every physics tick it adds the tick's time to `time_in_state`,
## `since_attack` and a decision accumulator. When the accumulator passes
## DECISION_INTERVAL (0.1 s, every sixth tick at 60 ticks per second) it
## asks ZombieFsm.decide() for the next state, switches if the answer is
## different (resetting time_in_state), then asks should_swing().
## Movement happens on every tick, decisions only on decision ticks.
## In CHASE it walks straight at the player (no pathfinding: the
## arena_wall scene shows what that costs). Written by Claude Code.

signal state_changed(from: int, to: int)
signal swung

const Fsm := preload("res://scripts/zombie_fsm.gd")

@export var target_path: NodePath
@export var speed := 2.0
@export var start_state: Fsm.State = Fsm.State.IDLE
## Checks switch movement off so only the player changes the distance.
@export var move_enabled := true

var state: Fsm.State
var alive := true
var time_in_state := 0.0
var since_attack := 999.0
var swings := 0
var decisions := 0
var _acc := 0.0
var _target: Node3D


func _ready() -> void:
	add_to_group("agents")
	state = start_state
	_target = get_node_or_null(target_path) as Node3D


func distance_to_target() -> float:
	if _target == null:
		return INF
	var d := _target.global_position - global_position
	return Vector2(d.x, d.z).length()


func kill() -> void:
	alive = false


func _physics_process(delta: float) -> void:
	time_in_state += delta
	since_attack += delta
	_acc += delta
	if _acc >= Fsm.DECISION_INTERVAL - Fsm.EPS:
		_acc -= Fsm.DECISION_INTERVAL
		_decide()
	var want := Vector3.ZERO
	if move_enabled and state == Fsm.State.CHASE and _target != null:
		var d := _target.global_position - global_position
		d.y = 0.0
		if d.length() > Fsm.ATTACK_RANGE * 0.8:
			want = d.normalized() * speed
	velocity = Vector3(want.x, velocity.y - 20.0 * delta if not is_on_floor() else 0.0, want.z)
	move_and_slide()


func _decide() -> void:
	decisions += 1
	var ctx := {
		"alive": alive,
		"distance": distance_to_target(),
		"time_in_state": time_in_state,
		"since_attack": since_attack,
	}
	var next: Fsm.State = Fsm.decide(state, ctx)
	if next != state:
		var prev := state
		state = next
		time_in_state = 0.0
		state_changed.emit(prev, next)
	if state != Fsm.State.DEAD and Fsm.should_swing(state, ctx):
		swings += 1
		since_attack = 0.0
		swung.emit()
