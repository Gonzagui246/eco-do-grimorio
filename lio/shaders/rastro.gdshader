// Rastro das armas: a fita que a ponta do cajado, o punho ou o pé deixam no ar.
// UV.x = idade (0 = agora), UV.y = de dentro (0) para fora (1); COLOR.r = velocidade; COLOR.g = 1 nos punhos e pés (fita dos dois lados).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 quente : source_color = vec3(1.0, 0.90, 0.60);
uniform vec3 meio : source_color = vec3(1.0, 0.40, 0.06);
uniform vec3 fria : source_color = vec3(0.50, 0.05, 0.01);
uniform vec3 fumo : source_color = vec3(0.020, 0.010, 0.008);
uniform vec3 fio_cor : source_color = vec3(1.0, 0.80, 0.30);
uniform float fio = 0.0;
uniform float forca = 1.0;
uniform float magia = 1.0;              // 0 = só o ar cortado, 1 = a magia acesa
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

void fragment() {
	// na beirada da malha a interpolação passa um pouco de 0 e de 1
	float idade = clamp(UV.x, 0.0, 1.0);
	float v = clamp(UV.y, 0.0, 1.0);
	float f = clamp(COLOR.r, 0.0, 1.0);
	float forte = smoothstep(0.10, 0.55, f);
	float grosso = texture(ruido, vec2(idade * 0.30 - TIME * 0.35, v * 0.42 + 0.11)).r;
	float risco = texture(ruido, vec2(idade * 0.12 - TIME * 0.12, v * 1.7)).r;
	float miudo = texture(ruido, vec2(idade * 0.80 - TIME * 0.80, v * 1.4 + 0.37)).r;
	// a beirada de fora nunca é um corte limpo: o ruído come até um terço dela, mais nas partes velhas
	float lim = 1.0 - (0.10 + 0.34 * idade) * smoothstep(0.30, 0.70, miudo * 0.55 + grosso * 0.45) - 0.05 * risco;
	float beira = mix(smoothstep(0.0, 0.42, v) * (1.0 - smoothstep(lim - 0.12, lim, v)), 1.0 - pow(abs(v * 2.0 - 1.0), 1.4), COLOR.g);
	beira *= mix(1.0, smoothstep(0.0, 0.10, idade), COLOR.g);
	// com magia a fita passa da ponta do cajado: ali a frente dela se curva para trás e se desfaz, senão seria um corte reto no ar
	float alem = smoothstep(0.52, 1.0, v) * magia * (1.0 - COLOR.g);
	float nasce = smoothstep(0.0, 1.0, (idade + (miudo - 0.5) * 0.10 * alem) / (0.26 * alem + 0.001));
	float pano = beira * 1.30 + (grosso - 0.5) * 1.5 + (miudo - 0.5) * 0.8 - idade * idade * 1.5 - (1.0 - f) * 1.5;
	float corpo = smoothstep(0.12, 0.36, pano);
	float calor = clamp(pano * 0.70 + (risco - 0.5) * 1.5 + v * 0.30 - 0.30 - idade * 0.55, 0.0, 1.0);
	vec3 c = mix(fria, meio, smoothstep(0.05, 0.40, calor));
	c = mix(c, quente, smoothstep(0.52, 0.95, calor));
	float borda = smoothstep(0.04, 0.16, pano) * (1.0 - smoothstep(0.16, 0.46, pano));
	float lamina = exp(-pow((mix(lim - 0.12, 0.5, COLOR.g) - v) * 13.0, 2.0)) * pow(1.0 - idade, 2.0) * f;
	vec3 luz = c * corpo * (0.25 + 1.6 * calor * calor) + meio * borda * 0.8 + quente * lamina * 1.1;
	if (fio > 0.0) {
		float o = abs(fract(v * 2.6 + 0.3 * sin(idade * 7.0) + 0.16 * sin(idade * 19.0 - TIME * 9.0)) - 0.5);
		luz += fio_cor * smoothstep(0.06, 0.0, o) * corpo * fio * 1.4;
	}
	luz *= nasce;
	float a = smoothstep(-0.18, 0.18, pano) * 0.85 * (1.0 - 0.45 * calor) * nasce;
	// sem magia é o ar que se risca, quase invisível
	float ar = (lamina * 0.55 + beira * smoothstep(0.45, 0.8, risco * 0.6 + miudo * 0.5) * 0.10 * f) * pow(1.0 - idade, 1.6);
	ALBEDO = mix(vec3(0.55, 0.62, 0.72) * ar, (fumo * a + luz * 2.0 * forca) * forte, magia);
	ALPHA = clamp(mix(ar * 0.12, a * forte, magia), 0.0, 1.0);
}
