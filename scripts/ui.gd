extends Control
@onready var staminaBar := $bottomLeft/progressbar as TextureProgressBar
func _ready() -> void:
	Global.staminaChanged.connect(updateBar)
	
	
func updateBar(stamina):
	staminaBar.value = stamina
