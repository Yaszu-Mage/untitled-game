extends MeshInstance3D

@export var tip_offset := Vector3(0,7.865, 0)
@export var segment_count := 20 
@export var line_length := 1.2
@export var min_length := 0.3
@export var max_length := 12.0
@export var cast_length := 9.0
@export var reel_speed = 3.0
@export var cast_speed := 8.0
@export var cast_lift := 4.0
@export var gravity := 9.8
@export_range(0.0,1.0) var damping := 0.98
@export var iterations := 30
@export var width : = 0.01
@export var color := Color(0.0, 0.0, 0.0, 1.0)
var current := PackedVector3Array()
var previous := PackedVector3Array()
var line_mesh := ImmediateMesh.new()
var bobber := MeshInstance3D.new()
# how far the end of the line is pulled under the surface
var dip := 0.0
# FishingSystem turns this off while it controls the line length
var manual_reel := true
@onready var rest_length := line_length

@onready var rod := get_parent() as Node3D


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	material_override = mat
	mesh = line_mesh

	var ball := SphereMesh.new()
	ball.radius = 0.06
	ball.height = 0.12
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(0.9, 0.15, 0.1)
	ball.material = red
	bobber.mesh = ball
	bobber.visible = false
	add_child(bobber)

	reset_line()
	Global.fishing_line = self

func hook_position() -> Vector3:
	return current[segment_count]

func retract() -> void:
	line_length = rest_length
	dip = 0.0
	manual_reel = true
	bobber.visible = false
	reset_line()

func reset_line() -> void:
	var tip := rod.to_global(tip_offset)
	current.resize(segment_count + 1)
	for i in current.size():
		current[i] = tip + Vector3.DOWN * line_length * i / segment_count
	previous = current.duplicate()


func cast() -> void:
	var cam := get_viewport().get_camera_3d()
	var forward := -cam.global_basis.z
	forward.y = 0.0
	var velocity := forward.normalized() * cast_speed + Vector3.UP * cast_lift
	var step := 1.0 / Engine.physics_ticks_per_second
	line_length = cast_length
	bobber.visible = true
	for i in range(1,current.size()):
		previous[i] = current[i] - velocity * step * i / segment_count


func _physics_process(delta: float) -> void:
	var tip := rod.to_global(tip_offset)
	if tip.distance_to(current[0]) > 3.0:
		reset_line()
	var reel := Input.get_axis("down","up")
	if manual_reel:
		line_length = clampf(line_length + reel * reel_speed * delta, min_length, max_length)
	for i in range(1,current.size()):
		var velocity := (current[i] - previous[i]) * damping
		previous[i] = current[i]
		current[i] += velocity + Vector3.DOWN * gravity * delta * delta
	var segment := line_length / segment_count
	for _n in iterations:
		current[0] = tip
		for i in segment_count:
			var diff := current[i + 1] - current[i]
			var dist := diff.length()
			if dist <= segment:
				continue
			var correction := diff * (1.0 - segment / dist)
			if i == 0:
				current[i + 1] -= correction
			else:
				current[i] += correction * 0.5
				current[i + 1] -= correction * 0.5
	if Global.water:
		for i in range(1, current.size()):
			var p:= current[i]
			var surface : float = Global.water.get_height(p.x,p.z)
			if p.y < surface:
				p.y = surface
				current[i] = p
				previous[i] = previous[i].lerp(p,0.2)
				if i == segment_count and dip > 0.0:
					current[i].y = surface - dip
	bobber.position = current[segment_count]
	_draw_line()

func _draw_line() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	line_mesh.clear_surfaces()
	line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in current.size():
		var along := current[mini(i + 1,segment_count)] - current[maxi(i- 1,0)]
		var side := along.cross(cam.global_position - current[i]).normalized() * width * 0.5
		line_mesh.surface_add_vertex(current[i] + side)
		line_mesh.surface_add_vertex(current[i] - side)
	line_mesh.surface_end()
