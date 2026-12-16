@tool
extends MeshInstance3D

@export var size := 4
@export var cell := 1.0
@export var height := 30.0
@export var sea_level := 0.2
@export var falloff := 2.5
@export var seed := randi()
@onready var collision = $"../CollisionShape3D"
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	gen()

func gen():
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	
	var n := size + 1
	var half := size / 2
	var h := PackedFloat32Array()
	h.resize(n * n)
	for z in n:
		for x in n:
			var v := noise.get_noise_2d(x,z) * 0.5 + 0.5
			var d := Vector2(x - half, z - half).length() / half
			var mask := clampf(1.0 - pow(d,falloff),0.0,1.0)
			h[z*n +x] = clampf(v*mask - sea_level,0.0,1.0) * height
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vtx := func(x: int, z: int):
		var y: float = h[z * n + x]
		st.set_uv(Vector2(float(x) / size, float(z) / size))
		st.add_vertex(Vector3((x - half) * cell, y, (z - half) * cell))
	for z in size:
		for x in size:
			vtx.call(x, z);     vtx.call(x + 1, z); vtx.call(x, z + 1)
			vtx.call(x + 1, z); vtx.call(x + 1, z + 1); vtx.call(x, z + 1)
	st.generate_normals()
	mesh = st.commit()
	var shape = mesh.create_trimesh_shape()
	collision.shape = shape
	self.global_position = Vector3(0,-5,0)
