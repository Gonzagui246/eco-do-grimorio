// Cabelo, barba e sobrancelhas fio a fio (lio_rosto.py). Cada fio é uma fita que se vira para a câmera.
// UV: x = lado, y = da raiz (0) à ponta (1). COLOR: tom, grisalho, fundo (0 enterrado, 1 por cima). UV2.x: largura / LARGURA_MAX.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 escuro : source_color = vec3(0.098, 0.086, 0.078);
uniform vec3 claro : source_color = vec3(0.285, 0.248, 0.215);
uniform vec3 cinza : source_color = vec3(0.500, 0.488, 0.472);
uniform float engrossa = 1.0;               // no modo leve há menos fios, mais grossos
uniform float minimo_px = 0.95;             // de longe o fio nunca fica mais fino que isto
uniform vec3 arrasto = vec3(0.0);           // para onde a ponta fica quando ele se mexe (mundo)
uniform float vento = 0.0025;
uniform float brilho = 1.0;

const float LARGURA_MAX = 0.002;

varying vec3 v_t;
varying vec3 v_n;
varying float v_t01;
varying vec4 v_cor;

void vertex() {
	float w = UV2.x * LARGURA_MAX;
	vec3 c = VERTEX - TANGENT * (UV.x - 0.5) * w;
	vec3 dir = normalize(cross(NORMAL, TANGENT));
	vec3 cw = (MODEL_MATRIX * vec4(c, 1.0)).xyz;
	vec3 dw = normalize((MODEL_MATRIX * vec4(dir, 0.0)).xyz);
	float solto = UV.y * UV.y * COLOR.b;
	cw += arrasto * solto;
	cw += vec3(sin(TIME * 1.7 + cw.y * 9.0 + COLOR.r * 6.0), 0.0, cos(TIME * 1.3 + cw.y * 7.0 + COLOR.r * 5.0)) * vento * solto;
	vec3 v = CAMERA_POSITION_WORLD - cw;
	float dist = length(v);
	vec3 lado = normalize(cross(dw, v / dist));
	float px = dist * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float larg = max(w * engrossa, px * minimo_px * (1.0 - 0.45 * UV.y) * mix(0.45, 1.0, smoothstep(0.10, 0.30, UV2.x)));     // os arrepiados podem sumir de longe
	cw += lado * (UV.x - 0.5) * larg;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(cw, 1.0)).xyz;
	v_t = (VIEW_MATRIX * vec4(dw, 0.0)).xyz;
	v_n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_t01 = UV.y;
	v_cor = COLOR;
}

void fragment() {
	float raiz = smoothstep(0.0, 0.22, v_t01);
	vec3 cor = mix(escuro, claro, COLOR.r * COLOR.r);
	cor = mix(cor, cinza, clamp(COLOR.g, 0.0, 1.0));
	cor *= mix(0.42, 1.0, COLOR.b) * mix(0.55, 1.0, raiz);
	ALBEDO = cor;
	ROUGHNESS = 0.62;
	SPECULAR = 0.0;
	NORMAL = normalize(v_n);
	AO = mix(0.35, 1.0, COLOR.b) * mix(0.6, 1.0, raiz);
	AO_LIGHT_AFFECT = 0.35;
}

float lobo(vec3 t, vec3 h, float e) {
	float th = dot(t, h);
	return smoothstep(-1.0, 0.0, th) * pow(sqrt(max(0.0, 1.0 - th * th)), e);
}

void light() {
	vec3 t = normalize(v_t);
	vec3 n = normalize(v_n);
	float tl = dot(t, LIGHT);
	float nl = dot(n, LIGHT);
	float kaj = sqrt(max(0.0, 1.0 - tl * tl));
	float volta = clamp((nl + 0.32) / 1.32, 0.0, 1.0);
	vec3 luz = ATTENUATION * LIGHT_COLOR / PI;               // o Godot já entrega a luz multiplicada por PI
	DIFFUSE_LIGHT += luz * kaj * volta;
	vec3 h = normalize(LIGHT + VIEW);
	float j = (v_cor.r - 0.5) * 0.16;
	float s1 = lobo(normalize(t + n * (0.06 + j)), h, 110.0);
	float s2 = lobo(normalize(t + n * (-0.12 + j)), h, 26.0);
	float fora = smoothstep(-0.15, 0.35, nl);
	// contraluz: a borda do cabelo acende
	float atras = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 5.0) * (1.0 - abs(dot(n, VIEW)));
	SPECULAR_LIGHT += luz * ((s1 * 0.085 + s2 * ALBEDO * 0.85) * fora * mix(0.3, 1.0, v_cor.b) + ALBEDO * atras * 1.4) * SPECULAR_AMOUNT * brilho;
}
