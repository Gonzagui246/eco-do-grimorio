// A luz que chama: núcleo pequeno e quente, véus que giram devagar e raios finos.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.74, 0.36);
uniform float forca = 1.0;
uniform sampler2D ruido : repeat_enable, filter_linear;

void vertex() {
	float t = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * t, INV_VIEW_MATRIX[1] * t, INV_VIEW_MATRIX[2] * t, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x) / TAU;
	float r = length(p);
	float n1 = textureLod(ruido, vec2(a + r * 0.35 + TIME * 0.013, r * 0.45 - TIME * 0.055), 0.0).r;
	float n2 = textureLod(ruido, vec2(a * 2.0 - r * 0.5 - TIME * 0.021, r * 0.7 - TIME * 0.10 + 0.4), 0.0).r;
	float veu = smoothstep(0.18, 0.62, n1 * n2 * 1.9);
	float raio = pow(textureLod(ruido, vec2(a * 3.0, TIME * 0.035), 0.0).r, 5.0);
	r *= 1.0 + 0.35 * (n1 - 0.5);
	float nucleo = exp(-r * r * 420.0) * 7.0 + exp(-r * 17.0) * 2.2;
	float corona = exp(-r * 5.2) * (0.10 + 0.95 * veu) + exp(-r * 4.0) * raio * 1.6;
	float borda = smoothstep(1.0, 0.45, length(p));
	vec3 c = mix(cor * vec3(1.0, 0.80, 0.62), vec3(1.0, 0.93, 0.78), exp(-r * 9.0));
	ALBEDO = c * (nucleo + corona * 1.5) * borda * forca;
}
