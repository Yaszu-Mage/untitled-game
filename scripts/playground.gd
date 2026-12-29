extends Node3D

@export var nightEnvironment : Environment
@export var dayEnvironment : Environment
@export var daylightEnergy = 1
@export var nightlightEnergy = 0.1



func _process(delta: float) -> void:
	var processedTime = 0
	print(delta)
