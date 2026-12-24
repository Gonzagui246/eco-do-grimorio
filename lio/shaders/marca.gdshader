// O que a magia deixa no chão: queimado escuro que se espalha em línguas e rachaduras que ainda ardem e esfriam.
// UV de -1 a 1 a partir do centro.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;      // com névoa, o quadrado inteiro aparecia

uniform vec3 cor : source_color = vec3(1.0, 0.36, 0.06);
uniform float quente = 1.0;             // o que resta de brasa nas rachaduras
uniform float some = 0.0;               // 1 = a marca já se foi
uniform float racha = 1.0;
uniform float escuro = 0.9;
uniform float semente = 0.0;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

vec2 sorteia(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float rachadura(vec2 p) {
	vec2 c = floor(p), f = fract(p);
	float a = 8.0, b = 8.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 v = vec2(float(x), float(y));
		float d = length(v + sorteia(c + v) - f);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return b - a;
}

void fragment() {
	vec2 p = UV;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float n = texture(ruido, p * 0.42 + semente).r;
	float raios = texture(ruido, vec2(ang * 0.477, r * 0.10 + semente)).r;       // línguas que saem do centro
	float mancha = smoothstep(0.0, 0.42, (1.0 - r) + (raios - 0.55) * 1.1 + (n - 0.5) * 0.5 - some * 1.3);
	float fenda = rachadura(p * 2.7 + semente * 9.0 + (n - 0.5) * 2.2 + (raios - 0.5) * 0.8);
	float dentro = max(0.0, 1.0 - r * 1.12);
	// as rachaduras afinam para fora e somem onde o ruído manda: nada de casco de tartaruga
	float grossa = 0.075 * dentro * (0.35 + 1.1 * smoothstep(0.38, 0.62, n));
	float corte = smoothstep(grossa, grossa * 0.25, fenda) * smoothstep(0.02, 0.30, dentro) * smoothstep(0.30, 0.52, raios + 0.35 * dentro) * racha * (1.0 - some);
	float brasa = corte * quente * (0.7 + 0.3 * sin(TIME * 5.0 + r * 9.0 + n * 12.0)) + mancha * quente * quente * dentro * smoothstep(0.52, 0.80, n) * 0.45;
	float a = clamp(mancha * escuro * (0.62 + 0.38 * n) + corte * 0.6, 0.0, 0.96) * smoothstep(1.0, 0.86, r);
	a *= 1.0 - smoothstep(22.0, 40.0, length(VERTEX));
	ALBEDO = vec3(0.010, 0.008, 0.007) * a + mix(cor * 0.35, cor * vec3(1.0, 0.85, 0.7) + 0.04, quente) * brasa * 2.0 * (1.0 - smoothstep(22.0, 40.0, length(VERTEX)));
	ALPHA = a;
}
