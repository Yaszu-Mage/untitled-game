extends Node3D
@onready var sprite: AnimatedSprite3D = $sprite
@onready var marker_3d: Node3D = $Marker3D
@export var isActive = false
# Called when the node enters the scene tree for the first time.
func trigger():
	Global.player.toggleOff(marker_3d)
	sprite.visible = true
	isActive = true

func toggleOff():
	sprite.visible = false
	isActive = false

var inputCounter = 0
func _input(event: InputEvent) -> void:
	inputCounter = 0
func _process(delta: float) -> void:
	if inputCounter >= 1028:
		pass
		#sleep
	inputCounter += 1
