// Pelagem da lebre: o mesmo corpo desenhado em camadas, cada uma um pouco para fora, com os fios recortados.
// O GLB traz a cor no vértice (A = comprimento do pelo) e a posição de descanso em UV (x, y) e UV2 (altura).
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

uniform float camada = 0.0;           // 0 = a pele, 1 = a ponta dos fios
uniform float comprido = 0.013;       // metros, onde A = 1
varying vec3 descanso;

void vertex() {
	descanso = vec3(UV.x, 1.0 - UV.y, UV2.x);
	float c = comprido * COLOR.a * camada;
	VERTEX += NORMAL * c * 0.72;
	VERTEX.y -= c * camada * 0.45;        // o peso deita os fios
}

float sorteia(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void fragment() {
	// fios penteados para trás: a célula é estreita e corre ao longo do corpo
	vec3 p = descanso * vec3(780.0, 330.0, 780.0);
	p.y += camada * 1.4;
	vec3 c = floor(p);
	float fio = sorteia(c);
	vec2 f = fract(p.xz) - 0.5;
	if (camada > 0.0 && (fio < camada * 0.92 || length(f) > 0.62 - 0.35 * camada || COLOR.a < 0.10)) {
		discard;
	}
	vec3 cor = COLOR.rgb * mix(0.80, 1.18, sorteia(c + 7.0));
	ALBEDO = cor * mix(0.55, 1.12, camada);        // escuro na raiz
	ROUGHNESS = 0.95;
	BACKLIGHT = cor * 0.25 * camada;
}
