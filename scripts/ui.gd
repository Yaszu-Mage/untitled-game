extends Control
@onready var staminaBar := $bottomLeft/progressbar as TextureProgressBar
func _ready() -> void:
	Global.staminaChanged.connect(updateBar)
	
	
func updateBar(stamina):
	staminaBar.value = stamina
@onready var rich_text_label: RichTextLabel = $middle/PanelContainer/HBoxContainer/RichTextLabel


func getText() -> String:
	var text = rich_text_label.text
	return text
