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

void fragment() {
	vec3 m = texture(mapa, UV).rgb;
	ALBEDO = texture(cor, UV).rgb * mix(vec3(1.0), vec3(0.34, 0.27, 0.24), COLOR.b * barba);
	NORMAL_MAP = texture(relevo, UV).rgb;
	NORMAL_MAP_DEPTH = forca_relevo;
	ROUGHNESS = mix(min(m.r * aspereza, 1.0), 0.62, COLOR.g);
	SPECULAR = m.g * brilho * mix(1.0, 0.6, COLOR.g);
	SSS_STRENGTH = sss * m.b;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.45;
}
