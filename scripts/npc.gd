extends CharacterBody3D
@onready var targetPosition : Vector3 = global_position
@onready var navAgent: NavigationAgent3D = $NavigationAgent3D
@export var movement_speed: float = 0.01
@onready var sprite: AnimatedSprite3D = $sprite

func _physics_process(delta: float) -> void:
	move_and_slide()
	updateAnimation()
	if not is_on_floor() and not is_on_wall_only():
		velocity += get_gravity() * delta
	if !Global.water.isAboveWater(self,Global.defaultDrawDepth):
		velocity.y = move_toward(velocity.y,Global.water.globalWaterY(self,Global.defaultDrawDepth),delta)
	if navAgent.is_navigation_finished():
		newPath()
	var nextPosition : Vector3 = navAgent.get_next_path_position()
	var direction : Vector3 = global_position.direction_to(nextPosition)
	direction.y = 0
	direction = direction.normalized()
	velocity += direction * movement_speed


const ANIMS = ["forward","forwardRight","Right","awayRight","away","awayLeft","Left","forwardLeft"]
const MOVE_THRESHOLD = 0.1
const FLICKING = 5.0
var dirIndex := 0
const TURN_SPEED = 6.0
var facingYaw := 0.0
func updateAnimation() -> void:
	var move := Vector3(velocity.x, 0, velocity.z)
	var prefix := "idle_"

	if move.length() >= MOVE_THRESHOLD:
		prefix = "walk_"
		facingYaw = atan2(-move.x, -move.z)
	var angle := rad_to_deg(wrapf(Global.cameraPivot.global_rotation.y - facingYaw, -PI, PI))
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
	
var waiting = false
func newPath():
	if waiting:
		return
	waiting = true
	await get_tree().create_timer(randi_range(1, 10)).timeout
	targetPosition = Vector3(randi_range(-32, 32), global_position.y, randi_range(-32, 32))
	navAgent.target_position = targetPosition
	waiting = false
