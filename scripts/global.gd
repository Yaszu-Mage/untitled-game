extends Node

signal staminaChanged
var cameraPivot
signal saySomething
signal hideDialog
var conversationActive : bool = false
var hasInteractedInWater : bool = false
var names : Array = []
var conversation : Array = []
var water : MeshInstance3D
func _ready() -> void:
	queueWords("fuh","Meursault")
	queueWords("I look up, the sun is shining the same way it did the day I killed mother", "Meursault")
	queueWords("Existence is unbearably discomforting,", "Meursault")
	queueWords("Freedom terrifying, definitions arbitrary amd fragile", "Meursault")

func queueWords(words : String, title : String):
	names.append(title)
	conversation.append(words)
	if !conversationActive:
		conversationActive = true 
		converse()

func converse():
	if conversation.size() >= 1 and names.size() >= 1:
		print("removal of ", conversation[0], " ",names[0])
		saySomething.emit(conversation[0],names[0])
		conversation.remove_at(0)
		names.remove_at(0)
	else:
		hideDialog.emit()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("continue"):
		converse()
