extends Node


signal bite


enum State {IDLE, CASTING, WAITING, BITE, REELING}

@export var activeFish : Array[fish] = []
@export var meter : TextureProgressBar
@export var bottle : Sprite2D

@export_group("Timing")
@export var cast_timeout := 3.0
@export var wait_time := Vector2(2.0,6.0)
@export var bite_window := 1.2
@export var calm_time := Vector2(1.2,2.8)
@export var pull_time := Vector2(0.6,1.3)

@export_group("Reeling")
@export_range(0.0,3.0) var difficulty := 1.0
@export var reel_gain := 0.18
@export var slip_calm := 0.03
@export var slip_pull := 0.12
@export var tension_reel := 0.35
@export var tension_pull := 0.6
@export var tension_relax := 0.5


var state := State.IDLE
var progress := 0.0
var tension := 0.0
var pulling := false
var _timer := 0.0
var _start_length := 0.0
var _prompt := Label.new()
var _prompt_time := 0.0

func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt.offset_top = -96.0
	_prompt.offset_bottom = -64.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_prompt)
	_show_reel_ui(false)
	Global.activeFish = activeFish

func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or Global.isDead or not Global.canFish:
		return
	if not (event is InputEventMouseButton and event.pressed) or Global.fishing_line == null:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT and state != State.IDLE:
		_stop("")
	elif event.button_index == MOUSE_BUTTON_LEFT:
		match state:
			State.IDLE:
				cast()
			State.WAITING:
				_stop("")
			State.BITE:
				start_reeling()
func _physics_process(delta: float) -> void:
	_prompt_time -= delta
	if _prompt_time <= 0.0 and state in [State.IDLE, State.CASTING, State.WAITING]:
		_prompt.text = ""
	if state == State.IDLE:
		return
	if Global.isDead or not is_instance_valid(Global.fishing_line) or not Global.canFish:
		_stop("")
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	_timer -= delta
	match state:
		State.CASTING:
			if _timer < cast_timeout - 0.4 and hook_in_water():
				_wait()
			elif _timer <= 0.0:
				_stop("Didn't reach the water... cast again!")
		State.WAITING:
			if not hook_in_water():
				_stop("")
			elif _timer <= 0.0:
				_start_bite()
		State.BITE:
			if _timer <= 0.0:
				Global.fishing_line.dip = 0.0
				_wait()
				_say("Missed it...")
		State.REELING:
			_reel(delta,Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
		
func cast() -> void:
	Global.fishing_line.retract()
	Global.fishing_line.cast()
	Global.throwHook.emit()
	_prompt.text = ""
	_timer = cast_timeout
	state = State.CASTING
	_say("Casting...")
	print("Casting")
	

func hook_in_water() -> bool:
	if Global.water == null:
		return false
	var hook : Vector3 = Global.fishing_line.hook_position()
	if hook.y > Global.water.get_height(hook.x,hook.z) + 0.1:
		return false
	var query := PhysicsRayQueryParameters3D.create(hook + Vector3.UP * 30.0, hook)
	if Global.player is CollisionObject3D:
		query.exclude = [Global.player.get_rid()]
	return Global.fishing_line.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _wait() -> void:
	state = State.WAITING
	_timer = randf_range(wait_time.x, wait_time.y)

func _start_bite() -> void:
	state = State.BITE
	_timer = bite_window
	Global.fishing_line.dip = 0.2
	_say("Bite! Start to reel in!")
	bite.emit()

func _reel(delta : float, reeling : bool) -> void:
	if _timer <= 0.0:
		pulling = not pulling
		var span := pull_time if pulling else calm_time
		_timer = randf_range(span.x, span.y)
		if pulling:
			bottle.bump(30.0)
	var pull := tension_pull * difficulty if pulling else 0.0
	if reeling:
		tension += (tension_pull + pull) * delta
		progress += reel_gain * delta
	else:
		tension += (pull * 0.4 - tension_relax) * delta
		progress -= (slip_pull * difficulty if pulling else slip_calm) * delta
	tension = clampf(tension, 0.0, 1.0)
	progress = clampf(progress, 0.0, 1.0)
	
	Global.fishing_line.line_length = _start_length * lerpf(1.1, 0.5,progress)
	Global.fishing_line.dip = 0.25 if pulling else 0.1
	_update_reel_ui()
	if tension >= 1.0:
		_stop("THE LINE SNAPPED :(", false)
	elif progress >= 1.0:
		_stop("I CAUGHT SOMETHING!", true)
	elif progress <= 0.0:
		_stop("Dang it it got away :<", false)

func start_reeling() -> void:
	state = State.REELING
	progress = 0.3
	tension = 0.3
	pulling = false
	_timer = randf_range(calm_time.x, calm_time.y)
	var line := Global.fishing_line
	_start_length = line.line_length
	line.manual_reel = false
	_show_reel_ui(true)
	_update_reel_ui()

func _update_reel_ui() -> void:
	meter.value = lerpf(meter.min_value, meter.max_value, progress)
	bottle.fill = tension
	_prompt.text = "IT'S PULLING! LET GO!" if pulling else "REEL THE THING IN"
	
	
func _say(text : String) -> void:
	_prompt.text = text
	_prompt_time = 1.5

func _stop(message : String, caught : Variant = null) -> void:
	state = State.IDLE
	if is_instance_valid(Global.fishing_line):
		Global.fishing_line.retract()
	_show_reel_ui(false)
	_say(message)
	if caught != null:
		Global.fishing_fishined.emit(caught)

func _show_reel_ui(shown : bool):
	meter.visible = shown
	bottle.visible = shown
	pass
