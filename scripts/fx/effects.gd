class_name Effects
extends Node3D
## Short-lived visual effects: tracers, muzzle flashes, impacts, score pop-ups.

const TRACER_PLAYER := Color("ffe9a0")
const TRACER_ENEMY := Color("ff7a5c")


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
	mat.albedo_color = colour
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var direction := (to - from) / length
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	node.global_transform = Transform3D(Basis.looking_at(direction, up), (from + to) * 0.5)
	node.scale = Vector3(1.0, 1.0, length)
	var tween := node.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.09)
	tween.tween_callback(node.queue_free)


func muzzle_flash(at: Vector3, size: float = 1.0) -> void:
	var flash := Build.sphere(0.07 * size, Color("fff2b0"))
	flash.material_override = Build.material(Color("fff2b0"), 3.0, true)
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flash)
	flash.global_position = at
	flash.scale = Vector3.ONE * randf_range(0.8, 1.5)
	var tween := flash.create_tween()
	tween.tween_interval(0.04)
	tween.tween_callback(flash.queue_free)


func impact(at: Vector3, normal: Vector3, colour: Color, amount: int = 8) -> void:
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.explosiveness = 1.0
	puff.amount = amount
	puff.lifetime = 0.45
	puff.direction = normal
	puff.spread = 45.0
	puff.initial_velocity_min = 1.5
	puff.initial_velocity_max = 4.5
	puff.gravity = Vector3(0.0, -9.0, 0.0)
	puff.scale_amount_min = 0.5
	puff.scale_amount_max = 1.2
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.06
	puff.mesh = mesh
	puff.material_override = Build.material(colour)
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puff)
	puff.global_position = at
	puff.emitting = true
	var tween := puff.create_tween()
	tween.tween_interval(0.9)
	tween.tween_callback(puff.queue_free)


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
