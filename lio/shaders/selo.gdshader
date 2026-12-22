// O chão responde: uma onda que corre para fora, rachaduras acesas e, com `simbolos`, um selo de runas que gira.
// UV vai de -1 a 1 a partir do centro.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.5, 0.16);
uniform float forca = 1.0;
uniform float t = 0.0;                  // 0 a 1: da batida até apagar
uniform float simbolos = 0.0;
uniform float racha = 1.0;
uniform float aberto = 0.0;             // 1 = já nasce aberto (campo que fica no chão)
uniform sampler2D runas : repeat_enable, filter_linear_mipmap;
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

float aro(float r, float onde, float larg) {
	return exp(-pow((r - onde) / larg, 2.0));
}

float faixa(float r, float ang, float de, float ate, float voltas, float gira) {
	float y = (r - de) / (ate - de);
	return texture(runas, vec2(ang * voltas + TIME * gira, 1.0 - y)).r * step(0.0, y) * step(y, 1.0);
}

void fragment() {
	vec2 p = UV;
	float r = length(p);
	float ang = atan(p.y, p.x) / TAU;
	float frente = mix(1.0 - exp(-t * 7.0), 1.0, aberto);
	float n = textureLod(ruido, p * 0.6, 0.0).r;
	float some = mix(pow(max(0.0, 1.0 - t), 1.7), 1.0, aberto);
	float onda = aro(r + (n - 0.5) * 0.10, frente * 0.96, 0.035 + 0.05 * frente) * (1.0 - smoothstep(0.0, 0.75, t)) * (1.0 - aberto);
	float dentro = smoothstep(frente, frente - 0.12, r);
	float g = rachadura(p * 5.0 + (n - 0.5) * 1.6);
	float risco = smoothstep(0.10 * some + 0.015, 0.0, g) * dentro * racha * pow(max(0.0, 1.0 - r), 0.7) * some;
	float brasa = dentro * pow(max(0.0, 1.0 - r), 2.0) * 0.22 * some * (0.5 + n);
	float s = 0.0;
	if (simbolos > 0.0) {
		s = faixa(r, ang, 0.70, 0.86, 6.0, 0.030) + faixa(r, ang, 0.40, 0.50, 4.0, -0.045) * 0.9;
		s += aro(r, 0.68, 0.006) + aro(r, 0.88, 0.008) * 1.3 + aro(r, 0.52, 0.005) + aro(r, 0.38, 0.005);
		// dois quadrados cruzados entre os aros
		vec2 q = mat2(vec2(cos(TIME * 0.25), sin(TIME * 0.25)), vec2(-sin(TIME * 0.25), cos(TIME * 0.25))) * p;
		float q1 = max(abs(q.x), abs(q.y));
		float q2 = max(abs(q.x + q.y), abs(q.x - q.y)) * 0.7071;
		s += (aro(q1, 0.47, 0.005) + aro(q2, 0.47, 0.005)) * step(r, 0.68);
		s *= dentro * some * simbolos * (0.75 + 0.25 * sin(TIME * 9.0 + ang * TAU * 3.0));
	}
	float borda = smoothstep(1.0, 0.94, r);
	float luz = (onda * 2.4 + risco * 3.0 + brasa + s * 2.2) * borda;
	ALBEDO = mix(cor, vec3(1.0, 0.94, 0.82), clamp(onda * 0.6 + risco * 0.35, 0.0, 0.8)) * luz * forca;
}
