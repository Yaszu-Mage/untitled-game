extends Node3D
@export var chat : Array[quote] = []
@export var disabled = false
var fired = false
func trigger():
	Global.converse()
	if disabled and fired:
		return
	fired = true
	for quoteInstance in chat:
		Global.queueWords(quoteInstance.words,quoteInstance.title,quoteInstance.font,quoteInstance.sound,quoteInstance.profile)
		await get_tree().create_timer(0.1).timeout
		

func ready():
	if disabled:
		$Interaction.visible = false
