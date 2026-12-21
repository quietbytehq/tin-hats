shader_type spatial;
// Comic ink lines over the whole picture: a sheet in front of the camera
// that draws a dark line wherever the depth of the scene jumps, which is
// round the edge of every object.
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 ink : source_color = vec4(0.07, 0.06, 0.09, 1.0);
uniform float width = 1.6;
uniform float sensitivity = 0.045;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float distance_at(vec2 uv, mat4 inverse_projection) {
	float depth = texture(depth_texture, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// OpenGL keeps depth in -1..1.
	vec4 view = inverse_projection * vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
#else
	vec4 view = inverse_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
#endif
	return -view.z / view.w;
}

void fragment() {
	vec2 pixel = width / VIEWPORT_SIZE;
	float here = distance_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	float nearest = here;
	float jump = 0.0;
	vec2 offsets[4] = vec2[](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0));
	for (int i = 0; i < 4; i++) {
		float there = distance_at(SCREEN_UV + offsets[i] * pixel, INV_PROJECTION_MATRIX);
		jump = max(jump, abs(there - here));
		nearest = min(nearest, there);
	}
	// A jump counts for more when it is large next to how far away it is.
	float edge = smoothstep(sensitivity, sensitivity * 2.0, jump / max(nearest, 0.5));
	// Lines fade with distance so the far scenery is not scribbled over.
	edge *= 1.0 - smoothstep(45.0, 90.0, nearest);
	ALBEDO = ink.rgb;
	ALPHA = edge * ink.a;
}
