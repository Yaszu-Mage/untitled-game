class_name InventorySlot
extends Node

@export var itemTexture : TextureRect
@export var itemDescription : RichTextLabel


func clear():
	itemTexture.texture = null
	itemDescription.text = ""
