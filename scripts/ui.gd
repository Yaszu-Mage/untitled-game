extends Control
@onready var staminaBar := $bottomLeft/progressbar as TextureProgressBar
func _ready() -> void:
	Global.staminaChanged.connect(updateBar)
	Global.saySomething.connect(saySomething)
	Global.hideDialog.connect(hideDialog)

var cancelWords : bool = false
var queuedWords : Array = []
var queuedTitle : Array = []
var queuedFonts : Array = []
var queuedSounds : Array = []
var queuedProfiles : Array = []
var activeSpeaking : bool = false
func updateBar(stamina):
	staminaBar.value = stamina
@onready var textBox : RichTextLabel = $middle/PanelContainer/HBoxContainer/RichTextLabel
@onready var nameBox : RichTextLabel =  $middle/PanelContainer/HBoxContainer/Name
@onready var portrait: TextureRect = $middle/Portrait
var textCooldown : float = 0.05
var punctuationCooldown : float = 0.05
var punctuation = [",",".","?","!","-",";"]
var speechId = 0
var fontBank = {
	Global.validChatTypes.Normal : preload("res://assets/fonts/daydream_3/daydream.otf"),
	Global.validChatTypes.Kit : preload("res://assets/fonts/Cat paw.ttf")
}

func saySomething(words : String, title : String, font : Global.validChatTypes, sound : AudioStream, profile : Texture):
	if activeSpeaking:
		queuedTitle.append(title)
		queuedWords.append(words)
		queuedFonts.append(font)
		queuedSounds.append(sound)
		queuedProfiles.append(profile)
		cancelWords = true
		return
	activeSpeaking = true
	textBox.clear()
	showDialog()
	textBox.text = ""
	textBox.add_theme_font_override("normal_font",fontBank.get(font))
	match font:
		Global.validChatTypes.Normal:
			textBox.add_theme_font_size_override("normal_font_size",10)
		Global.validChatTypes.Kit:
			textBox.add_theme_font_size_override("normal_font_size",16)
	speechId += 1
	var heldId = speechId
	nameBox.text = title
	portrait.texture = profile
	for ch in words:
		var speak = AudioStreamPlayer.new()
		speak.stream = sound
		add_child(speak)
		speak.play()
		speak.volume_db = -5
		var heldCooldown = textCooldown
		for punct in punctuation:
			if ch == punct:
				heldCooldown += punctuationCooldown
		if cancelWords:
			activeSpeaking = false
			cancelWords = false
			if queuedWords.size() >= 1 and queuedTitle.size() >= 1:
				saySomething(queuedWords[0],queuedTitle[0],queuedFonts[0],queuedSounds[0],queuedProfiles[0])
				queuedWords.remove_at(0)
				queuedTitle.remove_at(0)
				queuedFonts.remove_at(0)
				queuedSounds.remove_at(0)
				queuedProfiles.remove_at(0)
			break
		await get_tree().create_timer(heldCooldown).timeout
		if speechId != heldId:
			break
		textBox.text += ch
		speak.stop()
	activeSpeaking = false

func showDialog():
	$middle/Portrait.visible = true
	$middle/PanelContainer.visible = true
func hideDialog():
	$middle/Portrait.visible = false
	$middle/PanelContainer.visible = false
