extends Control
@onready var staminaBar := $bottomLeft/progressbar as TextureProgressBar
@onready var healthBar: TextureProgressBar = $topRight/TextureProgressBar
@onready var player: AudioStreamPlayer = $player
@onready var death_panel: PanelContainer = $deathPanel
@onready var full_box: MarginContainer = $fullBox

var speaker := AudioStreamPlayer.new()
func _ready() -> void:
	popUpWindow(full_box)
	speaker.volume_db = -5
	add_child(speaker)
	Global.staminaChanged.connect(updateBar)
	Global.saySomething.connect(saySomething)
	Global.hideDialog.connect(hideDialog)
	Global.healthChanged.connect(updateHealth)
	Global.death.connect(death)
	Global.openMenu.connect(openMenu)
@onready var chat_interaction: Node3D = $ChatInteraction

func openMenu():
	pass

func death():
	death_panel.visible = true
	$player.play()
	await $player.finished
	chat_interaction.trigger()
	$middle.visible = true

var cancelWords : bool = false
var queuedWords : Array = []
var queuedTitle : Array = []
var queuedFonts : Array = []
var queuedSounds : Array = []
var queuedProfiles : Array = []
var activeSpeaking : bool = false
func updateBar(stamina):
	staminaBar.value = stamina
func updateHealth(health):
	healthBar.value = health
@onready var textBox : RichTextLabel = $middle/PanelContainer/HBoxContainer/RichTextLabel
@onready var nameBox : RichTextLabel =  $middle/PanelContainer/HBoxContainer/Name
@onready var portrait: TextureRect = $middle/Portrait
var textCooldown : float = 0.05
var punctuationCooldown : float = 0.05
var punctuation = [",",".","?","!","-",";"]
var speechId : int = 0
var fontBank = {
	Global.validChatTypes.Normal : load("res://assets/fonts/daydream_3/daydream.otf"),
	Global.validChatTypes.Kit : load("res://assets/fonts/Cat paw.ttf"),
	Global.validChatTypes.Carmen : load("res://assets/KiwiSoda.ttf")
}
var queue : Array[Dictionary] = [] 
func saySomething(words : String, title : String, font : Global.validChatTypes, sound : AudioStream, profile : Texture) -> void:
	queue.append({"words" : words, "title" : title, "font" : font, "sound" : sound, "profile" : profile})
	if activeSpeaking:
		speechId += 1
	else:
		runQueue()

func runQueue() -> void:
	activeSpeaking = true
	while not queue.is_empty():
		await speakLine(queue.pop_front())
	activeSpeaking = false

func speakLine(line : Dictionary) -> void:
	speechId += 1
	var heldId := speechId
	showDialog()
	textBox.text = ""
	nameBox.text = line.title
	print(line.profile)
	portrait.texture = line.profile
	textBox.add_theme_font_override("normal_font", fontBank.get(line.font))
	match line.font:
		Global.validChatTypes.Normal:
			textBox.add_theme_font_size_override("normal_font_size",10)
		Global.validChatTypes.Kit:
			textBox.add_theme_font_size_override("normal_font_size",16)
		Global.validChatTypes.Carmen:
			textBox.add_theme_font_size_override("normal_font_size",16)
	speaker.stream = line.sound
	for ch in line.words:
		speaker.play()
		var cooldown := textCooldown
		if ch in punctuation:
			cooldown += punctuationCooldown
		await get_tree().create_timer(cooldown).timeout
		if heldId != speechId:
			break
		textBox.text += ch
		speaker.stop()
	speaker.stop()
		

#func saySomething(words : String, title : String, font : Global.validChatTypes, sound : AudioStream, profile : Texture):
#	if activeSpeaking:
#		queuedTitle.append(title)
#		queuedWords.append(words)
#		queuedFonts.append(font)
#		queuedSounds.append(sound)
#		queuedProfiles.append(profile)
#		cancelWords = true
#		return
#	activeSpeaking = true
#	textBox.clear()
#	showDialog()
#	textBox.text = ""
#	textBox.add_theme_font_override("normal_font",fontBank.get(font))
#	match font:
#		Global.validChatTypes.Normal:
#			textBox.add_theme_font_size_override("normal_font_size",10)
#		Global.validChatTypes.Kit:
#			textBox.add_theme_font_size_override("normal_font_size",16)
#	speechId += 1
#	var heldId = speechId
#	nameBox.text = title
#	portrait.texture = profile
#	for ch in words:
#		var speak = AudioStreamPlayer.new()
#		speak.stream = sound
#		add_child(speak)
#		speak.play()
#		speak.volume_db = -5
#		var heldCooldown = textCooldown
#		for punct in punctuation:
#			if ch == punct:
#				heldCooldown += punctuationCooldown
#		if cancelWords:
#			activeSpeaking = false
#			cancelWords = false
#			if queuedWords.size() >= 1 and queuedTitle.size() >= 1:
#				saySomething(queuedWords[0],queuedTitle[0],queuedFonts[0],queuedSounds[0],queuedProfiles[0])
#				queuedWords.remove_at(0)
#				queuedTitle.remove_at(0)
#				queuedFonts.remove_at(0)
#				queuedSounds.remove_at(0)
#				queuedProfiles.remove_at(0)
#			break
#		await get_tree().create_timer(heldCooldown).timeout
#		if speechId != heldId:
#			break
#		textBox.text += ch
#		speak.stop()
#	activeSpeaking = false

func showDialog():
	$middle.visible = true
	$middle/Portrait.visible = true
	$middle/PanelContainer.visible = true
	
var hasDialogFinished = 0
func hideDialog():
	$middle.visible = false
	$middle/Portrait.visible = false
	$middle/PanelContainer.visible = false
	speaker.stop()
	speechId += 1
	queue.clear()
	portrait.visible = false
	if Global.isDead:
		hasDialogFinished += 1
@onready var dead_nova: TextureRect = $deadNova


func _process(delta: float) -> void:
	if hasDialogFinished == 2 and dead_nova.modulate != Color(1,1,1,1):
		dead_nova.modulate = Color(1,1,1,lerp(dead_nova.modulate.a,1.0,0.2))


func popUpWindow(node : Control):
	node.visible = true
	node.scale = Vector2.ZERO
	while node.scale.x != 1:
		node.scale = Vector2(lerpf(node.scale.x,1.0,0.2),lerpf(node.scale.y,1.0,0.2))
		await get_tree().create_timer(1.0)
