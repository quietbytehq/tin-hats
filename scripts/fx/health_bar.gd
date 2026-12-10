class_name HealthBar3D
extends MeshInstance3D
## A small bar that always faces the camera, shown above troops.

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float fraction = 1.0;
uniform vec4 fill : source_color = vec4(0.5, 0.8, 0.3, 1.0);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	ALBEDO = UV.x <= fraction ? fill.rgb : vec3(0.07, 0.07, 0.08);
}
"""

static var _shader: Shader
var _material: ShaderMaterial


func setup(colour: Color, width: float = 0.7) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var quad := QuadMesh.new()
	quad.size = Vector2(width, 0.09)
	mesh = quad
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter("fill", colour)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_fraction(value: float) -> void:
	_material.set_shader_parameter("fraction", clampf(value, 0.0, 1.0))


static func clear_cache() -> void:
	_shader = null
