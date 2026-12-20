extends Node3D
@export var chat : Array[quote] = []

func trigger():
	Global.converse()
	for quoteInstance in chat:
		Global.queueWords(quoteInstance.words,quoteInstance.title,quoteInstance.font,quoteInstance.sound,quoteInstance.profile)
		await get_tree().create_timer(0.1).timeout
