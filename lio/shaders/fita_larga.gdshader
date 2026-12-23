// Fita larga de magia: um pano de energia com miolo quente, risco de pincel no comprimento e a borda que se rasga e estoura.
// Por baixo da luz há uma sombra escura (mistura pré-multiplicada): é ela que dá corpo ao desenho contra qualquer fundo.
// UV.x = do começo (0) à cabeça (1); UV.y = de um lado ao outro.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 quente : source_color = vec3(1.0, 0.90, 0.60);
uniform vec3 meio : source_color = vec3(1.0, 0.40, 0.06);
uniform vec3 fria : source_color = vec3(0.50, 0.05, 0.01);
uniform vec3 fumo : source_color = vec3(0.020, 0.010, 0.008);
uniform vec3 fio_cor : source_color = vec3(1.0, 0.80, 0.30);
uniform float fio = 0.0;                // linhas de ouro que correm por dentro
uniform float brilho = 2.0;
uniform float sombra = 0.85;
uniform float cabeca = 1.2;             // até onde a fita já chegou
uniform float cauda = -0.4;             // de onde ela já se apagou
uniform float rasga = 0.0;              // 0 = inteira, 1 = desfeita
uniform float metros = 4.0;             // comprimento, para o desenho não esticar
uniform float corre = 1.0;
uniform float semente = 0.0;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

void fragment() {
	float u = clamp(UV.x, 0.0, 1.0);
	float v = UV.y * 2.0 - 1.0;
	float m = u * metros;
	float anda = TIME * corre;
	// a fita ondula por dentro: o desenho nunca é uma faixa reta
	v += (texture(ruido, vec2(m * 0.045 - anda * 0.10, semente)).r - 0.5) * 0.9 * (1.0 - abs(v));
	float grosso = texture(ruido, vec2(m * 0.070 - anda * 0.22, UV.y * 0.32 + semente)).r;
	float miudo = texture(ruido, vec2(m * 0.200 - anda * 0.50, UV.y * 0.95 + semente * 2.3)).r;
	float risco = texture(ruido, vec2(m * 0.016 - anda * 0.09, UV.y * 1.9 + semente * 5.1)).r;
	float ponta = 1.0 - smoothstep(cabeca - 0.10, cabeca + 0.02, u);
	float fim = smoothstep(cauda, cauda + 0.45, u);
	float vivo = ponta * fim * smoothstep(0.0, 0.04, u + max(0.0, cauda)) ;
	float beira = 1.0 - abs(v);
	float pano = beira * 1.25 + (grosso - 0.5) * 1.7 + (miudo - 0.5) * 0.95 - (1.0 - vivo) * 1.9 - rasga * 1.9;
	float corpo = smoothstep(0.10, 0.34, pano);
	float calor = clamp(pano * 0.72 + (risco - 0.5) * 1.35 + (miudo - 0.5) * 0.5 - 0.16, 0.0, 1.0);
	vec3 c = mix(fria, meio, smoothstep(0.06, 0.42, calor));
	c = mix(c, quente, smoothstep(0.60, 1.0, calor));
	// a beirada acende num fio antes de se rasgar
	float borda = smoothstep(0.04, 0.16, pano) * (1.0 - smoothstep(0.16, 0.46, pano));
	vec3 luz = c * corpo * (0.30 + 1.25 * calor * calor) + meio * borda * 0.70;
	if (fio > 0.0) {
		float o = abs(fract(UV.y * 3.0 + 0.32 * sin(m * 1.7 + semente * 9.0) + 0.18 * sin(m * 4.1 - anda * 2.0)) - 0.5);
		luz += fio_cor * smoothstep(0.055, 0.0, o) * corpo * fio * 1.3;
	}
	float a = smoothstep(-0.20, 0.16, pano) * sombra * mix(0.55, 1.0, 1.0 - calor);
	// perto da câmera ela se abre, para não tapar a luta
	float perto = smoothstep(1.3, 3.6, length(VERTEX)) * 0.9 + 0.1;
	ALBEDO = (fumo * a + luz * brilho) * perto;
	ALPHA = clamp(a, 0.0, 1.0) * perto;
}
