// Córnea do Lio novo: só o brilho molhado, somado por cima do olho. O pontinho de luz tem teto, para não estourar.
shader_type spatial;
render_mode blend_add, depth_draw_never, shadows_disabled;

uniform float brilho = 1.0;
uniform float teto = 0.55;                  // o mais forte que o reflexo de uma luz pode ficar

void fragment() {
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.12;
	SPECULAR = 0.35 * brilho;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.0;
	ALPHA = 1.0;
}

void light() {
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	float d = smoothstep(0.9965, 0.9988, nh) + 0.10 * pow(nh, 220.0);
	float f = 0.03 + 0.97 * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
	vec3 l = ATTENUATION * LIGHT_COLOR * step(0.0, dot(NORMAL, LIGHT));
	float m = max(l.r, max(l.g, l.b)) + 1e-4;
	SPECULAR_LIGHT += l / m * min(m * f * 9.0, teto) * d * brilho;
}
