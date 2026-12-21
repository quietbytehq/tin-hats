class_name InkLines
## Comic ink lines round everything on screen. Attach to a camera once.


static func attach(camera: Camera3D) -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	quad.flip_faces = true
	sheet.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/ink_lines.gdshader")
	material.render_priority = 100
	sheet.material_override = material
	sheet.extra_cull_margin = 16384.0
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.name = "InkLines"
	camera.add_child(sheet)
	return sheet
