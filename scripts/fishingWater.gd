extends Sprite2D

@export var water_shader : Shader = preload("res://shaders/waterFishing.gdshader")
@export var mask_texture : Texture2D = preload("res://assets/water_mask.png")
@export var fish : Sprite2D
@export_range(0.0, 1.0) var fill := 0.55   
@export_range(0.0,1.0) var refill_per_second := 0.0
@export var mouth_y := 19.0


@export_group("Feel")
@export var stiffness := 40.0
@export var wave_spread := 600.0
@export var damping := 2.5
@export var gravity := 140.0
@export var splash_speed := 4.0
@export var splash_amount := 0.35

const PAD := 24
const MAX_DROPS := 48

var _size : Vector2i
var _ratio := Vector2.ONE

var _mask : Image
var _row_count : PackedInt32Array
var _floor : PackedInt32Array
var _left := 0
var _right := 0
var capacity := 0.0
var _volume := 0.0
var _h := PackedFloat32Array()
var _v := PackedFloat32Array()
var _surface := PackedFloat32Array()
var _drops : Array[Dictionary] = []
var _slosh := 0.0
var _slosh_v := 0.0
var _mat : ShaderMaterial
var _used := Rect2()
var _prev_center := Vector2.INF
var _last_pos := Vector2.ZERO
var _last_vel := Vector2.ZERO


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mask = mask_texture.get_image()
	if _mask.is_compressed():
		_mask.decompress()
	_size = _mask.get_size()
	assert(_size.x < 128, "Raise Surface[128] in shader for wider output pls")
	assert(texture != null, "SET THE BOTTLE TEXTURE DUMBASS")
	_ratio = get_rect().size / Vector2(_size)
	if not is_equal_approx(_ratio.x,_ratio.y):
		push_warning("Way different proportions within mask and Texture, pls fix it")
	if material is ShaderMaterial and material.shader == water_shader:
		material = null
	_row_count.resize(_size.y)
	_floor.resize(_size.x)
	_left = _size.x
	for y in _size.x:
		for x in _size.x:
			if _is_inside(x,y):
				_row_count[y] += 1
				_floor[x] = y + 1
				_left = mini(_left,x)
				_right = maxi(_right,x)
				capacity += 1
	_volume = capacity * fill
	_h.resize(_size.x)
	_v.resize(_size.x)
	_surface.resize(128)
	
	_mat = ShaderMaterial.new()
	_mat.shader = water_shader
	_mat.set_shader_parameter("mask", mask_texture)
	_mat.set_shader_parameter("canvas_size",Vector2(_size))
	_mat.set_shader_parameter("pad", float(PAD))
	var quad := ColorRect.new()
	quad.material = _mat
	quad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quad.position = get_rect().position - Vector2(PAD,PAD) * _ratio
	quad.size = Vector2(_size) + Vector2(PAD,PAD) * 2.0
	add_child(quad)
	_last_pos = global_position

func _physics_process(delta: float) -> void:
	_volume = minf(_volume + refill_per_second * delta, capacity)
	refill()
	_slosh_from_movement(delta)
	_stir(delta)
	_step_waves(delta)
	update_surface()
	_step_drops(delta)
	_send_to_shader()

func bump(strength : float) -> void:
	_slosh_v += strength

func refill() -> void:
	_volume = capacity * fill

func _slosh_from_movement(delta : float) -> void:
	var vel := (global_position - _last_pos) / delta / (global_scale * _ratio)
	var accel := (vel - _last_vel) / delta
	_last_pos = global_position
	_last_vel = vel
	_slosh_v += clampf(accel.x, -2000.0, 2000.0) * delta
	_slosh_v += (-30.0 * _slosh - 1.5 * _slosh_v) * delta
	_slosh = clampf(_slosh + _slosh_v * delta,-8.0,8.0)


func _fish_rect() -> Rect2:
	var r := fish.get_rect()
	if fish.hframes == 1 and fish.vframes == 1 and not fish.region_enabled:
		if not _used.has_area():
			var img := fish.texture.get_image()
			if img.is_compressed():
				img.decompress()
			_used = Rect2(img.get_used_rect())
		r = Rect2(r.position + _used.position, _used.size)
	var to_art := global_transform.affine_inverse() * fish.global_transform
	var out: Rect2 = to_art * r
	out.position -= get_rect().position
	return Rect2(out.position / _ratio, out.size / _ratio)

func _stir(delta : float) -> void:
	if fish == null or fish.texture == null or not fish.is_visible_in_tree():
		_prev_center = Vector2.INF
		return
	var r := _fish_rect()
	var center := r.get_center()
	if _prev_center == Vector2.INF:
		_prev_center = center
		return
	var vel := ((center - _prev_center) / delta).limit_length(220.0)
	_prev_center = center
	var speed := vel.length()
	if speed < 2.0:
		return
	for x in range(_left,_right +1):
		var px := x + 0.5
		var surf := _surface[x]
		if px < r.position.x or px > r.end.x or surf >= _floor[x]:
			continue
		if r.end.y < surf or r.position.y > _floor[x]:
			continue                                
		var side := clampf((px - center.x) / maxf(r.size.x * 0.5, 1.0), -1.0, 1.0)
		var at_surface := r.position.y <= surf + 1.0
		var strength := 1.0 if at_surface else 0.3
		var push := -vel.y * 0.5 + vel.x * side * 0.4
		_v[x] = lerpf(_v[x], push, 0.25 * strength)
		if at_surface and speed > splash_speed:
			var chance := clampf((speed - splash_speed) / 100.0, 0.0, 1.0) * splash_amount
			if randf() < chance:
				_spawn_drop(Vector2(px, surf - 0.5), Vector2(
						vel.x * 0.35 + randf_range(-18.0, 18.0),
						-speed * randf_range(0.4, 0.9)))
func _spawn_drop(pos: Vector2, vel: Vector2) -> void:
	if _drops.size() >= MAX_DROPS or _volume < 1.0:
		return
	_volume -= 1.0                                    
	_drops.append({"pos": pos, "vel": vel, "in": true})
func _is_inside(x : int, y : int) -> bool:
	return x >= 0 and y >= 0 and x < _size.x and y < _size.y and _mask.get_pixel(x,y).r > 0.5

func _step_waves(delta: float) -> void: # I swear to god I hated this function so much... I NEED THIS TO JUST WORK
	for x in range(_left, _right + 1):
		var l := _h[maxi(x - 1, _left)]
		var r := _h[mini(x + 1, _right)]
		_v[x] += (-stiffness * _h[x] - damping * _v[x] + wave_spread * (l + r - 2.0 * _h[x])) * delta
	var mean := 0.0
	for x in range(_left, _right + 1):
		_h[x] = clampf(_h[x] + _v[x] * delta, -10.0, 10.0)
		mean += _h[x]
	mean /= _right - _left + 1
	for x in range(_left, _right + 1):
		_h[x] -= mean

func _step_drops(delta: float) -> void:
	for i in range(_drops.size() - 1, -1, -1):
		var d := _drops[i]
		var pos: Vector2 = d.pos
		var vel: Vector2 = d.vel
		vel.y += gravity * delta
		var steps := maxi(1, ceili(vel.length() * delta / 0.8))
		var done := false
		for s in steps:
			var next := pos + vel * delta / steps
			if d["in"]:
				if pos.y < mouth_y and next.y >= mouth_y:
					d["in"] = _is_inside(floori(next.x), floori(next.y)) 
				elif next.y >= mouth_y and not _is_inside(floori(next.x), floori(next.y)):
					vel.x *= -0.4                 
					next.x = pos.x
				var x := floori(next.x)
				if d["in"] and vel.y > 0.0 and x >= _left and x <= _right and next.y >= minf(_surface[x], _floor[x]):
					_volume = minf(_volume + 1.0, capacity)
					_v[x] -= vel.y * 0.12
					done = true
					break
			elif next.y >= mouth_y and next.x > _left - 3 and next.x < _right + 4 and next.y < _size.y - 2:
				vel.x = 14.0 if next.x > (_left + _right) * 0.5 else -14.0 
				next.x = pos.x + vel.x * delta / steps
			pos = next
		if done or pos.y > _size.y + PAD or pos.x < -PAD or pos.x > _size.x + PAD:
			_drops.remove_at(i)
		else:
			d.pos = pos
			d.vel = vel

func _send_to_shader() -> void:
	var points := PackedVector2Array()
	for d in _drops:
		points.append(d.pos)
	points.resize(MAX_DROPS)
	_mat.set_shader_parameter("surface", _surface)
	_mat.set_shader_parameter("drops", points)
	_mat.set_shader_parameter("drop_count", _drops.size())

#I need ts to be flat despite current
func _level() -> float:
	var left_over := _volume
	for y in range(_size.y - 1, -1, -1):
		var n := _row_count[y]
		if n == 0:
			continue
		if left_over <= n:
			return y + 1.0 - left_over / n
		left_over -= n
	return 0.0

func update_surface() -> void:
	var level := _level()
	var mid := (_left + _right) * 0.5
	var half := maxf((_right - _left) * 0.5,1.0)
	_surface.fill(999.0)
	if _volume < 0.5:
		return
	for x in range(_left,_right + 1):
		_surface[x] = level - _h[x] - _slosh * (x-mid) / half
