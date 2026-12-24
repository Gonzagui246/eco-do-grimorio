// Cabelo, barba, sobrancelhas e cílios do Lio novo, fio a fio. Cada fio é uma fita que se vira para a câmera.
// UV: x = lado, y = da raiz (0) à ponta (1). UV2: x = largura / LARGURA_MAX, y = (tipo + quanto há de cabelo em volta) / 4; tipo 0 cabelo, 1 barba, 2 sobrancelha, 3 cílio.
// COLOR: r = melanina (0 branco, 1 preto), g = cor média da mecha em volta (raiz de luz/.35), b = raiz quadrada da exposição (0 enterrado), a = normal do volume ao longo do fio.
// Brilho: Marschner simplificado (Karis, 2016): reflexo na superfície, volta por dentro do fio e espalhamento entre os fios.
shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;

uniform float engrossa = 1.0;               // no modo leve há menos fios, mais grossos
uniform float perto = 3.2;                  // daqui para longe só fica parte dos fios, e eles engrossam
uniform float minimo_px = 0.95;             // de longe o fio nunca fica mais fino que isto
uniform vec3 arrasto = vec3(0.0);           // para onde a ponta fica quando ele se mexe (mundo)
uniform float vento = 0.0018;
uniform float brilho = 0.66;                 // força do reflexo
uniform float barba_atravessa = 0.3;         // a barba deita na pele: pouca luz de trás passa por ela, e com o luar as costeletas ficavam brancas
uniform float espalha = 0.24;                // força do espalhamento entre os fios
uniform float ambiente = 0.5;
uniform float solto_forca = 1.5;            // quanto aparece o fio solto
uniform float mistura = 1.0;                // quanto o fio fino demais para a tela toma a cor da mecha
uniform float aspereza : hint_range(0.1, 1.0) = 0.40;
uniform vec2 terminador = vec2(-0.15, 0.75); // onde a luz some na curva do cabelo: o lado de lá da cabeça fica escuro
// De longe cada fita vale por muitos fios: em vez de um reflexo forte num fio e nada no outro, um brilho só, mais aberto e mais fraco.
uniform vec2 longe = vec2(0.0005, 0.0016);  // tamanho de um ponto da tela, em metros, em que isso começa e em que está completo
uniform float longe_abre = 0.35;            // quanto o reflexo se abre
uniform float longe_reflexo = 0.4;          // quanto sobra dos reflexos (o resto se perde na sombra entre os fios)
uniform float longe_atravessa = 0.2;        // quanto sobra da luz que atravessa o fio vinda de trás
uniform float longe_espalha = 0.6;          // quanto sobra da luz espalhada
uniform float longe_solto = 4.0;            // dos fios soltos fica só uma parte, e inteira: todos, engrossados até um ponto da tela, virariam um chuvisco em volta da cabeça
uniform float longe_cilio = 0.6;            // largura que sobra nos cílios, que virariam um risco preto no olho

instance uniform float fita = 0.0;          // 1 na malha de longe, em que cada fita já vale por uma mecha

const float LARGURA_MAX = 0.002;

varying vec3 v_t;
varying vec3 v_n;
varying float v_t01;
varying vec4 v_cor;
varying float v_tipo;
varying float v_fino;
varying float v_cheio;
varying float v_longe;

// COLOR aqui guarda números, não cor; o modo leve (OpenGL) os converte como se fossem cor, e isto desfaz
vec3 dado(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
#else
	return c;
#endif
}

void vertex() {
	vec4 d = vec4(dado(COLOR.rgb), COLOR.a);
	float w = UV2.x * LARGURA_MAX;
	vec3 c = VERTEX - TANGENT * (UV.x - 0.5) * w;
	vec3 dir = normalize(cross(NORMAL, TANGENT));
	vec3 cw = (MODEL_MATRIX * vec4(c, 1.0)).xyz;
	vec3 dw = normalize((MODEL_MATRIX * vec4(dir, 0.0)).xyz);
	float solto = UV.y * UV.y * d.b * d.b * step(UV2.y, 0.25);
	cw += arrasto * solto;
	cw += vec3(sin(TIME * 1.7 + cw.y * 9.0 + d.r * 6.0), 0.0, cos(TIME * 1.3 + cw.y * 7.0 + d.r * 5.0)) * vento * solto;
	vec3 v = CAMERA_POSITION_WORLD - cw;
	float dist = length(v);
	w *= engrossa * mix(1.0, 1.55, smoothstep(perto * 0.7, perto, dist) * (1.0 - fita));
	vec3 lado = normalize(cross(dw, v / dist));
	float px = dist * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	v_longe = smoothstep(longe.x, longe.y, px);
	float larg = max(w, px * minimo_px * (1.0 - 0.45 * UV.y) * mix(0.45, 1.0, smoothstep(0.02, 0.07, UV2.x)));
	v_fino = clamp(w / larg, 0.0, 1.0);
	v_tipo = floor(UV2.y * 4.0);
	v_cheio = fract(UV2.y * 4.0);
	float solto_aqui = 1.0 - smoothstep(0.25, 0.75, v_cheio);
	float sorte = fract(floor(d.r * 255.0 + 0.5) * 0.61803);          // igual no fio inteiro
	larg *= mix(1.0, v_tipo > 2.5 ? longe_cilio : step(sorte, mix(1.0, v_fino * longe_solto, solto_aqui * (1.0 - fita))), v_longe);
	cw += lado * (UV.x - 0.5) * larg * mix(0.55, 1.0, smoothstep(0.0, 0.12, UV.y));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(cw, 1.0)).xyz;
	v_t = (VIEW_MATRIX * vec4(dw, 0.0)).xyz;
	float b = d.a * 2.0 - 1.0;
	v_n = normalize((MODELVIEW_MATRIX * vec4(NORMAL * sqrt(max(0.0, 1.0 - b * b)) + dir * b, 0.0)).xyz);
	v_t01 = UV.y;
	v_cor = d;
}

vec3 pelo(float m) {                         // a mesma rampa de cor do Blender
	vec3 c = mix(vec3(0.350, 0.333, 0.306), vec3(0.063, 0.054, 0.047), smoothstep(0.0, 0.35, m));
	c = mix(c, vec3(0.0148, 0.0116, 0.0097), smoothstep(0.35, 0.60, m));
	return mix(c, vec3(0.0049, 0.0040, 0.0034), smoothstep(0.60, 1.0, m));
}

varying vec3 v_pelo;

void fragment() {
	vec3 mecha = v_cor.g * v_cor.g * 0.35 * vec3(1.07, 0.985, 0.90);
	v_pelo = mix(pelo(v_cor.r), mecha, clamp(max((1.0 - v_fino) * mistura, 0.80 * fita), 0.0, 0.92));
	if (v_tipo > 1.5 && v_tipo < 2.5) {
		v_pelo = v_pelo * vec3(2.3, 1.9, 1.6) + vec3(0.006, 0.004, 0.003);
	}
	float exp_ = v_cor.b * v_cor.b;
	ALBEDO = (v_pelo + vec3(0.020)) * ambiente;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize(v_n);
	AO = clamp(exp_ * 1.8, 0.02, 1.0);
	AO_LIGHT_AFFECT = 0.0;
	// fio solto e mais fino que um ponto da tela: em vez de engrossar, fica meio transparente
	float cheio = smoothstep(0.25, 0.75, v_cheio);
	if (v_tipo > 1.5 && v_tipo < 2.5) {      // sobrancelha: fios mais claros e menos fechados
		cheio *= 0.35;
	}
	ALPHA = mix(mix(clamp(v_fino * solto_forca, 0.14, 1.0), v_tipo > 1.5 && v_tipo < 2.5 ? 0.0 : 1.0, v_longe), 1.0, cheio) * mix(mix(0.35, 1.0, cheio), 1.0, smoothstep(0.0, 0.14, v_t01));
	ALPHA_SCISSOR_THRESHOLD = 0.05;
}

float g(float b, float x) {
	return exp(-0.5 * x * x / (b * b)) / (2.5066 * b);
}

float fresnel(float c) {
	return 0.0465 + 0.9535 * pow(1.0 - c, 5.0);
}

void light() {
	vec3 t = normalize(v_t);
	vec3 n = normalize(v_n);
	float exp_ = v_cor.b * v_cor.b;
	// a luz chega ao fio? os de fora veem quase tudo; os enterrados, só a luz que vem de cima deles
	float nl = dot(n, LIGHT);
	vec2 fim = v_tipo < 0.5 ? terminador : vec2(-0.45, 0.45);
	float vis = smoothstep(fim.x, fim.y, nl - (1.0 - 2.4 * exp_) * 0.75) * mix(0.35, 1.0, smoothstep(0.0, 0.22, exp_));
	float sl = clamp(dot(t, LIGHT), -1.0, 1.0);
	float sv = clamp(dot(t, VIEW), -1.0, 1.0);
	float cd = cos(0.5 * abs(asin(sv) - asin(sl)));
	vec3 lp = LIGHT - sl * t;
	vec3 vp = VIEW - sv * t;
	float cp = dot(lp, vp) * inversesqrt(dot(lp, lp) * dot(vp, vp) + 1e-4);
	float ch = sqrt(clamp(0.5 + 0.5 * cp, 0.0, 1.0));
	float vl = dot(VIEW, LIGHT);
	float r = v_tipo < 0.5 ? aspereza * 0.85 : aspereza;
	float b = r * r;
	float j = (fract(v_cor.r * 37.0) - 0.5) * 0.05;
	float abre = longe_abre * v_longe;
	float s = g(b * 1.414 * max(ch, 0.05) + abre, sl + sv + 0.07 + j) * 0.25 * ch * fresnel(sqrt(clamp(0.5 + 0.5 * vl, 0.0, 1.0)));
	vec3 fibra = exp(-4.0 * pow(log(max(v_pelo, vec3(0.003))) / 5.8, vec3(2.0)));
	float f = fresnel(cd * 0.5);
	vec3 trt = pow(fibra, vec3(0.8 / cd)) * g(b * 2.0 + abre, sl + sv - 0.14 + j) * (1.0 - f) * (1.0 - f) * f * exp(17.0 * cp - 16.78);
	vec3 tt = pow(fibra, vec3(0.5 / cd)) * g(b * 0.5 + abre, sl + sv - 0.035) * exp(-3.65 * cp - 3.98) * 0.6;
	vec3 fn = normalize(VIEW - t * sv + n * 1.2);
	float env = clamp((dot(fn, LIGHT) + 1.0) * 0.25, 0.0, 1.0);
	float kaj = 1.0 - abs(sl);
	vec3 dif = v_pelo * mix(env, kaj, 0.33) / 3.1416;
	SPECULAR_LIGHT += ATTENUATION * LIGHT_COLOR * vis * ((vec3(s) + trt) * brilho * mix(1.0, longe_reflexo, v_longe)
			+ tt * exp_ * (v_tipo < 0.5 ? 1.0 : barba_atravessa) * mix(1.0, longe_atravessa, v_longe) + dif * espalha * 2.0 * mix(1.0, longe_espalha, v_longe));
}
