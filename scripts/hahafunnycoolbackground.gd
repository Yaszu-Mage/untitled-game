extends TextureRect

@export var panel: Panel

func _ready():
	var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	material.set_shader_parameter("bg_color", style.bg_color)
