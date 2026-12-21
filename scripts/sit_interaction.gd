extends Node3D

@onready var marker_3d: Node3D = $Marker3D
@export var isActive = false
# Called when the node enters the scene tree for the first time.
func trigger():
	Global.player.toggleOff(marker_3d)
	$sprite.visible = true
	isActive = true

func toggleOff():
	$sprite.visible = false
	isActive = false
