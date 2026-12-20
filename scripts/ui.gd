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
var activeSpeaking : bool = false
func updateBar(stamina):
	staminaBar.value = stamina
@onready var textBox : RichTextLabel = $middle/PanelContainer/HBoxContainer/RichTextLabel
@onready var nameBox : RichTextLabel =  $middle/PanelContainer/HBoxContainer/Name
var textCooldown : float = 0.05
var punctuationCooldown : float = 0.05
var punctuation = [",",".","?","!","-",";"]
var speechId = 0
var fontBank = {
	"normal" : preload("res://assets/fonts/daydream_3/daydream.otf"),
	"kit" : preload("res://assets/fonts/Cat paw.ttf")
}
var soundBank = {
	"normal" : preload("res://assets/speak.wav"),
	"kit" : preload("res://assets/sinsel.wav")
}

func saySomething(words : String, title : String, font : String, sound : String):
	if activeSpeaking:
		queuedTitle.append(title)
		queuedWords.append(words)
		queuedFonts.append(font)
		queuedSounds.append(sound)
		cancelWords = true
		return
	activeSpeaking = true
	textBox.clear()
	showDialog()
	textBox.text = ""
	textBox.add_theme_font_override("normal_font",fontBank.get(font))
	match font:
		"normal":
			textBox.add_theme_font_size_override("normal_font_size",10)
		"kit":
			textBox.add_theme_font_size_override("normal_font_size",16)
	speechId += 1
	var heldId = speechId
	for ch in words:
		var speak = AudioStreamPlayer.new()
		speak.stream = soundBank.get(sound)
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
				saySomething(queuedWords[0],queuedTitle[0],queuedFonts[0],queuedSounds[0])
				queuedWords.remove_at(0)
				queuedTitle.remove_at(0)
				queuedFonts.remove_at(0)
				queuedSounds.remove_at(0)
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
