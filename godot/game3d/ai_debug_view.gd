extends Node
## A9 debug view for the zombie FSM (CHANGE-BRIEF.md "Debug view").
## F3 (`toggle_ai_debug`) shows and hides, over every zombie, a billboard
## Label3D with its state name and colour (grey IDLE, yellow ALERT, red
## CHASE / ATTACK, dark grey DEAD), and for each IDLE zombie a flat ring on
## the floor at NOTICE_RANGE. Off by default; while off it does nothing at
## all, so it costs nothing while timing.
##
## It only reads zombie state. The label and ring are children of their
## zombie, so they are freed with it.

const ZombieFsm := preload("res://game3d/zombie_fsm.gd")

const LABEL := "AiDebugLabel"
const RING := "AiDebugRing"
const COLORS := {
	ZombieFsm.State.IDLE: Color(0.72, 0.72, 0.72),
	ZombieFsm.State.ALERT: Color(1.0, 0.86, 0.1),
	ZombieFsm.State.CHASE: Color(1.0, 0.18, 0.12),
	ZombieFsm.State.ATTACK: Color(1.0, 0.18, 0.12),
	ZombieFsm.State.DEAD: Color(0.35, 0.35, 0.35),
}

var enabled := false
var _ring_mesh: TorusMesh
var _ring_mat: StandardMaterial3D


static func attach(parent: Node) -> Node:
	var v: Node = (load("res://game3d/ai_debug_view.gd") as GDScript).new()
	v.name = "AiDebugView"
	parent.add_child(v)
	return v


func _ready() -> void:
	# Toggles and keeps labels current while the game is paused, like the HUD.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("toggle_ai_debug"):
		set_enabled(not enabled)
	if not enabled:
		return
	for z in get_tree().get_nodes_in_group("zombie_ai"):
		_show(z)


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		for z in get_tree().get_nodes_in_group("zombie_ai"):
			for n in [LABEL, RING]:
				var c := z.get_node_or_null(n)
				if c:
					c.queue_free()


func _show(z: Node3D) -> void:
	var label := z.get_node_or_null(LABEL) as Label3D
	var ring := z.get_node_or_null(RING) as MeshInstance3D
	if label == null or label.is_queued_for_deletion():
		label = Label3D.new()
		label.name = LABEL
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 56
		label.outline_size = 14
		label.pixel_size = 0.008
		label.position = Vector3(0, 2.4, 0)
		z.add_child(label)
	if ring == null or ring.is_queued_for_deletion():
		ring = MeshInstance3D.new()
		ring.name = RING
		ring.mesh = _ring()
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = Vector3(0, 0.04, 0)
		z.add_child(ring)
	var s: int = z.state
	label.text = ZombieFsm.name_of(s)
	label.modulate = COLORS.get(s, Color.WHITE)
	ring.visible = s == ZombieFsm.State.IDLE


func _ring() -> TorusMesh:
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = ZombieFsm.NOTICE_RANGE - 0.06
		_ring_mesh.outer_radius = ZombieFsm.NOTICE_RANGE + 0.06
		_ring_mesh.rings = 96
		_ring_mesh.ring_segments = 4
		_ring_mat = StandardMaterial3D.new()
		_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring_mat.albedo_color = Color(0.72, 0.72, 0.72, 0.55)
		_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_mesh.material = _ring_mat
	return _ring_mesh
