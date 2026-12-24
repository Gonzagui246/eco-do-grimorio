// Franjas das barras, borlas, costuras e penugem da roupa do Lio novo. Cada fio é uma fita que se vira para a câmera.
// UV: x = lado, y = da raiz (0) à ponta (1). UV2: x = largura / LARGURA_MAX, y = (tipo + sorteio do fio) / 4; tipo 0 franja, 1 costura, 2 penugem. COLOR = cor (como na tela) e sombra do pano onde o fio nasce.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform float engrossa = 1.0;
uniform float amostras = 4.0;               // MSAA da tela (1, 2, 4 ou 8): o fio pode ser mais fino que um ponto, até a largura que ainda pega uma amostra
uniform float vento = 0.0012;
uniform vec3 tom = vec3(1.0, 0.95, 0.90);  // claridade da franja (cada fio com a sua), da costura e da penugem

const float LARGURA_MAX = 0.002;

varying vec3 v_lado;
varying vec3 v_cor;

// a cor de cada ponto vem gravada como na tela; o modo leve (OpenGL) já a entrega em luz
vec3 luz(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
#endif
}

void vertex() {
	float w = UV2.x * LARGURA_MAX;
	vec3 c = VERTEX - TANGENT * (UV.x - 0.5) * w;
	vec3 dir = normalize(cross(NORMAL, TANGENT));
	vec3 cw = (MODEL_MATRIX * vec4(c, 1.0)).xyz;
	vec3 dw = normalize((MODEL_MATRIX * vec4(dir, 0.0)).xyz);
	float tipo = floor(UV2.y * 4.0);
	float sorte = fract(UV2.y * 4.0);
	cw += vec3(sin(TIME * 1.9 + cw.y * 9.0 + sorte * 6.0), 0.0, cos(TIME * 1.4 + cw.y * 7.0 + sorte * 5.0)) * vento * UV.y * UV.y * step(tipo, 0.5);
	vec3 v = CAMERA_POSITION_WORLD - cw;
	float dist = length(v);
	w *= engrossa;
	vec3 lado = normalize(cross(dw, v / dist));
	float px = dist * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float menor = px * (amostras > 1.5 ? 1.5 : 1.0) / amostras;
	// fio mais fino que isso: metade da diferença sai em menos fios, metade em fios mais escuros (o fundo quase sempre é pano escuro)
	float cabe = sqrt(clamp(w / menor, 0.0, 1.0));
	float larg = max(w, menor) * step(sorte, tipo > 1.5 ? (cabe - 0.35) / 0.65 : cabe);      // a penugem some de vez
	float ponta = tipo > 0.5 && tipo < 1.5 ? 1.0 : mix(1.0, 0.45, UV.y);
	cw += lado * (UV.x - 0.5) * max(larg * ponta, min(larg, menor));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(cw, 1.0)).xyz;
	v_lado = (VIEW_MATRIX * vec4(lado, 0.0)).xyz * (UV.x - 0.5) * 1.5;
	v_cor = luz(COLOR.rgb) * (tipo < 0.5 ? tom.x * mix(0.35, 1.05, fract(sorte * 7.3)) * cabe : tipo < 1.5 ? tom.y * cabe : tom.z);
}

void fragment() {
	ALBEDO = v_cor;
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	n -= min(2.0 * dot(n, VIEW), 0.0) * VIEW;        // fio visto por trás: olha para quem vê
	NORMAL = normalize(n + v_lado);
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.5;
}
