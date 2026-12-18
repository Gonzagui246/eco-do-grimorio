// Contorno escuro (casco invertido). Usado como next_pass do toon.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

uniform vec4 color : source_color = vec4(0.13, 0.08, 0.12, 1.0);
uniform float width = 0.012;
uniform float wind = 0.0;

void vertex() {
	if (wind > 0.0) {
		vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float h = max(VERTEX.y, 0.0);
		float t = TIME;
		float s = sin(t * 1.4 + wp.x * 0.35 + wp.z * 0.27) + 0.45 * sin(t * 2.9 + VERTEX.x * 1.7 + wp.z);
		VERTEX.x += s * wind * h * 0.025;
		VERTEX.z += cos(t * 1.15 + wp.z * 0.31 + VERTEX.y) * wind * h * 0.018;
	}
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = color.rgb;
}
