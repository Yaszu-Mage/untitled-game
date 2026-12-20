extends CharacterBody3D


const SPEED = 5.0
const JUMP_VELOCITY = 4.5
@export var draw_depth := 0.35
var interactSpriteOn = false
var playerIsinBoat = false
func _physics_process(delta: float) -> void:
	if Global.water != null:
		#print(Global.water.isAboveWater(self,draw_depth))
		#print(Global.water.distFromWater(self,draw_depth))
		global_position.y = lerp(global_position.y,Global.water.globalWaterY(self,draw_depth),1.0)
	move_and_slide()

@onready var sprite: Sprite3D = $sprite

func trigger():
	pass
