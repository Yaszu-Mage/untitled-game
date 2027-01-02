class_name fish
extends Resource


@export var name : String
@export var description : String
@export var texture : Texture
#higher weight higher difficulty eh?
@export var weight : float



func become3D(parent : Node3D, position : Vector3):
	var sprite = Sprite3D.new()
	sprite.texture = texture
	sprite.billboard = 2
	sprite.shaded =  true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	parent.add_child(sprite)
	sprite.position = position



func becomeItem() -> item:
	var instance = item.new(name,texture,description)
	return instance
