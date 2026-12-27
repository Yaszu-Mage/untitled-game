extends Node3D


func _on_water_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		Global.hasInteractedInWater = true

func _ready() -> void:
	$water2.free()
