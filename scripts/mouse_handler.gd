extends Node


@export var arrow : Texture = preload("res://assets/stolenAssets/default.png")
@export var beam : Texture= preload("res://assets/stolenAssets/pointer.png")

func _ready() -> void:
	print("beam = ", beam)
	Input.set_custom_mouse_cursor(arrow, Input.CURSOR_ARROW, Vector2(0, 0))
	Input.set_custom_mouse_cursor(beam, Input.CURSOR_POINTING_HAND, Vector2(8, 0))
	get_tree().node_added.connect(_on_node_added)
	await get_tree().process_frame
	_apply_to_tree(get_tree().root)

func _apply_to_tree(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_apply_to_tree(child)

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		print("BUTTON: ", node.get_path())
		node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
