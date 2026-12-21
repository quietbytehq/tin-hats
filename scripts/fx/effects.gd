class_name Effects
extends Node3D
## Short-lived visual effects: tracers, muzzle flashes, impacts, dust puffs
## and score pop-ups.

const TRACER_PLAYER := Color("ffe9a0")
const TRACER_ENEMY := Color("ff8a66")


## A camera-facing square carrying a soft round texture.
func _sprite(inner: Color, outer: Color, size: float, additive: bool) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = Build.blob_texture(inner, outer)
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.disable_receive_shadows = true
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func tracer(from: Vector3, to: Vector3, colour: Color, width: float = 0.035) -> void:
	var length := from.distance_to(to)
	if length < 0.2:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, width, 1.0)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(colour.r * 1.6, colour.g * 1.6, colour.b * 1.6, 1.0)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var direction := (to - from) / length
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	node.global_transform = Transform3D(Basis.looking_at(direction, up), (from + to) * 0.5)
	node.scale = Vector3(1.0, 1.0, length)
	var tween := node.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.1)
	tween.tween_callback(node.queue_free)


func muzzle_flash(at: Vector3, size: float = 1.0) -> void:
	var flash := _sprite(Color(1.0, 0.97, 0.75, 1.0), Color(1.0, 0.6, 0.1, 0.0), 0.55 * size, true)
	add_child(flash)
	flash.global_position = at
	flash.scale = Vector3.ONE * randf_range(0.8, 1.3)
	var light := OmniLight3D.new()
	light.light_color = Color("ffd27a")
	light.light_energy = 2.2 * size
	light.omni_range = 4.5
	flash.add_child(light)
	var tween := flash.create_tween()
	tween.tween_property(flash, "scale", flash.scale * 0.4, 0.06)
	tween.tween_callback(flash.queue_free)


## A soft cloud of dust or smoke that swells and fades.
func puff(at: Vector3, colour: Color, size: float = 0.6, seconds: float = 0.45) -> void:
	var cloud := _sprite(Color(colour.r, colour.g, colour.b, 0.75), Color(colour.r, colour.g, colour.b, 0.0), size, false)
	add_child(cloud)
	cloud.global_position = at
	cloud.scale = Vector3.ONE * 0.4
	var mat := cloud.material_override as StandardMaterial3D
	var tween := cloud.create_tween()
	tween.set_parallel(true)
	tween.tween_property(cloud, "scale", Vector3.ONE * 1.6, seconds).set_ease(Tween.EASE_OUT)
	tween.tween_property(cloud, "global_position:y", at.y + size * 0.6, seconds)
	tween.tween_property(mat, "albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	tween.set_parallel(false)
	tween.tween_callback(cloud.queue_free)


func impact(at: Vector3, normal: Vector3, colour: Color, amount: int = 8) -> void:
	puff(at + normal * 0.08, colour.lightened(0.25), 0.3 + 0.03 * amount, 0.35)
	var chips := CPUParticles3D.new()
	chips.one_shot = true
	chips.explosiveness = 1.0
	chips.amount = amount
	chips.lifetime = 0.45
	chips.direction = normal
	chips.spread = 45.0
	chips.initial_velocity_min = 1.5
	chips.initial_velocity_max = 4.5
	chips.gravity = Vector3(0.0, -9.0, 0.0)
	chips.scale_amount_min = 0.5
	chips.scale_amount_max = 1.2
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.06
	chips.mesh = mesh
	chips.material_override = Build.material(colour)
	chips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chips)
	chips.global_position = at
	chips.emitting = true
	var tween := chips.create_tween()
	tween.tween_interval(0.9)
	tween.tween_callback(chips.queue_free)


func popup_text(at: Vector3, text: String, colour: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 44
	label.outline_size = 10
	label.modulate = colour
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	add_child(label)
	label.global_position = at + Vector3(0.0, 0.5, 0.0)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", at.y + 1.6, 0.9)
	tween.tween_property(label, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tween.tween_property(label, "outline_modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)
