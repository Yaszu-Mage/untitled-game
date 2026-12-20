extends Node3D

@export var triggerNode = self
var interactSpriteOn = false
@onready var sprite: Sprite3D = $sprite


func _process(delta: float) -> void:
	if interactSpriteOn and sprite.modulate != Color(1,1,1,1):
		sprite.modulate = Color(1,1,1,lerp(float(sprite.modulate.a),1.0,0.4))
	if !interactSpriteOn and sprite.modulate != Color(1,1,1,0):
		sprite.modulate = Color(1,1,1,lerp(float(sprite.modulate.a),0.0,0.4))

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and interactSpriteOn:
		triggerNode.trigger()

func _on_area_3d_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		interactSpriteOn = false


func _on_area_3d_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		interactSpriteOn = true
