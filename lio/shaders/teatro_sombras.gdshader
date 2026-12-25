// A lenda do Dia e da Noite contada na parede pela luz do fogo: recortes claros e escuros, desenhados aqui.
// `tempo` anda de 0 a 11 com as falas (uma unidade por fala); tudo o que se move é função dele.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float tempo = 0.0;
uniform float forca = 0.0;     // 0 = só a parede, 1 = o teatro inteiro
const float CHAO = 0.24;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return n(p) * 0.5 + n(p * 2.1) * 0.3 + n(p * 4.3) * 0.2; }
float risco(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 d = b - a;
	float k = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return length(p - a - d * k) - mix(ra, rb, k);
}
float junta(float a, float b, float k) {
	float t = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, t) - k * t * (1.0 - t);
}
float s(float a, float b) { return smoothstep(a, b, tempo); }

// Uma pessoa de manto, de lado, com o pé em `pe` e altura 1. `braco` é o ângulo do braço (0 = caído, 1 = para cima); `cajado` 0–1.
float pessoa(vec2 p, vec2 pe, float alto, float lado, float braco, float cajado) {
	vec2 q = (p - pe) / alto;
	q.x *= lado;
	float d = risco(q, vec2(0.0, 0.06), vec2(0.015, 0.68), 0.150, 0.075);
	d = max(d, -q.y);
	d = junta(d, length((q - vec2(0.035, 0.845)) * vec2(1.10, 0.95)) - 0.082, 0.05);
	d = junta(d, risco(q, vec2(0.005, 0.875), vec2(-0.055, 0.70), 0.080, 0.060), 0.05);      // o capuz
	float ang = mix(-1.35, 1.05, braco);
	vec2 mao = vec2(0.03, 0.66) + vec2(cos(ang), sin(ang)) * 0.33;
	d = junta(d, risco(q, vec2(0.02, 0.66), mao, 0.050, 0.026), 0.03);
	if (cajado > 0.01) {
		vec2 topo = mao + vec2(0.03, 0.42 * cajado);
		d = min(d, risco(q, mao - vec2(0.03, 0.55 * cajado), topo, 0.013, 0.016));
		d = min(d, abs(length(q - topo - vec2(0.0, 0.035)) - 0.036) - 0.010);
	}
	return d * alto;
}

// Três telhados e uma torre, no lugar `c`.
float aldeia(vec2 p, vec2 c, float e) {
	vec2 q = (p - c) / e;
	float d = 9.0;
	for (int i = 0; i < 3; i++) {
		float x = float(i) - 1.0, a = 0.42 + 0.16 * h(vec2(float(i), c.x * 7.0));
		vec2 k = q - vec2(x * 0.62, 0.0);
		float corpo = max(abs(k.x) - 0.22, max(k.y - a, -k.y));
		float telha = max(abs(k.x) * 0.80 + (k.y - a - 0.26), a - 0.03 - k.y);
		d = min(d, min(corpo, telha));
	}
	return d * e;
}
float janelas(vec2 p, vec2 c, float e) {
	vec2 q = (p - c) / e;
	float l = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 k = abs(q - vec2((float(i) - 1.0) * 0.62, 0.24));
		l += smoothstep(0.03, 0.0, max(k.x - 0.06, k.y - 0.09));
	}
	return l;
}

void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	vec2 p = vec2(u.x * 0.95, u.y);
	float t = TIME;
	// o fogo mexe a borda de tudo
	p += (vec2(n(vec2(t * 2.7, p.y * 3.0)), n(vec2(p.x * 3.0, t * 2.3))) - 0.5) * 0.012;
	float mole = 0.007 + 0.006 * n(vec2(t * 3.1, 4.0)) + 0.012 * abs(u.x);
	float treme = 0.86 + 0.20 * n(vec2(t * 5.0, 1.0));

	// a parede acesa
	vec3 quente = vec3(1.0, 0.40, 0.10);
	vec3 fundo = quente * (0.16 + 0.26 * exp(-dot(u - vec2(0.0, 0.5), u - vec2(0.0, 0.5)) * 1.3));
	fundo *= 0.86 + 0.24 * fbm(p * vec2(9.0, 5.0));
	float luz = 0.0, sombra = 0.0;

	// o sol: sobe demais, desce demais, e no fim fica meio a meio
	float alto = mix(0.30, 0.46, s(0.0, 0.7)) - 0.14 * s(0.7, 1.0);
	alto += 0.36 * s(1.0, 1.35) - 0.72 * s(1.50, 1.85);
	float dia = s(1.0, 1.3) * (1.0 - s(1.48, 1.7)), noite = s(1.55, 1.85) * (1.0 - s(2.0, 2.5));
	float raio = 0.115 + 0.075 * dia;
	float disco = length(p - vec2(0.0, alto)) - raio;
	float some = (1.0 - s(1.75, 1.95)) * smoothstep(CHAO - 0.02, CHAO + 0.03, p.y);
	luz += smoothstep(mole, -mole, disco) * 1.1 * some + exp(-max(disco, 0.0) * 9.0) * 0.30 * some;
	fundo *= 1.0 + 0.55 * dia - 0.62 * noite;
	fundo = mix(fundo, fundo * vec3(0.42, 0.62, 1.10), noite);
	// a lua da noite que venceu
	float lua = max(length(p - vec2(0.0, 0.74)) - 0.10, -(length(p - vec2(0.045, 0.765)) - 0.092));
	luz += smoothstep(mole, -mole, lua) * 0.55 * noite;

	// o chão
	float morro = CHAO + 0.018 * sin(p.x * 5.0 + 1.0) + 0.010 * sin(p.x * 13.0);
	sombra = max(sombra, smoothstep(mole, -mole, p.y - morro) * 0.97);
	// racha de seco: linhas claras no escuro
	vec2 g = vec2(p.x * 9.0, (morro - p.y) * 16.0), gi = floor(g), gf = fract(g);
	float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		float dd = length(o + vec2(h(gi + o), h(gi + o + 7.7)) - gf);
		if (dd < d1) { d2 = d1; d1 = dd; } else if (dd < d2) d2 = dd;
	}
	luz += smoothstep(0.09, 0.02, d2 - d1) * step(p.y, morro - 0.004) * dia * 0.9;
	// e o gelo: pontas que sobem do chão, e a neve
	float dente = abs(fract(p.x * 11.0) - 0.5) * 2.0;
	float ponta = morro + 0.13 * noite * (0.4 + 0.6 * h(vec2(floor(p.x * 11.0), 2.0))) * (1.0 - dente);
	luz += smoothstep(mole, -mole, p.y - ponta) * smoothstep(-mole, mole, p.y - morro) * noite * 0.55;
	vec2 nv = vec2(p.x * 16.0 + sin(t + p.y * 9.0) * 0.2, p.y * 16.0 + t * 1.6);
	luz += smoothstep(0.16, 0.04, length(fract(nv) - 0.5 + (h(floor(nv)) - 0.5) * 0.5)) * step(0.72, h(floor(nv) + 3.0)) * noite * 0.8;

	// os dois povos, enormes: um empurra o sol para cima, o outro para baixo
	float povos = 1.0 - s(2.0, 2.5);
	if (povos > 0.0) {
		for (int i = 0; i < 3; i++) {
			float k = float(i), x = 0.36 + 0.21 * k, a = 0.50 - 0.07 * k, f = 0.03 * sin(t * 1.6 + k);
			float cl = pessoa(p, vec2(-x + 0.03 * dia, CHAO - 0.02), a * (1.0 + 0.22 * dia - 0.30 * noite), 1.0, 0.62 + f + 0.22 * dia, 0.0);
			float es = pessoa(p, vec2(x - 0.03 * noite, CHAO - 0.02), a * (1.0 + 0.22 * noite - 0.30 * dia), -1.0, 0.80 - f - 0.10 * dia, 0.0);
			luz += smoothstep(mole, -mole, cl) * 0.62 * povos;
			sombra = max(sombra, smoothstep(mole, -mole, es) * 0.98 * povos);
			luz *= 1.0 - 0.9 * smoothstep(mole, -mole, es) * povos;
		}
	}

	// os dois rapazes no círculo de pedras
	float dois = s(2.15, 2.65);
	if (dois > 0.0) {
		for (int i = 0; i < 7; i++) {
			float x = (float(i) - 3.0) * 0.135, a = 0.085 + 0.05 * abs(float(i) - 3.0) / 3.0;
			vec2 k = p - vec2(x + 0.01 * h(vec2(float(i), 1.0)), CHAO - 0.02);
			float pedra = max(abs(k.x) - 0.026 + k.y * 0.06, abs(k.y - a * 0.5) - a * 0.5) ;
			sombra = max(sombra, smoothstep(mole, -mole, pedra) * 0.55 * dois);
		}
		float ergue = s(2.6, 3.2) * (1.0 - s(4.35, 4.85)) + s(6.0, 6.4) * (1.0 - s(8.0, 8.6));
		float caj = s(5.9, 6.25);
		float x = mix(0.40, 0.20, s(2.2, 2.9));
		float cresce = s(11.0, 11.9);
		float cl = pessoa(p, vec2(-x, CHAO - 0.01), 0.31, 1.0, 0.05 + 0.62 * ergue, caj);
		float es = pessoa(p, vec2(x - 0.18 * cresce, CHAO - 0.01 - 0.35 * cresce), 0.31 + 1.75 * cresce, -1.0, 0.05 + 0.62 * ergue + 0.45 * cresce, caj);
		// a força entre as duas mãos, até eles baixarem
		float duelo = s(2.9, 3.2) * (1.0 - s(4.25, 4.6));
		float meio = length((p - vec2(0.0, CHAO + 0.245)) * vec2(1.0, 1.3));
		luz += exp(-meio * 22.0) * duelo * (1.2 + 0.5 * sin(t * 17.0));
		luz += smoothstep(mole, -mole, cl) * 0.85 * dois;
		// metade para cada um: o disco partido gira devagar sobre os dois
		float partido = s(4.9, 5.4) * (1.0 - s(10.9, 11.4));
		vec2 c = p - vec2(0.0, 0.735);
		float gira = 1.5708 - 3.1416 * s(5.2, 5.95) - t * 0.05;
		float lado = dot(c, vec2(cos(gira), sin(gira)));
		float r = length(c) - 0.088;
		luz += smoothstep(mole, -mole, r) * smoothstep(-0.006, 0.006, lado) * partido;
		sombra = max(sombra, smoothstep(mole, -mole, r) * smoothstep(0.006, -0.006, lado) * 0.92 * partido);
		// as cinco luzes que saem deles, e as aldeias
		float vai = s(6.25, 6.95), casas = s(6.0, 6.7);
		float queima = s(7.0, 7.2) * (1.0 - s(7.30, 7.42)), apaga = s(7.36, 7.5) * (1.0 - s(7.62, 7.80));
		float viva = (1.0 + 1.6 * queima) * (1.0 - 0.94 * apaga);
		for (int i = 0; i < 5; i++) {
			float k = float(i);
			vec2 casa = vec2(i < 2 ? -0.72 + 0.27 * k : (i == 2 ? 0.0 : 0.18 + 0.27 * (k - 2.0)), CHAO + (i == 2 ? 0.0 : 0.005));
			if (i == 2) casa = vec2(0.0, CHAO + 0.015);
			float e = i == 2 ? 0.060 : 0.080;
			sombra = max(sombra, smoothstep(mole, -mole, aldeia(p, casa, e)) * 0.92 * casas);
			vec2 l = mix(vec2(0.0, CHAO + 0.42), casa + vec2(0.0, 0.17), vai);
			l.y += 0.16 * sin(3.1416 * vai) + 0.006 * sin(t * 2.0 + k * 1.7);
			float d = length(p - l);
			luz += (exp(-d * 34.0) * 1.3 + smoothstep(0.012, 0.006, d)) * s(6.1, 6.3) * viva;
			luz += janelas(p, casa, e) * s(6.9, 7.1) * viva * (0.7 + 0.5 * s(8.0, 8.5));
			// de uma janela se via a luz da outra
			if (i < 4) {
				float x1 = casa.x, x2 = i < 1 ? -0.45 : (i == 1 ? 0.0 : (i == 2 ? 0.45 : 0.72));
				float m = clamp((p.x - x1) / (x2 - x1), 0.0, 1.0);
				float arco = CHAO + 0.17 + 0.05 * sin(3.1416 * m);
				luz += smoothstep(0.006, 0.0, abs(p.y - arco)) * step(x1, p.x) * step(p.x, x2) * step(m, s(9.1, 9.8)) * 0.45;
			}
		}
		// o que ficou com a noite cresce até cobrir a parede
		float corpo = smoothstep(mole * (1.0 + 5.0 * cresce), -mole, es) * dois;
		corpo = max(corpo, s(11.45, 11.95));
		sombra = max(sombra, corpo * mix(0.98, 1.0, cresce));
		luz *= 1.0 - corpo;
	}

	vec3 c = fundo * (1.0 - clamp(sombra, 0.0, 1.0)) + mix(vec3(1.0, 0.66, 0.30), vec3(0.72, 0.84, 1.0), noite * 0.8) * min(luz, 1.6) * 0.95;
	float borda = smoothstep(1.0, 0.72, abs(u.x)) * smoothstep(0.0, 0.16, UV.y) * smoothstep(1.0, 0.86, UV.y);
	borda *= forca;
	ALBEDO = c * treme * borda;
	ALPHA = borda * 0.985;
}
