extends CharacterBody3D


const SPEED = 5.0
const JUMP_VELOCITY = 4.5
@export var draw_depth := 0.5

func _physics_process(delta: float) -> void:
	# Add the gravity.
	print(isAboveWater())
	print(distFromWater())
	global_position.y = lerp(global_position.y,globalWaterY(),1.0)
	move_and_slide()

func isAboveWater() -> bool:
	return self.global_position.y >= globalWaterY()

func distFromWater() -> float:
	return self.global_position.y - globalWaterY()

func globalWaterY() -> float:
	return (Global.water.global_position.y + -Global.water.get_height(global_position.x,global_position.z) + draw_depth)
