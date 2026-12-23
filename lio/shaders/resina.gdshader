// Fio de resina no chão. UV.x = metros desde o começo, UV.y = de um lado (0) ao outro (1).
// O fogo entra num ponto e corre para os dois lados: já queimou tudo entre `de` e `ate`.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled, depth_draw_opaque;

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float de = 1000.0;
uniform float ate = 1000.0;
uniform float esfria = 0.0;            // 1 = brasa apagada, só a marca preta

void fragment() {
	float r = texture(ruido, vec2(UV.x * 0.23, UV.y * 0.31)).r;
	float r2 = texture(ruido, vec2(UV.x * 0.9, UV.y * 0.6) + vec2(TIME * 0.03, 0.0)).r;
	float borda = abs(UV.y - 0.5) * 2.0 + (r - 0.5) * 0.9;
	float cobre = 1.0 - smoothstep(0.55, 0.80, borda);
	float q = step(de, UV.x) * step(UV.x, ate);
	float frente = min(abs(UV.x - de), abs(UV.x - ate));
	float brasa = q * exp(-frente * 1.1) * (1.0 - esfria);
	float cinza = q * (1.0 - smoothstep(0.7, 1.15, borda));
	ALBEDO = mix(vec3(0.24, 0.085, 0.012) * (0.6 + 0.8 * r2), vec3(0.008, 0.007, 0.007), q);
	ROUGHNESS = mix(0.10, 0.95, q);
	SPECULAR = mix(0.75, 0.2, q);
	NORMAL = normalize(NORMAL + vec3((r2 - 0.5) * 0.35 * (1.0 - q), 0.0, (r - 0.5) * 0.35 * (1.0 - q)));
	EMISSION = vec3(0.30, 0.085, 0.008) * (1.0 - q) * 0.10 + vec3(1.0, 0.30, 0.05) * (brasa * 5.0 + q * step(0.62, r2) * 0.5 * (1.0 - esfria));
	ALPHA = max(cobre * mix(0.93, 0.9, q), cinza * 0.85);
}
