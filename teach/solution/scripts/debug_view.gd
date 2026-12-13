extends Node
## Debug view: shows what each zombie's state machine is thinking.
## Over every agent: a billboard label with its state name and colour (grey
## IDLE, yellow ALERT, red CHASE / ATTACK, dark grey DEAD) and, while it is
## IDLE, a flat ring on the floor at NOTICE_RANGE. F3 shows and hides it.
## It only reads the agents; the label and ring are children of their agent,
## so they are freed with it. On by default in these arenas, because the
## flicker in Exercise 2 is much easier to see than to count.
## Written by Claude Code.

const Fsm := preload("res://scripts/zombie_fsm.gd")
const COLORS := {
	Fsm.State.IDLE: Color(0.72, 0.72, 0.72),
	Fsm.State.ALERT: Color(1.0, 0.86, 0.1),
	Fsm.State.CHASE: Color(1.0, 0.18, 0.12),
	Fsm.State.ATTACK: Color(1.0, 0.18, 0.12),
	Fsm.State.DEAD: Color(0.35, 0.35, 0.35),
}

@export var enabled := true
var _ring_mesh: TorusMesh


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("toggle_ai_debug"):
		enabled = not enabled
	for a in get_tree().get_nodes_in_group("agents"):
		_show(a)


func _show(a: Node3D) -> void:
	var label := a.get_node_or_null("DebugLabel") as Label3D
	var ring := a.get_node_or_null("DebugRing") as MeshInstance3D
	if label == null:
		label = Label3D.new()
		label.name = "DebugLabel"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 64
		label.outline_size = 16
		label.pixel_size = 0.014
		label.position = Vector3(0, 2.3, 0)
		a.add_child(label)
	if ring == null:
		ring = MeshInstance3D.new()
		ring.name = "DebugRing"
		ring.mesh = _ring()
		ring.position = Vector3(0, 0.03, 0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.add_child(ring)
	var s: int = a.state
	label.visible = enabled
	label.text = Fsm.name_of(s)
	label.modulate = COLORS.get(s, Color.WHITE)
	ring.visible = enabled and s == Fsm.State.IDLE


func _ring() -> TorusMesh:
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = Fsm.NOTICE_RANGE - 0.05
		_ring_mesh.outer_radius = Fsm.NOTICE_RANGE + 0.05
		_ring_mesh.rings = 96
		_ring_mesh.ring_segments = 4
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.85, 0.85, 0.85)
		_ring_mesh.material = m
	return _ring_mesh
