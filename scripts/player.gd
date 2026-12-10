extends CharacterBody3D


@onready var camera := $cambod/SpringArm3D/Camera3D as Camera3D
@onready var cameraPivot := $cambod as Node3D
@onready var springArm := $cambod/SpringArm3D as SpringArm3D
@onready var mesh := $MeshInstance3D as MeshInstance3D
@onready var collisionShape := $CollisionShape3D as CollisionShape3D
@export_range(0.0,1) var sense = 0.01



#Constants
@export var tilt_limit = deg_to_rad(75)
const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const MAX_STAMINA = 100
#Variables
@export var stamina = 100 
#Logic Holders
@export var canSprint = true

func _ready(): 
	springArm.add_excluded_object(get_rid())


func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("left", "right", "up", "down")
	var direction := (cameraPivot.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

func notAtLimit() -> bool:
	if stamina > 0 and canSprint:
		return true
	return false

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("esc"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cameraPivot.rotation.x -= event.screen_relative.y * sense
		cameraPivot.rotation.x = clampf(cameraPivot.rotation.x, -tilt_limit, tilt_limit)
		cameraPivot.rotation.y += -event.screen_relative.x * sense
	if event.is_action_pressed("sprint") and canSprint and notAtLimit():
		#okay now lets set a timer
		pass
