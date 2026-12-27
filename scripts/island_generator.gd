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

@export_group("Flatten Under Meshes")
@export var flatten_meshes := true:
	set(value):
		flatten_meshes = value
		gen()
@export var flat_margin := 0.5:
	set(value):
		flat_margin = maxf(value, 0.0)
		gen()
@export var blend_distance := 6.0:
	set(value):
		blend_distance = maxf(value, 0.01)
		gen()
@export var embed := 0.05:
	set(value):
		embed = value
		gen()

@onready var collision = $"../CollisionShape3D2"

var _last_hash := 0
var _timer := 0.0

func _ready() -> void:
	gen()
	await get_tree().process_frame
	gen()

func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		return
	_timer += delta
	if _timer < 0.25:
		return
	_timer = 0.0
	if find_pads().hash() != _last_hash:
		gen()

func gen():
	if not Engine.is_editor_hint() and mesh:
		return
	if not is_node_ready() or not is_inside_tree():
		return

	global_position = Vector3(0, -5, 0)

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

	var pads := find_pads()
	_last_hash = pads.hash()
	print("Terrain: flattening under %d objects" % pads.size())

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
			var y := maxf(v - sea_level, 0.0) * height
			h[z * n + x] = flatten(Vector2(x - half, z - half) * cell, y, pads)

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
	if collision:
		collision.global_transform = global_transform
		collision.shape = mesh.create_trimesh_shape()

func find_pads() -> Array:
	var found := []
	if flatten_meshes and is_inside_tree():
		var root: Node = get_tree().edited_scene_root if Engine.is_editor_hint() else get_tree().current_scene
		if root == null:
			root = owner if owner else self
		_collect_pads(root, global_transform.affine_inverse(), found)
	var pads := []
	for pad in found:
		if not _is_stacked(pad, found):
			pads.append(pad)
	return pads

func _collect_pads(node: Node, to_terrain: Transform3D, pads: Array) -> void:
	if node == self or node.is_in_group("no_flatten"):
		return
	if node is Node3D and not node.visible:
		return
	if (node is MeshInstance3D and node.mesh) or (node is CSGShape3D and node.is_root_shape()):
		var box: AABB = to_terrain * node.global_transform * node.get_aabb()
		pads.append({
			"rect": Rect2(box.position.x, box.position.z, box.size.x, box.size.z),
			"y": box.position.y + embed,
		})
	for child in node.get_children():
		_collect_pads(child, to_terrain, pads)

func _is_stacked(pad: Dictionary, others: Array) -> bool:
	var rect: Rect2 = pad.rect
	for other in others:
		if pad.y - other.y <= 0.1:
			continue
		var base: Rect2 = other.rect
		var smaller := minf(rect.get_area(), base.get_area())
		if rect.intersection(base).get_area() > smaller * 0.5:
			return true
	return false

func flatten(point: Vector2, y: float, pads: Array) -> float:
	var reach := flat_margin + absf(cell) * 1.5
	var core := -INF
	var total := 0.0
	var weighted := 0.0
	var strongest := 0.0
	for pad in pads:
		var rect: Rect2 = pad.rect
		var target: float = pad.y
		var dx := maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0)
		var dz := maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0)
		var dist := Vector2(dx, dz).length() - reach
		if dist <= 0.0:
			core = maxf(core, target)
			continue
		var w := 1.0 - smoothstep(0.0, blend_distance, dist)
		if w <= 0.0:
			continue
		var influence := w / (1.001 - w)
		total += influence
		weighted += target * influence
		strongest = maxf(strongest, w)
	if core > -INF:
		return core
	if total > 0.0:
		return lerpf(y, weighted / total, strongest)
	return y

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
