extends Control
@onready var staminaBar := $bottomLeft/progressbar as TextureProgressBar
func _ready() -> void:
	Global.staminaChanged.connect(updateBar)
	Global.saySomething.connect(saySomething)
	Global.hideDialog.connect(hideDialog)

var cancelWords : bool = false
var queuedWords : Array = []
var queuedTitle : Array = []
var activeSpeaking : bool = false
func updateBar(stamina):
	staminaBar.value = stamina
@onready var textBox : RichTextLabel = $middle/PanelContainer/HBoxContainer/RichTextLabel
@onready var nameBox : RichTextLabel =  $middle/PanelContainer/HBoxContainer/Name
var textCooldown : float = 0.05
var punctuationCooldown : float = 0.05
var punctuation = [",",".","?","!","-",";"]
var speechId = 0


func saySomething(words : String, title : String):
	if activeSpeaking:
		queuedTitle.append(title)
		queuedWords.append(words)
		cancelWords = true
		return
	activeSpeaking = true
	textBox.clear()
	showDialog()
	textBox.text = ""
	speechId += 1
	var heldId = speechId
	for ch in words:
		var heldCooldown = textCooldown
		for punct in punctuation:
			if ch == punct:
				heldCooldown += punctuationCooldown
		if cancelWords:
			activeSpeaking = false
			cancelWords = false
			if queuedWords.size() >= 1 and queuedTitle.size() >= 1:
				saySomething(queuedWords[0],queuedTitle[0])
				queuedWords.remove_at(0)
				queuedTitle.remove_at(0)
			break
		await get_tree().create_timer(heldCooldown).timeout
		if speechId != heldId:
			break
		textBox.text += ch
		
	activeSpeaking = false

func showDialog():
	$middle/Portrait.visible = true
	$middle/PanelContainer.visible = true
func hideDialog():
	$middle/Portrait.visible = false
	$middle/PanelContainer.visible = false
