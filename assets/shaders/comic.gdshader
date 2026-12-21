shader_type spatial;
// Comic-book shading: flat colour, one hard-edged shadow, and printed dots
// where light turns to shade.

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 flash : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float dot_size = 5.0;
// 0 gives a clean edge with no dots, for faces.
uniform float dots_on = 1.0;

void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = flash.rgb;
}

void light() {
	float lit = dot(NORMAL, LIGHT) * ATTENUATION;
	// Dots, on a grid turned 45 degrees like newsprint.
	vec2 p = mat2(vec2(0.7071, -0.7071), vec2(0.7071, 0.7071)) * FRAGCOORD.xy / dot_size;
	float d = length(fract(p) - 0.5);
	float edge = smoothstep(-0.02, 0.16, lit);
	float dots = 1.0 - step(edge * 0.72, d);
	float tone = max(step(0.16, lit), dots * step(-0.02, lit));
	tone = mix(step(0.06, lit), tone, dots_on);
	DIFFUSE_LIGHT += tone * clamp(LIGHT_COLOR / PI, vec3(0.0), vec3(0.34));
}
