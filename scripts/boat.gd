extends CharacterBody3D


const SPEED = 5.0
const JUMP_VELOCITY = 4.5
@export var draw_depth := 0.35
var interactSpriteOn = false
var playerIsinBoat = false
func _physics_process(delta: float) -> void:
	# Add the gravity.
	if interactSpriteOn and sprite.modulate != Color(1,1,1,1):
		sprite.modulate = Color(1,1,1,lerp(float(sprite.modulate.a),1.0,0.4))
	if !interactSpriteOn and sprite.modulate != Color(1,1,1,0):
		sprite.modulate = Color(1,1,1,lerp(float(sprite.modulate.a),0.0,0.4))
	if Global.water != null:
		#print(Global.water.isAboveWater(self,draw_depth))
		#print(Global.water.distFromWater(self,draw_depth))
		global_position.y = lerp(global_position.y,Global.water.globalWaterY(self,draw_depth),1.0)
	move_and_slide()

@onready var sprite: Sprite3D = $sprite

func _on_interact_box_body_entered(body: Node3D) -> void:
	print("entered")
	print(body.is_in_group("player"))
	if body.is_in_group("player") and playerIsinBoat == false:
		print("enabled")
		interactSpriteOn = true


func _on_interact_box_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		print("disabled")
		interactSpriteOn = false
