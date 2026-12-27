@tool
extends EditorScenePostImport

func _post_import(scene: Node) -> Object:
	_set_nearest_recursive(scene)
	return scene

func _set_nearest_recursive(node: Node) -> void:
	if node is MeshInstance3D and node.mesh:
		for i in range(node.mesh.get_surface_count()):
			var mat : Material = node.mesh.surface_get_material(i)
			if mat is BaseMaterial3D:
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				
	for child in node.get_children():
		_set_nearest_recursive(child)
