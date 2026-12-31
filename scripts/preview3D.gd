extends SubViewportContainer

@export var mesh : PackedScene
@onready var mesh_instance_3d: MeshInstance3D = $SubViewport/Node3D/MeshInstance3D
@onready var node_3d: Node3D = $SubViewport/Node3D
var instance : Node3D
@export var camera : Camera3D
@export var sensitivity := 0.01
@export var min_pitch := -80.0
@export var ship: Node3D
@export var max_pitch := 80.0
@export var zoom_step := 0.25
@export var min_distance := 5.0
@export var max_distance := 14.0
@export var margin := 1.1
@export var distance = 7
@export var spinSpeed = 0.5
func _ready() -> void:
	instance = mesh.instantiate()
	node_3d.add_child(instance)
	_fit_ship()


func _fit_ship() -> void:
	var meshes := instance.find_children("*", "MeshInstance3D", true, false)
	if instance is MeshInstance3D:
		meshes.append(instance)
	if meshes.is_empty():
		return
	var box: AABB = meshes[0].global_transform * meshes[0].get_aabb()
	for msh in meshes:
		box = box.merge(msh.global_transform * msh.get_aabb())
	instance.global_position = box.get_center()
	var calcSize := get_viewport().get_visible_rect().size
	var half_v := deg_to_rad(camera.fov) / 2.0
	var half_h := atan(tan(half_v) * calcSize.x / calcSize.y)
	min_distance = box.size.length() / 2.0 / sin(min(half_v, half_h)) * margin
	max_distance = max(max_distance, min_distance)
	_zoom(0.0)

func _zoom(amount: float) -> void:
	distance = clamp(distance + amount, min_distance, max_distance)
	camera.position.x = -distance
