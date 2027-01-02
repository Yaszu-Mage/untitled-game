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
	constructInventory()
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
@onready var pingSystemParent = $ping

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

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("openTools"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		$ping/Pingbar.visible = true
		$ping/AnimationPlayer.play("on")
	if event.is_action_released("openTools"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		$ping/AnimationPlayer.play("off")
		await $ping/AnimationPlayer.animation_finished
		$ping/Pingbar.visible = false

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


var windowTweens : Dictionary = {}
const OPEN_MENU = preload("uid://c4inubpgjkac3")

func popUpWindow(node : Control) -> Tween:
	var tween := newWindowTween(node)
	node.set_meta("closing", false)
	if node.pivot_offset == Vector2.ZERO:
		node.pivot_offset_ratio = Vector2(0.5, 0.5)
	node.visible = true
	node.scale = Vector2.ZERO
	tween.tween_property(node, "scale", Vector2.ONE, 0.1)
	play_theme_sound(OPEN_MENU)
	return tween

func closeWindow(node : Control) -> Tween:
	var tween := newWindowTween(node)
	node.set_meta("closing", true)
	tween.tween_property(node, "scale", Vector2.ZERO, 0.1)
	tween.chain().tween_callback(node.hide)
	return tween

func newWindowTween(node : Control) -> Tween:
	if windowTweens.has(node):
		windowTweens[node].kill()
	var tween := create_tween().set_parallel(true)
	windowTweens[node] = tween
	return tween

func isHidden(node : Control) -> bool:
	return not node.visible or node.get_meta("closing", false)

@onready var mainBox: MarginContainer = $fullBox/MarginContainer
@onready var inventory: VBoxContainer = $fullBox/MarginContainer/Panel/Inventory
@onready var options: Panel = $fullBox/MarginContainer/Panel/Options
@onready var silly_people: Control = $SillyPeople

func _on_inventory_pressed() -> void:
	options.hide()
	if isHidden(mainBox) or mainBox.scale != Vector2.ONE:
		inventory.hide()
		popUpWindow(silly_people)
		await popUpWindow(mainBox).finished
		popUpWindow(inventory)
	elif isHidden(inventory):
		popUpWindow(inventory)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("exitMenu"):
		if isHidden(full_box):
			popUpWindow(silly_people)
			popUpWindow(full_box)
		else:
			closeWindow(silly_people)
			closeWindow(full_box)


func _on_options_pressed() -> void:
	inventory.hide()
	if isHidden(mainBox) or mainBox.scale != Vector2.ONE:
		options.hide()
		await popUpWindow(mainBox).finished
		popUpWindow(options)
	elif isHidden(options):
		popUpWindow(options)



func _on_fishing_pressed() -> void:
	Global.equip.emit("fishingrod")


@onready var item_list: GridContainer = $fullBox/MarginContainer/Panel/Inventory/MarginContainer/HBoxContainer/PanelContainer/MarginContainer/CenterContainer/ItemList
func constructInventory():
	for child in item_list.get_children():
		if child is VBoxContainer and child.name.is_valid_int():
			literalInventory.append(child)
	literalInventory.sort_custom(func (a,b): return int(a.name) < int(b.name))
	print(literalInventory)
	clearInventory()
var literalInventory : Array[VBoxContainer] = []

func clearInventory():
	Global.inventory = []
	for slot in literalInventory:
		clearSlot(slot)

func setSlot(slotnum : int, itm : item):
	var slot = literalInventory.get(slotnum)
	var icon : TextureRect = slot.get_node("backdrop").get_node("Container").get_node("Item")
	var text : RichTextLabel = slot.get_node("Name")
	text.text = itm.name
	icon.texture = itm.texture
	
func clearSlot(slot : VBoxContainer):
	var icon : TextureRect = slot.get_node("backdrop").get_node("Container").get_node("Item")
	var text : RichTextLabel = slot.get_node("Name")
	text.text = ""
	icon.texture = null
func updateInventory():
	if Global.inventory == []:
		clearInventory()
	for itm in Global.inventory.size():
		var itemInstance : item = Global.inventory.get(itm)
		setSlot(itm,itemInstance)
