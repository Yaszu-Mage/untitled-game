extends Node3D
@onready var camera: Camera3D = $Camera3D
var dragging := false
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
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	camera.position = Vector3(-distance,0,0)
	_fit_ship()
	get_viewport().size_changed.connect(_fit_ship)

func _fit_ship() -> void:
	var meshes := ship.find_children("*", "MeshInstance3D", true, false)
	if ship is MeshInstance3D:
		meshes.append(ship)
	if meshes.is_empty():
		return
	var box: AABB = meshes[0].global_transform * meshes[0].get_aabb()
	for mesh in meshes:
		box = box.merge(mesh.global_transform * mesh.get_aabb())

	# Orbit the middle of the ship, and fit a sphere around it on screen
	global_position = box.get_center()
	var size := get_viewport().get_visible_rect().size
	var half_v := deg_to_rad(camera.fov) / 2.0
	var half_h := atan(tan(half_v) * size.x / size.y)
	min_distance = box.size.length() / 2.0 / sin(min(half_v, half_h)) * margin
	max_distance = max(max_distance, min_distance)
	_zoom(0.0)

func _process(delta: float) -> void:
	if !dragging:
		rotation.y -= spinSpeed * sensitivity

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(-zoom_step)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(zoom_step)
	elif event is InputEventMouseMotion and dragging:
		if not event.button_mask & MOUSE_BUTTON_LEFT:
			dragging = false
			return
		rotation.y -= event.relative.x * sensitivity
		rotation.x = clamp(
			rotation.x - event.relative.y * sensitivity,
			deg_to_rad(min_pitch),
			deg_to_rad(max_pitch)
		)

func _zoom(amount: float) -> void:
	distance = clamp(distance + amount, min_distance, max_distance)
	camera.position.x = -distance
