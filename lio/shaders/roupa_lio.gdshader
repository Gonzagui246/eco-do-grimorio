// Roupa do Lio novo. Cor, dobras e sombras vêm do modelo do Blender, numa folha por conjunto; a trama do tecido é repetida por cima, no mesmo tamanho do Blender, e se lê de perto.
// mapa: R = sombra dos cantos, G = aspereza, B = metal, A = brilho. UV2: trama, em repetições. COLOR: r = camada da trama × 16 (acima de 4 não há trama), g = força do relevo dela / 3, b = giro da peça na folha (quartos de volta).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mapa : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray tramas : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float trama_cor = 1.0;             // 0 no modo leve
uniform float trama_relevo = 1.0;
uniform vec2 some = vec2(0.005, 0.018);      // repetições da trama por ponto da tela
uniform float dobra = 0.75;                 // quanto a luz direta apaga no fundo das dobras
uniform float lustro = 0.0;                 // penugem do pano, que clareia a beira
uniform float brilho = 1.0;
uniform float clareia = 1.0;

varying flat float v_camada;
varying flat float v_forca;
varying flat vec2 v_giro;

// COLOR aqui guarda números, não cor; o modo leve (OpenGL) os converte como se fossem cor, e isto desfaz
vec3 dado(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
#else
	return c;
#endif
}

void vertex() {
	vec3 d = dado(COLOR.rgb);
	v_camada = floor(d.r * 255.0 / 16.0 + 0.5);
	v_forca = d.g * 3.0;
	float a = -floor(d.b * 255.0 / 64.0 + 0.5) * 1.5707963;
	v_giro = vec2(cos(a), sin(a));
}

void fragment() {
	vec3 c = texture(cor, UV).rgb;
	vec4 m = texture(mapa, UV);
	vec2 n = texture(relevo, UV).rg * 2.0 - 1.0;
	n /= sqrt(max(1.0 - dot(n, n), 0.05));       // daqui em diante n é inclinação: as duas se somam
	bool pano = v_camada < 4.5;
	// de longe os fios do tecido não cabem na tela e virariam um quadriculado: a trama some aos poucos
	float perto = 1.0 - smoothstep(some.x, some.y, length(fwidth(UV2)));
	if (pano && trama_cor * perto > 0.0) {
		vec3 t = mix(vec3(0.5, 0.5, 0.5), texture(tramas, vec3(UV2, v_camada)).rgb, perto);
		c *= mix(1.0, mix(0.42, 1.55, t.b) / 0.985, trama_cor);
		vec2 q = (t.rg * 2.0 - 1.0) * v_forca * trama_relevo;
		n += vec2(v_giro.x * q.x - v_giro.y * q.y, v_giro.y * q.x + v_giro.x * q.y);
	}
	ALBEDO = c * clareia;
	NORMAL_MAP = vec3(n / sqrt(1.0 + dot(n, n)) * 0.5 + 0.5, 1.0);
	ROUGHNESS = m.g;
	METALLIC = m.b;
	SPECULAR = m.a * brilho;
	RIM = pano ? lustro : 0.0;
	RIM_TINT = 0.7;
	AO = m.r;
	AO_LIGHT_AFFECT = dobra;
}
