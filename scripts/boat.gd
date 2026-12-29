extends CharacterBody3D

@onready var sit : Node3D = $sit_interaction

const SPEED = 7.0
const JUMP_VELOCITY = 4.5
@export var draw_depth := 0.35
var interactSpriteOn = false
var TURN_SPEED = 1.5
const ACCEL = 4.0
const DRAG = 2.0
func _physics_process(delta: float) -> void:
	var target_velocity := Vector3.ZERO
	var water_y: float = Global.water.globalWaterY(self, draw_depth)
	var distanceFromWater = global_position.y - water_y
	print("distance ", distanceFromWater)
	if sit.isActive:
		Global.playerIsinBoat = true
		
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var input_dir := Input.get_vector("left", "right", "up", "down")
			if distanceFromWater > 0.1:
				input_dir = Vector2.ZERO
			rotate_y(-input_dir.x * TURN_SPEED * delta)
			target_velocity = -global_transform.basis.x * -input_dir.y * SPEED
		print("player in boat")
	else:
		Global.playerIsinBoat = false
	var rate := ACCEL if target_velocity != Vector3.ZERO else DRAG
	velocity.x = move_toward(velocity.x, target_velocity.x, rate * SPEED * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, rate * SPEED * delta)
	if Global.water != null:
		
		global_position.y = lerp(global_position.y, water_y, 1.0 - exp(-10.0 * delta))
		velocity.y = 0.0
	move_and_slide()


func trigger():
	pass
