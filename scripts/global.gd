extends Node

signal staminaChanged
var cameraPivot
signal saySomething
signal hideDialog
var health = 100
var activeFish : Array[fish] = []
var conversationActive : bool = false
var hasInteractedInWater : bool = false
var names : Array = []
@export var defaultDrawDepth = 0.35
signal healthChanged
signal death
var conversation : Array = []
var inventory : Array[item]  = []
var fonts : Array = []
var sounds : Array = []
var profiles : Array = []
var water : MeshInstance3D
var player : Node3D
var playerIsinBoat = false
var fishing_line : MeshInstance3D
signal throwHook
var canFish = false
signal fishing_fishined(caught : bool)
signal equip
enum validChatTypes {
	Normal,
	Kit,
	Carmen
}

var rand = RandomNumberGenerator.new()


func _ready() -> void:
	healthChanged.connect(checkDeath)
	#queueWords("fuh","Meursault","normal","normal")
	#queueWords("I look up, the sun is shining the same way it did the day I killed mother", "Meursault","normal","normal")
	#queueWords("Existence is unbearably discomforting,", "Meursault","kit","kit")
	#queueWords("Freedom terrifying, definitions arbitrary and fragile", "Meursault","normal","normal")
	equip.emit("none")
	fishing_fishined.connect(finishedFishing)
	constructWeights()


func constructWeights():
	#fish
	for fish in activeFish:
		pass

func finishedFishing(caught : bool):
	if caught:
		print("caught!")
		
		

var isDead = false
func checkDeath(health):
	
	if health <= 0:
		print("killed")
		await get_tree().create_timer(0.3).timeout
		death.emit()
		isDead = true
signal openMenu
func queueWords(words : String, title : String, font : validChatTypes, sound : AudioStream,profile : Texture):
	names.append(title)
	conversation.append(words)
	fonts.append(font)
	sounds.append(sound)
	profiles.append(profile)
	if !conversationActive:
		conversationActive = true 
		converse()

func converse():
	if conversation.size() >= 1 and names.size() >= 1:
		print("removal of ", conversation[0], " ",names[0])
		saySomething.emit(conversation[0],names[0],fonts[0],sounds[0],profiles[0])
		conversation.remove_at(0)
		names.remove_at(0)
		fonts.remove_at(0)
		sounds.remove_at(0)
		profiles.remove_at(0)
	else:
		conversationActive = false
		hideDialog.emit()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("continue"):
		converse()
