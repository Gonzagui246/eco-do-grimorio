// Parede de luz em volta de um campo de magia: fios que correm para cima (ou para baixo) e somem no alto.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(0.25, 0.55, 1.0);
uniform float forca = 1.0;
uniform float corre = 1.0;              // positivo sobe, negativo desce
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

void fragment() {
	float alto = clamp(1.0 - UV.y, 0.0, 1.0);
	float n = texture(ruido, vec2(UV.x * 5.0, UV.y * 0.22 + TIME * corre * 0.6)).r;
	float n2 = texture(ruido, vec2(UV.x * 14.0 + 0.3, UV.y * 0.10 + TIME * corre * 1.1)).r;
	float fio = pow(smoothstep(0.42, 0.85, n2), 3.0) * 2.2 + smoothstep(0.45, 0.8, n) * 0.5;
	float pe = exp(-alto * 9.0) * 1.3;
	float lado = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = cor * (fio * pow(1.0 - alto, 1.8) + pe) * mix(1.4, 0.35, lado) * forca;
}
