// Globo do olho e carúncula do Lio novo. COLOR.r = sombra das pálpebras.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	ALBEDO = texture(cor, UV).rgb * mix(vec3(0.55, 0.38, 0.33), vec3(1.0), COLOR.r);
	ROUGHNESS = 0.45;
	SPECULAR = 0.27;
	SSS_STRENGTH = 0.03;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.7;
}
