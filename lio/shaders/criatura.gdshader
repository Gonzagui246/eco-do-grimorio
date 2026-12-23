// Criatura de sombra: carne seca quase preta, com rachaduras de onde sai a corrupção roxa.
// O GLB traz a posição de descanso em UV (x, y) e UV2 (altura), para o desenho não escorregar
// quando o corpo dobra; COLOR = oclusão, onde racha, brilho da boca, altura da fibra.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D fibra : repeat_enable, filter_linear_mipmap;      // R = altura do desenho da pele
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 pele : source_color = vec3(0.135, 0.128, 0.140);
uniform vec3 brasa : source_color = vec3(0.70, 0.25, 0.98);
uniform float energia = 1.0;          // 0 a 1 de sempre; passa de 1 quando arma um golpe
uniform float queima = 0.0;           // fogo do Lio agarrado na pele
uniform float clarao = 0.0;           // pisca quando leva um golpe
uniform float sumindo : hint_range(0.0, 1.0) = 0.0;
uniform float esvai = 0.0;            // mãos e pernas que se desfazem em fumaça
uniform float placa = 0.0;            // 1 = casca de pedra por cima do corpo
uniform float quebra = 0.0;           // 0 a 1: quanto os punhos já racharam a casca
varying vec3 descanso;

void vertex() {
	descanso = vec3(UV.x, 1.0 - UV.y, UV2.x);
}

vec3 sorteia(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

// Distância até a borda da célula mais próxima: é o risco da rachadura.
float rachadura(vec3 p) {
	vec3 c = floor(p), f = fract(p);
	float a = 8.0, b = 8.0;
#ifdef LEVE
	// só as 8 células do lado mais próximo
	vec3 lado = sign(f - 0.5);
	for (int i = 0; i < 8; i++) {
		vec3 v = vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)) * lado;
#else
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 v = vec3(float(x), float(y), float(z));
#endif
		float d = length(v + sorteia(c + v) - f);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return b - a;
}

float tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.yz).r * w.x + texture(t, p.xz).r * w.y + texture(t, p.xy).r * w.z;
}

void fragment() {
	vec3 p = descanso;
	vec3 nr = normalize(cross(dFdx(p), dFdy(p)) + vec3(1e-7));
	vec3 w = pow(abs(nr), vec3(3.0));
	w /= w.x + w.y + w.z;
	float n = tri(ruido, p * 1.3, w);
	float some = 0.0;
	if (sumindo > 0.0) {
		float borda = tri(ruido, p * 2.2 + 0.3, w) - sumindo * 1.15 + 0.05;
		if (borda < 0.0) {
			discard;
		}
		some = smoothstep(0.10, 0.0, borda);
	}
	float ponta_some = 0.0;
	if (esvai > 0.0) {
		// 1 nas mãos e nos pés, 0 no tronco e na cabeça
		float longe = max(smoothstep(0.42, 0.95, abs(p.x)), smoothstep(0.78, 0.10, p.z)) * smoothstep(1.75, 1.45, p.z);
		float fio_n = tri(ruido, p * vec3(2.6, 2.6, 1.5) - vec3(0.0, 0.0, TIME * 0.22), w) * 0.7 + tri(ruido, p * vec3(7.0, 7.0, 3.0) - vec3(0.0, 0.0, TIME * 0.5), w) * 0.3;
		float falta = fio_n - longe * esvai * 0.62 + 0.06;
		if (falta < 0.0) {
			discard;
		}
		ponta_some = smoothstep(0.085, 0.0, falta) * longe;
	}
	// a casca: riscos finos no sentido do corpo (a textura corre em pé)
	float h = tri(fibra, p * vec3(3.4, 3.4, 1.9), w);
	float fino = tri(fibra, p * vec3(9.0, 9.0, 5.0) + 0.37, w);
	float alt = h * 0.7 + fino * 0.3;
	float oc = COLOR.r;
	vec3 c = pele * mix(0.35, 1.5, alt) * mix(0.25, 1.0, oc);
	// relevo tirado da altura, sem precisar de tangente
	vec3 vx = dFdx(VERTEX), vy = dFdy(VERTEX);
	vec3 r1 = cross(vy, NORMAL), r2 = cross(NORMAL, vx);
	float det = dot(vx, r1);
	float perto = smoothstep(9.0, 2.0, -VERTEX.z);
	vec3 g = sign(det) * (dFdx(alt) * r1 + dFdy(alt) * r2);
	NORMAL = normalize(abs(det) * NORMAL - g * 0.010 * perto);

	// rachaduras: mais nos antebraços e canelas, só pedaços delas acesos, com pulso que sobe pelo corpo
	vec3 q = p * vec3(8.0, 8.0, 3.6) + (vec3(n) - 0.5) * 3.0;
	float racha = rachadura(q);
	float zona = smoothstep(0.70 - 0.20 * COLOR.g, 0.80 - 0.20 * COLOR.g, tri(ruido, p * 0.75 + 0.11, w));
	float pulso = 0.60 + 0.40 * sin(p.z * 7.0 - TIME * 2.6 + n * 5.0);
	float fino_tela = clamp(0.045 / max(fwidth(racha), 1e-4), 0.0, 1.0);   // de longe o risco apaga em vez de cintilar
	float fio = smoothstep(0.060, 0.0, racha) * (1.0 - COLOR.b) * mix(0.25, 1.0, fino_tela);
	float halo = smoothstep(0.30, 0.0, racha) * 0.035 * (1.0 - COLOR.b);
	float acesa = zona * (fio * 3.2 + halo) * pulso * energia * mix(1.0, 0.35, COLOR.a * COLOR.a);
	vec3 luz = mix(brasa, vec3(0.86, 0.62, 1.0), clamp(fio * zona * 0.75, 0.0, 1.0)) * acesa;
	// boca
	float ch = texture(ruido, p.xz * 5.0 - vec2(0.0, TIME * 0.35)).r;
	luz += COLOR.b * mix(brasa, vec3(0.95, 0.72, 1.0), smoothstep(0.35, 0.70, ch)) * (1.0 + 3.2 * ch) * energia;
	// contorno frio, para a silhueta existir na noite
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	luz += vec3(0.10, 0.12, 0.15) * fres * 0.50 * (0.3 + oc);
	// fogo agarrado
	float lingua = smoothstep(0.60, 0.88, tri(ruido, p * vec3(3.0, 3.0, 1.6) - vec3(0.0, 0.0, TIME * 0.7), w) + queima * 0.18 - 0.08);
	luz += vec3(1.0, 0.30, 0.05) * lingua * queima * 1.6 + mix(brasa, vec3(1.0), 0.35) * clarao * (fio * 0.55 + fres * 1.1);
	luz += brasa * some * 6.0 + brasa * ponta_some * 0.55 * energia;
	if (placa > 0.5) {
		// pedra seca com líquen; rachaduras largas que acendem conforme os punhos batem
		float grao = tri(ruido, p * 6.0, w);
		c = mix(vec3(0.030, 0.031, 0.033), vec3(0.150, 0.150, 0.148), alt * 0.75 + grao * 0.45) * mix(0.25, 1.0, oc);
		c = mix(c, vec3(0.075, 0.095, 0.050), smoothstep(0.52, 0.70, tri(ruido, p * 1.9 + 0.7, w)) * 0.75);
		float lasca = rachadura(p * vec3(13.0, 13.0, 9.0) + (n - 0.5) * 2.0);
		float veio = smoothstep(0.02 + 0.13 * quebra, 0.0, lasca) * smoothstep(0.75 - 0.75 * quebra, 0.95 - 0.55 * quebra, grao * 0.6 + n * 0.5 + quebra * 0.35);
		c *= 1.0 - 0.7 * smoothstep(0.05 + 0.10 * quebra, 0.0, lasca) * smoothstep(0.0, 0.25, quebra + 0.12);
		luz = mix(brasa, vec3(1.0, 0.80, 1.0), 0.10) * veio * (0.4 + 1.5 * quebra) * step(0.02, quebra) * (0.7 + 0.3 * energia) + vec3(0.10, 0.12, 0.15) * fres * 0.45 * oc + vec3(0.9, 0.8, 0.7) * clarao * fres * 0.6 + brasa * some * 6.0;
		luz += vec3(1.0, 0.30, 0.05) * lingua * queima * 0.8;
	}
	ALBEDO = c * (1.0 - 0.7 * COLOR.b);
	ROUGHNESS = mix(mix(0.72, 0.42, alt * oc), 0.92, placa);
	SPECULAR = 0.35;
	AO = oc;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = luz;
}
