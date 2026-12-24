// O corpo do Mago de Luz: pano creme que acende por dentro, barras e metal de ouro, o capuz sem rosto. É luz sólida: não recebe a noite.
// Cor do vértice: R = ouro aceso, G = 0 pano, 0.5 metal, 1 vazio do capuz (com R = 1, luz pura), B = altura (0 no chão), A = quanto o pano voa.
// UV: x = fundo (0) ou crista (1) da dobra, y = metros até a barra, onde corre a escrita bordada.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform float forca = 1.0;
uniform float quente = 0.0;             // 0 = creme (nível 1), 1 = amarelo de sol (nível 3)
uniform float surge = 1.0;              // 0 a 1: o corpo se forma dos pés à cabeça
uniform float some_perto = 0.0;         // o que passa a menos destes metros da câmera se desfaz em pontos
uniform float vento = 1.0;
uniform sampler2D runas : repeat_enable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec4 marca;
varying vec3 repouso;

void vertex() {
	marca = COLOR;
	repouso = VERTEX;
	float solto = COLOR.a * vento;
	float w = TIME * 2.3 + VERTEX.x * 3.0 + VERTEX.z * 2.0 - VERTEX.y * 2.6;
	VERTEX += NORMAL * solto * 0.050 * (sin(w) + 0.5 * sin(w * 2.3 + 1.0));
	VERTEX.y += solto * solto * 0.055 * (1.0 + sin(w * 0.8));
}

float pontos(vec2 p) {                  // trama fina para apagar sem precisar ordenar as faces
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

void fragment() {
	vec3 n = normalize(NORMAL);             // o Godot já vira a do avesso
	vec3 v = normalize(VIEW);
	vec3 no_mundo = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float frente = clamp(dot(n, v), 0.0, 1.0);
	float luz = clamp(0.30 + 0.24 * no_mundo.y + 0.52 * dot(n, normalize(vec3(-0.75, 0.30, 0.55))) + 0.06 * frente, 0.0, 1.0);
	float borda = pow(1.0 - frente, 2.6);
	float g = texture(ruido, vec2(atan(repouso.x, repouso.z) * 0.9, repouso.y * 0.5 - 0.16 * TIME)).r;
	float metal = smoothstep(0.30, 0.45, marca.g) * (1.0 - smoothstep(0.60, 0.80, marca.g));
	float vazio = smoothstep(0.75, 0.95, marca.g);

	// o tom do jogo (AgX) lava o que passa de claro: o corpo fica abaixo disso e só frisos, gemas e bordas estouram
	vec3 creme = mix(vec3(0.86, 0.66, 0.38), vec3(0.88, 0.58, 0.17), quente);
	vec3 sombra = mix(vec3(0.115, 0.040, 0.007), vec3(0.150, 0.040, 0.002), quente);
	float crista = smoothstep(0.10, 0.95, UV.x);
	float dobra = smoothstep(0.08, 0.98, luz * mix(0.50, 1.22, crista) + 0.10 * (g - 0.5));
	vec3 pano = mix(sombra, creme, dobra * dobra);
	pano = mix(pano, mix(vec3(0.075, 0.014, 0.0006), vec3(0.88, 0.36, 0.045), dobra), 0.45 * marca.a);                 // a barra solta vira fogo
	if (!FRONT_FACING) {
		pano = mix(vec3(0.055, 0.010, 0.0005), vec3(0.24, 0.060, 0.003), smoothstep(0.2, 0.9, luz));
	}
	pano *= 0.90 + 0.30 * smoothstep(0.45, 0.85, g);
	float fio = pow(clamp(dot(reflect(-v, n), normalize(vec3(-0.4, 0.75, 0.5))), 0.0, 1.0), 14.0);
	vec3 ouro = mix(vec3(0.045, 0.009, 0.0004), vec3(0.50, 0.165, 0.004), smoothstep(0.25, 0.80, luz)) + vec3(1.0, 0.66, 0.20) * fio * 0.8;
	// a escrita corre acesa logo acima da barra
	float faixa = (UV.y - 0.045) / 0.075;
	float voltas = atan(repouso.x, repouso.z) * 0.30;
	float letra = FRONT_FACING ? texture(runas, vec2(voltas + TIME * 0.015, 1.0 - faixa)).r * step(0.0, faixa) * step(faixa, 1.0) : 0.0;
	float linha = exp(-pow((UV.y - 0.140) / 0.006, 2.0));
	pano = mix(pano, vec3(1.0, 0.46, 0.045) * 1.2, clamp(letra * 0.85 + linha * 0.7, 0.0, 1.0));
	vec3 cor = mix(pano, ouro, metal);
	vec3 aceso = mix(vec3(0.95, 0.27, 0.004), vec3(1.0, 0.40, 0.018), luz) * (1.25 + 0.45 * sin(repouso.y * 9.0 - TIME * 3.2));
	cor = mix(cor, aceso, marca.r * 0.85);
	cor += vec3(0.9, 0.36, 0.03) * borda * 0.55;
	cor = mix(cor, mix(vec3(0.022, 0.006, 0.001) + vec3(0.6, 0.20, 0.03) * borda * 0.20, vec3(1.0, 0.95, 0.76) * 3.2, marca.r), vazio);

	float ate = surge * 1.30 - 0.12 + (g - 0.5) * 0.22;
	float beira = 1.0 - smoothstep(0.0, 0.055, ate - marca.b);
	if (surge < 0.999) {
		if (marca.b > ate) {
			discard;
		}
		cor = mix(cor, vec3(1.0, 0.86, 0.46) * 3.4, beira);
	}
	if (some_perto > 0.0 && smoothstep(some_perto * 0.35, some_perto, -VERTEX.z) < pontos(FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = cor * forca;
}
