shader_type spatial;
// Black ink line round a model: the mesh drawn again, slightly fattened,
// inside out and unlit. The line keeps a steady width on screen.
render_mode unshaded, cull_front;

uniform float width = 0.02;
uniform vec4 ink : source_color = vec4(0.06, 0.05, 0.07, 1.0);

void vertex() {
	float distance_to_eye = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * width * clamp(distance_to_eye / 6.0, 0.6, 3.0);
}

void fragment() {
	ALBEDO = ink.rgb;
}
