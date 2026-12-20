extends MeshInstance3D
var wave_time := 0.0
var mat = ShaderMaterial

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mat = material_override as ShaderMaterial
	if mat == null:
		mat = get_active_material(0) as ShaderMaterial
	if mat == null:
		push_error("WATER HAS NO SHADER MATERIAL ON OVERRIDE OR SURFACE 0")
	Global.water = self


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	wave_time += delta
	mat.set_shader_parameter("wave_time",wave_time)


func get_height(x : float, z: float) -> float:
	var freq : float = mat.get_shader_parameter("waveFreq")
	var speed : float = mat.get_shader_parameter("waveSpeed")
	var amp : float = mat.get_shader_parameter("waveHeight")
	var w := sin(x * freq + wave_time * speed) + sin(z * freq *0.8 + wave_time * speed * 1.3 )
	return global_position.y + w * 0.5 * amp


func isAboveWater(comparator : Node3D,draw_depth : float) -> bool:
	return comparator.global_position.y >= globalWaterY(comparator,draw_depth)

func distFromWater(comparator : Node3D,draw_depth : float) -> float:
	return comparator.global_position.y - globalWaterY(comparator,draw_depth)

func globalWaterY(comparator : Node3D,draw_depth : float) -> float:
	return (global_position.y - get_height(comparator.global_position.x,comparator.global_position.z) + draw_depth)
