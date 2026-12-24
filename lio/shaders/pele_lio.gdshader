// Pele do rosto do Lio novo, com a cor, o relevo e a aspereza tirados do modelo do Blender.
// mapa: R = aspereza, G = brilho (SPECULAR), B = quanto a luz entra na pele. COLOR: r = sombra do cabelo, da barba e das dobras; g = pescoço; b = quanto há de barba por cima.
shader_type spatial;
render_mode sss_mode_skin, diffuse_burley, specular_schlick_ggx;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mapa : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float forca_relevo = 1.0;
uniform float barba = 0.85;                 // a pele escurece debaixo da barba
uniform float sss = 0.16;
uniform float brilho = 0.85;
uniform float aspereza = 1.12;
uniform float dobra = 1.0;                  // quanto a luz direta apaga no fundo das dobras: a sombra da luz é grossa demais para entrar ao lado do nariz
uniform vec2 longe = vec2(0.0005, 0.0016);  // tamanho de um ponto da tela, em metros: daí em diante o brilho cabe num ponto só e viraria um risco branco
uniform float longe_brilho = 0.3;

varying float v_longe;

void vertex() {
	v_longe = smoothstep(longe.x, longe.y, distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD) * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y));
}

void fragment() {
	vec3 m = texture(mapa, UV).rgb;
	ALBEDO = texture(cor, UV).rgb * mix(vec3(1.0), vec3(0.34, 0.27, 0.24), COLOR.b * barba);
	NORMAL_MAP = texture(relevo, UV).rgb;
	NORMAL_MAP_DEPTH = forca_relevo;
	ROUGHNESS = mix(min(m.r * aspereza, 1.0), 0.62, COLOR.g);
	SPECULAR = m.g * brilho * mix(1.0, 0.6, COLOR.g) * mix(1.0, longe_brilho, v_longe);
	SSS_STRENGTH = sss * m.b;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = mix(dobra, 0.45, smoothstep(0.25, 0.8, COLOR.r));
}
