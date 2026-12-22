// Corpo feito de luz: contorno aceso, fios que sobem pelo pano e bordas bordadas. Serve aos magos da visão, ao gigante e à aura do Lio.
// Cor do vértice: R = bordado, G = fundo do capuz (some), B = altura (0 no chão).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.60, 0.20);
uniform float forca = 1.0;
uniform float surge = 1.0;             // 0 a 1: o corpo se forma dos pés à cabeça
uniform float aura = 0.0;              // 1 = por cima de um corpo comum, sem as cores do vértice
uniform float some_perto = 0.0;        // no jogo: o que passa a menos destes metros da câmera se apaga
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec4 marca;
varying vec3 repouso;

void vertex() {
	marca = mix(COLOR, vec4(0.0, 0.0, 0.5, 1.0), aura);
	repouso = VERTEX;
}

void fragment() {
	float borda = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.4);
	vec2 u = vec2(atan(repouso.x, repouso.z) * 0.95, repouso.y);
	float n = texture(ruido, u * vec2(0.9, 0.5) - vec2(0.02 * TIME, 0.13 * TIME)).r;
	float fios = smoothstep(0.60, 0.92, texture(ruido, u * vec2(3.1, 0.35) + vec2(n * 0.15, -0.22 * TIME)).r);
	float trama = 0.45 + 0.55 * smoothstep(0.35, 0.65, fract(repouso.y * 34.0 + atan(repouso.x, repouso.z) * 9.0));
	float e = 0.030 * (1.0 - aura) + 0.70 * borda + 0.42 * fios * (0.25 + borda) + 0.34 * marca.r * trama;
	float ate = surge * 1.35 - 0.15 + (n - 0.5) * 0.22;
	float feito = mix(smoothstep(marca.b, marca.b + 0.05, ate), 1.0, aura);
	float frente = (1.0 - aura) * exp(-pow((ate - marca.b) / 0.045, 2.0)) * step(surge, 0.999);
	float perto = some_perto > 0.0 ? smoothstep(some_perto * 0.35, some_perto, -VERTEX.z) : 1.0;
	ALBEDO = mix(cor, vec3(1.0, 0.90, 0.68), clamp(borda * borda * 0.55, 0.0, 1.0)) * (e * feito + frente * 1.6) * forca * perto * (1.0 - marca.g);
}
