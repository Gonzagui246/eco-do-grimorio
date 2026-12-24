// Pena de ouro das asas do Mago de Luz. UV.y vai da raiz (0) à ponta (1); a cor da instância traz: R = sorte, G = fileira (0 rêmiges, 1 cobertas), A = brilho.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform float forca = 1.0;
uniform float quente = 0.0;
uniform float some_perto = 0.0;
uniform float veu = 0.0;                // 0 = cheia, 1 = some: quanto a asa deixa ver a luta por trás
varying vec4 dela;

void vertex() {
	dela = COLOR;
	float s = sin(TIME * 2.0 + COLOR.r * 17.0);
	VERTEX.x += 0.030 * s * UV.y * UV.y;
	VERTEX.z += 0.020 * s * UV.y * UV.y;
}

float pontos(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = UV.y;
	float some = some_perto > 0.0 ? smoothstep(some_perto * 0.40, some_perto, -VERTEX.z) : 1.0;
	if (some * (1.0 - veu) * smoothstep(0.0, 0.25, dela.a) < pontos(FRAGCOORD.xy)) {
		discard;
	}
	float corte = 0.5 + 0.5 * sin(y * 47.0 - x * 11.0 + dela.r * 40.0);         // falhas em bico nas barbas, inclinadas como elas, só perto da ponta
	if (x > 1.0 - 0.34 * smoothstep(0.40, 1.0, y) * smoothstep(0.80, 1.0, corte)) {
		discard;
	}
	float haste = exp(-pow(x / 0.060, 2.0)) * (1.0 - 0.6 * y);
	float barbas = 0.5 + 0.5 * sin(y * 96.0 - x * 34.0);
	float beira = smoothstep(0.66, 0.97, x);
	float cobre = smoothstep(0.42, 0.0, y) * (0.35 + 0.65 * (1.0 - dela.g));                 // a raiz fica na sombra da fileira de cima
	vec3 claro = mix(vec3(0.60, 0.300, 0.050), vec3(0.66, 0.270, 0.014), quente);
	vec3 fundo = mix(vec3(0.150, 0.034, 0.001), vec3(0.165, 0.026, 0.0004), quente);
	vec3 cor = mix(claro, fundo, clamp(0.25 + 0.55 * x + 0.18 * barbas - 0.25 * y, 0.0, 1.0));
	cor *= mix(1.0, 0.36, cobre);
	cor += vec3(0.95, 0.40, 0.035) * (haste * 0.60 + beira * 0.85);
	float corre = 0.90 + 0.22 * sin(y * 4.0 - TIME * 2.6 + dela.r * 20.0);
	ALBEDO = cor * corre * forca * (0.80 + 0.25 * dela.g);
}
