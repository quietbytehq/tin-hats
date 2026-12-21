shader_type spatial;
// Shading for AI-generated characters, whose colours are painted on the
// mesh points. Flat comic lighting, and the uniform is re-dyed to the
// soldier's team colour.

uniform float team_hue = -1.0;
uniform vec4 flash : source_color = vec4(0.0, 0.0, 0.0, 1.0);

vec3 to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}

vec3 to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (team_hue >= 0.0) {
		vec3 hsv = to_hsv(paint);
		// Khaki and olive cloth sits in this band; skin, leather and
		// ginger hair are redder and stay as they are.
		float cloth = smoothstep(0.082, 0.1, hsv.x) * (1.0 - smoothstep(0.42, 0.5, hsv.x)) * smoothstep(0.06, 0.14, hsv.y);
		vec3 dyed = to_rgb(vec3(team_hue, clamp(hsv.y * 1.5 + 0.18, 0.0, 0.85), hsv.z));
		paint = mix(paint, dyed, cloth);
	}
	// The paint is stored as screen colours.
	ALBEDO = paint;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = flash.rgb;
}

void light() {
	float lit = dot(NORMAL, LIGHT) * ATTENUATION;
	DIFFUSE_LIGHT += smoothstep(0.02, 0.1, lit) * clamp(LIGHT_COLOR / PI, vec3(0.0), vec3(0.4));
}
