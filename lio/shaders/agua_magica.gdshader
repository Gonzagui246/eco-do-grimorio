// Água das conjurações da Travessia. A forma e o movimento vêm do Blender (blender/conjuracoes/conjuras_malhas.py); aqui, o que se vê por dentro dela,
// a beira acesa, os veios que correm e a espuma. UV.y corre do pé ao lábio. COLOR: x = longe das pontas, z = perto do lábio (onde espuma).
shader_type spatial;
render_mode unshaded, depth_draw_always, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(0.10, 0.78, 0.74);
uniform vec3 fundo : source_color = vec3(0.01, 0.10, 0.13);
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float forca = 1.0;
uniform float some = 0.0;                    // 0 a 1: rasga-se em gotas
uniform float labio = 0.0;                   // quanto a beira de cima já nasce rasgada em fios
uniform float relogio = 0.0;
uniform float corre = 1.0;                   // velocidade dos veios
uniform float gota = 0.0;                    // 1 = gota solta, sem as cores do vértice
uniform float detalhe = 1.0;                 // 0 na versão leve: sem a imagem entortada
uniform vec2 grao = vec2(1.0, 1.0);

varying vec4 c;

void vertex() {
	c = mix(COLOR, vec4(1.0, 0.5, 0.0, 1.0), gota);
}

void fragment() {
	vec2 u = UV * grao;
	float t = relogio * corre;
	float n1 = texture(ruido, u * vec2(0.12, 0.42) + vec2(0.03 * t, -0.30 * t)).r;
	float n2 = texture(ruido, u * vec2(0.30, 0.75) + vec2(-0.05 * t + n1 * 0.22, -0.52 * t + n1 * 0.2)).r;
	float n3 = texture(ruido, u * vec2(0.85, 2.1) + vec2(n2 * 0.30, -0.95 * t + n1 * 0.3)).r;
	vec3 n = normalize(NORMAL + (vec3(n1, n2, n3) - 0.5) * 0.9);
	float olha = clamp(abs(dot(n, normalize(VIEW))), 0.0, 1.0);
	float beira = pow(1.0 - olha, 2.6);
	float veio = smoothstep(0.055, 0.0, abs(n2 - 0.5)) * 0.45 + smoothstep(0.035, 0.0, abs(n3 - 0.52)) * 0.22;
	float espuma = smoothstep(0.62 - 0.42 * c.z, 0.80 - 0.30 * c.z, n3 * 0.6 + n1 * 0.4) * c.z;
	vec3 atras = fundo * 2.0;
	if (detalhe > 0.5) {
		atras = textureLod(tela, clamp(SCREEN_UV + n.xy * 0.055, 0.002, 0.998), 1.2).rgb;
	}
	vec3 agua = mix(fundo, atras * (cor * 0.9 + 0.12), 0.62) + cor * 0.045 * (0.4 + n1);
	agua += cor * (beira * 0.85 + veio * (0.25 + 0.5 * n1)) * forca;
	agua += vec3(0.62, 0.95, 0.95) * pow(max(0.0, 1.0 - abs(olha - 0.72) * 5.0), 6.0) * 0.30 * forca;     // brilho molhado
	agua = mix(agua, mix(vec3(0.55, 0.80, 0.82), cor, 0.25) * (0.35 + 0.65 * n1) * (0.35 + 0.65 * forca), clamp(espuma, 0.0, 1.0) * 0.85);
	float rasga = mix(n1, n3, 0.5) - some * 1.1 - c.z * labio - (1.0 - smoothstep(0.0, 0.22, c.x)) * 0.35;
	if (rasga < 0.0) {
		discard;
	}
	agua += cor * smoothstep(0.07, 0.0, rasga) * 1.2 * forca;
	ALBEDO = agua;
	ALPHA = 1.0;
}
