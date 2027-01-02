class_name item
extends Resource

@export var name : String
@export var texture : Texture
@export var description : String

func _init(n : String, tex : Texture, desc : String) -> void:
	self.name = n
	self.texture = tex
	self.description = desc
