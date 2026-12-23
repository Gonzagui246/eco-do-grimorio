// Letras, fios, selos e fitas das conjurações. A forma e o movimento vêm do Blender (blender/conjuracoes/chama_malhas.py); aqui só a luz.
// COLOR: x = atraso ou fase, y = sorte, z = tipo de fita (0 nasce no braço, 1 vem de longe).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform int tipo = 0;                        // 0 letras, 1 fio, 2 selo, 3 fita
uniform vec3 cor : source_color = vec3(1.0, 0.42, 0.10);
uniform vec3 miolo : source_color = vec3(1.0, 0.80, 0.46);
uniform sampler2D letras : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D selo : filter_linear_mipmap_anisotropic;
uniform float forca = 1.0;
uniform float brilho = 1.7;
uniform float ponta = 1.0;                   // até onde a fita apareceu
uniform float cauda = 0.0;                   // até onde ela já se apagou
uniform float voltas = 1.0;                  // quantas vezes as 24 letras dão a volta
uniform float detalhe = 1.0;                 // 0 na versão leve: sem brasa correndo no traço
uniform float relogio = 0.0;

varying vec4 c;

float acaso(float x) {
	return fract(sin(x * 91.7) * 4375.5);
}

float ondula(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(acaso(i), acaso(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void vertex() {
	c = COLOR;
}

// traço nítido com um halo curto em volta; a borda nunca fica mais fina que um ponto da tela
vec2 traco(float d) {
	float w = max(fwidth(d), 0.02);
	return vec2(smoothstep(0.5 - w, 0.5 + w, d), pow(clamp(d * 2.0, 0.0, 1.0), 3.0) * 0.32);
}

float fio(float y, float onde, float larg) {
	float px = fwidth(y);
	float l = max(larg, px * 0.8);
	return exp(-pow((y - onde) / l, 2.0)) * min(1.0, larg / l * 1.6);
}

void fragment() {
	float luz = 0.0;
	float quente = 0.0;
	if (tipo == 0) {
		float a = UV.x;
		vec2 t = traco(texture(letras, vec2(a * voltas + relogio * 0.02 * (c.y > 0.5 ? 1.0 : -1.0), 1.0 - (UV.y - 0.20) / 0.60)).r);
		float dentro = step(0.20, UV.y) * step(UV.y, 0.80);
		float letra = floor(a * voltas * 24.0);
		// cada letra acende sozinha, na sua hora
		float pisca = 0.35 + 0.65 * smoothstep(0.35, 0.8, ondula(letra * 7.3 + relogio * 2.6 + c.x * 40.0));
		float onda = 0.40 + 0.60 * pow(0.5 + 0.5 * sin(TAU * (a * 2.0 + c.x) - relogio * 3.0), 2.0);
		float b = fio(UV.y, 0.07, 0.022) + 0.75 * fio(UV.y, 0.93, 0.018) + 0.30 * fio(UV.y, 0.15, 0.010);
		luz = (t.x * 1.5 + t.y) * dentro * pisca * (0.5 + 0.5 * onda) + b * onda;
		quente = t.x * dentro * pisca * pisca;
	} else if (tipo == 1) {
		float onda = pow(0.5 + 0.5 * sin(TAU * (UV.x + c.x) - relogio * (2.0 + 3.0 * c.y)), 3.0);
		luz = fio(UV.y, 0.5, 0.16) * (0.22 + 1.4 * onda) + fio(UV.y, 0.5, 0.5) * 0.12 * onda;
		quente = onda * onda;
	} else if (tipo == 2) {
		vec2 t = traco(texture(selo, UV).r);
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float onda = 0.45 + 0.75 * pow(0.5 + 0.5 * sin(r * 9.0 - relogio * 7.0 + c.x * 6.0), 2.0);
		luz = (t.x + t.y * 1.3) * onda * smoothstep(1.0, 0.97, r);
		quente = t.x * onda * onda * 0.8;
	} else {
		float x = UV.x + c.x * 0.55;
		float frente = smoothstep(ponta, ponta - 0.10, x);
		float tras = smoothstep(cauda - 0.02, cauda + 0.30, x);
		float cabeca = exp(-pow((x - ponta + 0.06) / 0.07, 2.0));
		float y = UV.y - 0.5;
		// vários fios de luz trançados dentro da mesma fita
		float s = 0.0;
		for (int i = 0; i < 4; i++) {
			float k = float(i);
			float on = 0.30 * sin(UV.x * (7.0 + 3.0 * k) + relogio * (3.0 - k) + k * 2.1 + c.y * 9.0) * (0.4 + 0.6 * sin(3.14159 * UV.x));
			s += fio(y, on, 0.035 + 0.02 * k) * (1.0 - 0.17 * k);
		}
		float veu = pow(max(0.0, 1.0 - abs(y) * 2.0), 1.5) * 0.16;
		float grao = mix(1.0, 0.45 + 0.9 * ondula(UV.x * 46.0 - relogio * 9.0 + c.y * 20.0), detalhe);
		luz = (s * grao + veu) * frente * tras * (0.55 + 1.6 * cabeca) * smoothstep(0.0, 0.03, UV.x) * smoothstep(1.0, 0.96, UV.x);
		quente = clamp(cabeca + s * 0.35, 0.0, 1.0);
	}
	ALBEDO = mix(cor, miolo, clamp(quente, 0.0, 1.0) * 0.75) * luz * forca * brilho;
}
