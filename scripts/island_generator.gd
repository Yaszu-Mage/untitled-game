@tool
extends MeshInstance3D

@export var heightmap: Texture2D:
	set(value):
		if heightmap and heightmap.changed.is_connected(gen):
			heightmap.changed.disconnect(gen)
		heightmap = value
		if heightmap:
			heightmap.changed.connect(gen)
		gen()
@export var heightmap_falloff := false:
	set(value):
		heightmap_falloff = value
		gen()

@export var size := 4:
	set(value):
		size = maxi(value, 2)
		gen()
@export var cell := 1.0:
	set(value):
		cell = value
		gen()
@export var height := 30.0:
	set(value):
		height = value
		gen()
@export var mountain_scale := 1.0:
	set(value):
		mountain_scale = value
		gen()
@export_range(0.0, 1.0) var mountain_start := 0.5:
	set(value):
		mountain_start = value
		gen()
@export var sea_level := 0.2:
	set(value):
		sea_level = value
		gen()
@export var falloff := 2.5:
	set(value):
		falloff = value
		gen()
@export var seed := randi():
	set(value):
		seed = value
		gen()

@onready var collision = $"../CollisionShape3D2"

func _ready() -> void:
	gen()

func gen():
	if Engine.is_editor_hint():
		if not is_node_ready():
			return

	var img: Image = null
	if heightmap:
		img = heightmap.get_image()
		if img == null:
			return
		if img.is_compressed():
			img.decompress()

	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4

	var n := size + 1
	var half := size / 2.0
	var h := PackedFloat32Array()
	h.resize(n * n)
	for z in n:
		for x in n:
			var v: float
			if img:
				v = sample(img, float(x) / size, float(z) / size)
			else:
				v = noise.get_noise_2d(x, z) * 0.5 + 0.5
			if img == null or heightmap_falloff:
				var d := Vector2(x - half, z - half).length() / half
				v *= clampf(1.0 - pow(d, falloff), 0.0, 1.0)
			if v > mountain_start:
				v = mountain_start + (v - mountain_start) * mountain_scale
			h[z * n + x] = maxf(v - sea_level, 0.0) * height

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vtx := func(x: int, z: int):
		var y: float = h[z * n + x]
		st.set_uv(Vector2(float(x) / size, float(z) / size))
		st.add_vertex(Vector3((x - half) * cell, y, (z - half) * cell))
	for z in size:
		for x in size:
			vtx.call(x, z);     vtx.call(x + 1, z);     vtx.call(x, z + 1)
			vtx.call(x + 1, z); vtx.call(x + 1, z + 1); vtx.call(x, z + 1)
	st.generate_normals()
	mesh = st.commit()
	#collision.shape = mesh.create_trimesh_shape()
	if is_inside_tree():
		global_position = Vector3(0, -5, 0)

func sample(img: Image, u: float, v: float) -> float:
	var w := img.get_width()
	var d := img.get_height()
	var px := u * (w - 1)
	var py := v * (d - 1)
	var x0 := int(px)
	var y0 := int(py)
	var x1 := mini(x0 + 1, w - 1)
	var y1 := mini(y0 + 1, d - 1)
	var top := lerpf(img.get_pixel(x0, y0).r, img.get_pixel(x1, y0).r, px - x0)
	var bottom := lerpf(img.get_pixel(x0, y1).r, img.get_pixel(x1, y1).r, px - x0)
	return lerpf(top, bottom, py - y0)
