extends CharacterBody3D


@onready var camera := $cambod/SpringArm3D/Camera3D as Camera3D
@onready var cameraPivot := $cambod as Node3D
@onready var camDist: SpringArm3D = $cambod/SpringArm3D

@onready var springArm := $cambod/SpringArm3D as SpringArm3D
@onready var mesh := $MeshInstance3D as MeshInstance3D
@onready var collisionShape := $CollisionShape3D as CollisionShape3D
@export_range(0.0,1) var sense = 0.009



#Constants
@export var tilt_limit = deg_to_rad(25)
const SPEED = 5.0

const JUMP_VELOCITY = 4.5
const MAX_STAMINA = 100
const MAX_JUMPS = 2
const WALL_RUNTIME = 1.5
const WALL_GRAVITY = 3.0
#Variables
#When sprinting move 1.3 times faster
var SPRINT_BOOST = 1.3
@export var stamina = 100
#Logic Holders
@export var canSprint = true
@export var isSprinting = false
var isInWater = false
var isWallRunning := false
var wallRunTime := 0.0
var wallJunmpLock := 0.0
var wallNormal := Vector3.ZERO
var wallDirection := Vector3.ZERO
var lastWallNormal := Vector3.ZERO
var jumpCount = 0
#Sprint Cooldown in seconds
var sprintCooldown = 1.5
@onready var audioPlayer : AudioStreamPlayer = $AudioStreamPlayer
var electricShock = load("res://assets/electricshock.mp3")
func _ready(): 
	springArm.add_excluded_object(get_rid())
	Global.cameraPivot = cameraPivot
	var plane = $"../water/waterCollision/water".mesh as PlaneMesh
	grid_step = Vector2(
		plane.size.x / float(plane.subdivide_width + 1) * scale.x,
		plane.size.y / float(plane.subdivide_depth + 1) * scale.z
		)
	Global.death.connect(death)
	Global.player = self
	$water.visible = true
	if OS.has_feature("web"):
		camera.far = 25
	var env := get_world_3d().environment
	env.fog_depth_begin = camera.far * 0.4
	env.fog_depth_end = camera.far * 0.9
	Global.equip.connect(equip)
	
@onready var fishing_rod: Node3D = $cambod/fishingRod

func equip(val : String):
	var what = val.to_lower()
	match what:
		"fishingrod":
			Global.canFish = not fishing_rod.visible
			fishing_rod.visible = not fishing_rod.visible
var disabled = false
var holdPosition = Vector3.ZERO
var holdNode
func toggleOff(node : Node3D):
	disabled = true
	sprite.visible = false
	self.global_position = node.global_position
	holdPosition = node.global_position
	holdNode = node
	$CollisionShape3D.disabled = true
func toggleOn():
	$CollisionShape3D.disabled = false
	sprite.visible = true
	disabled = false
	holdNode.toggleOff()
	self.global_position.y += 0.8
	holdNode = null

var dead = false
func death():
	dead = true
	audioPlayer.stop()
@export var grid_step : Vector2
@export var cameraBoatDistance = 10.0
@export var push_force: float = 5.0
@export var cameraNormalDistance = 3.0
func _physics_process(delta: float) -> void:
	
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		if collider is RigidBody3D:
			var push_direction = -collision.get_normal()
			push_direction.y = 0
			collider.apply_central_impulse(push_direction.normalized() * push_force)
	if Global.playerIsinBoat and camDist.spring_length != cameraBoatDistance:
		camDist.spring_length = lerpf(camDist.spring_length,cameraBoatDistance,0.5)
	elif Global.playerIsinBoat == false and camDist.spring_length != cameraNormalDistance:
		camDist.spring_length = lerpf(camDist.spring_length,cameraNormalDistance,0.5)
	if disabled == true:
		self.global_position = holdPosition
		holdPosition = holdNode.global_position
		if Global.playerIsinBoat:
			$water.global_position = Vector3(snappedf(holdPosition.x,grid_step.x),0.0,snappedf(holdPosition.z,grid_step.y))
			$water.global_rotation = Vector3.ZERO
		return
	$water.global_position = Vector3(snappedf(global_position.x,grid_step.x),0.0,snappedf(global_position.z,grid_step.y))
	$water.global_rotation = Vector3.ZERO
	if dead:
		self.global_position = Vector3(1000,1000,1000)
		audioPlayer.stop()
	
	# Add the gravity.
	if !is_on_floor():
		pass
	if !Global.water.isAboveWater(self,Global.defaultDrawDepth):
		#controlled shock
		Global.health -= 1;
		if not audioPlayer.playing:
			audioPlayer.stream = electricShock
			audioPlayer.play()
		Global.healthChanged.emit(Global.health)
		global_position.y = lerp(global_position.y,Global.water.globalWaterY(self,Global.defaultDrawDepth),0.8)
		move_and_slide()
	if not is_on_floor() and not is_on_wall_only() and Global.water.isAboveWater(self,Global.defaultDrawDepth):
		velocity += get_gravity() * delta
	if canSprint and !isSprinting:
		stamina = clampf(stamina + 0.5, 0, 100)
		Global.staminaChanged.emit(stamina)
	if !notAtLimit():
		isSprinting = false
		setSprintTimer()
	if is_on_floor():
		jumpCount = 0
	# Handle jump.
	if Input.is_action_pressed("sprint") and canSprint and notAtLimit():
		isSprinting = true
		stamina = clampf(stamina -1,0,100)
		if stamina <= 0:
			setSprintTimer()
		Global.staminaChanged.emit(stamina)

	if Input.is_action_just_released("sprint"):
		isSprinting = false
		setSprintTimer()
	if Input.is_action_just_pressed("jump") and jumpCount <= MAX_JUMPS:
		velocity.y = JUMP_VELOCITY
		jumpCount += 1
		if jumpCount >= 1 and !is_on_floor():
			$GPUParticles3D.emitting = true
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("left", "right", "up", "down")
	var direction := (Basis(Vector3.UP, cameraPivot.rotation.y) * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if is_on_wall_only():
		#wall run
		velocity += get_wall_normal() * 2 + ((get_gravity() * delta) / 1.2) * direction.x
	var SPRINT_MULTIPLIER = 1
	if isSprinting:
		SPRINT_MULTIPLIER = SPRINT_BOOST
	if direction and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		velocity.x = direction.x * SPEED * SPRINT_MULTIPLIER
		velocity.z = direction.z * SPEED * SPRINT_MULTIPLIER
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	move_and_slide()
	updateAnimation()
	$water.global_position.y = 0

func notAtLimit() -> bool:
	if stamina > 0 and canSprint:
		return true
	return false

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") and disabled == true:
		toggleOn()
	if event.is_action_pressed("esc"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cameraPivot.rotation.x -= event.screen_relative.y * sense
		cameraPivot.rotation.x = clampf(cameraPivot.rotation.x, -tilt_limit, tilt_limit)
		cameraPivot.rotation.y += -event.screen_relative.x * sense


const ANIMS = ["forward","forwardRight","Right","awayRight","away","awayLeft","Left","forwardLeft"]
const MOVE_THRESHOLD = 0.1
const FLICKING = 5.0
var dirIndex := 0
const TURN_SPEED = 6.0
var facingYaw := 0.0
@onready var sprite: AnimatedSprite3D = $sprite

func updateAnimation() -> void:
	var move := Vector3(velocity.x, 0, velocity.z)
	var prefix := "idle_"

	if move.length() >= MOVE_THRESHOLD:
		prefix = "walk_"
		facingYaw = atan2(-move.x, -move.z)
	var angle := rad_to_deg(wrapf(cameraPivot.global_rotation.y - facingYaw, -PI, PI))
	var diff := wrapf(angle - dirIndex * 45.0, -180.0, 180.0)
	if absf(diff) > 22.5 + FLICKING:
		dirIndex = posmod(roundi(angle / 45.0), 8)
	var anim: String = prefix + ANIMS[dirIndex]
	if sprite.animation == anim and sprite.is_playing():
		return
	var keepFrame := String(sprite.animation).begins_with(prefix)
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(anim)
	if keepFrame:
		sprite.set_frame_and_progress(frame, progress)
	


func setSprintTimer():
	canSprint = false
	await get_tree().create_timer(sprintCooldown).timeout
	canSprint = true
