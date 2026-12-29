extends Node3D


@export var dayDuration : float = 1028.0
@export_range(0.0,24.0) var time_of_day : float = 6.0
@export var keyframes : Array[TimeKeyframe] = []
@export var sun :DirectionalLight3D
@export var worldEnvironment : WorldEnvironment

const FLOAT_PROPS  : Array[StringName] = [
	&"ambient_light_energy", &"ambient_light_sky_contribution",
	&"background_energy_multiplier", &"tonemap_exposure",
	&"fog_light_energy", &"glow_intensity"
]
const COLOR_PROPS : Array[StringName] = [
	&"background_color", &"ambient_light_color", &"fog_light_color",
]
const SKY_PROPS : Array[StringName] = [
	&"sky_top_color", &"sky_horizon_color", &"ground_bottom_color",
	&"ground_horizon_color", &"energy_multiplier"
]

var _keys : Array[TimeKeyframe] = []
var _env : Environment

func _ready() -> void:
	for key in keyframes:
		_keys.append(key)
	if _keys.is_empty():
		push_warning("NO NO KEYFRAMES DUMBASS")
		set_process(false)
		return
	_keys.sort_custom(func(a: TimeKeyframe, b: TimeKeyframe) -> bool: return a.hour < b.hour)
	_env = _keys[0].environment.duplicate()
	if _env.sky:
		_env.sky = _env.sky.duplicate()
		if _env.sky.sky_material:
			_env.sky.sky_material = _env.sky.sky_material.duplicate()
	worldEnvironment.environment = _env


func _process(delta: float) -> void:
	time_of_day = fposmod(time_of_day + delta * 24.0 / dayDuration, 24.0)
	worldEnvironment.environment = _env
	_update_visuals()


func _update_visuals() -> void:
	var index := _keys.size() - 1
	for i in _keys.size():
		if _keys[i].hour <= time_of_day:
			index = i
	var from := _keys[index]
	var to := _keys[(index + 1) % _keys.size()]
	var span := fposmod(to.hour - from.hour, 24.0)
	var weight := 0.0
	if span > 0.0:
		weight = fposmod(time_of_day - from.hour, 24.0) / span
	_blend_environment(from.environment, to.environment, weight)
	_update_light(from, to, weight)
	

func _blend_environment(a : Environment, b: Environment, weight : float) -> void:
	for prop in FLOAT_PROPS:
		_env.set(prop,lerpf(a.get(prop),b.get(prop),weight))
	for prop in COLOR_PROPS:
		_env.set(prop, a.get(prop).lerp(b.get(prop), weight))
	_env.fog_enabled = a.fog_enabled or b.fog_enabled
	_env.fog_density = lerpf(
		a.fog_density if a.fog_enabled else 0.0,
		b.fog_density if b.fog_enabled else 0.0,
		weight
		)
	if not (_env.sky and a.sky and b.sky):
		return
	var target := _env.sky.sky_material as ProceduralSkyMaterial
	var sky_a := a.sky.sky_material as ProceduralSkyMaterial
	var sky_b := b.sky.sky_material as ProceduralSkyMaterial
	if target and sky_a and sky_b:
		for prop in SKY_PROPS:
			target.set(prop,lerp(sky_a.get(prop),sky_b.get(prop),weight))

func _update_light(from : TimeKeyframe, to : TimeKeyframe,weight : float) -> void:
	var angle := 90.0 - time_of_day * 15.0
	var elevation := sin(deg_to_rad(-angle))
	if elevation < 0.0:
		angle += 180.0
	sun.rotation_degrees.x = angle
	var horizon_fade := clampf(absf(elevation) * 6.0, 0.0, 1.0)
	sun.light_energy = lerpf(from.light_energy,to.light_energy, weight) * horizon_fade
	sun.light_color = from.light_color.lerp(to.light_color,weight)
