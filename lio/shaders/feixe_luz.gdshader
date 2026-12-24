// O miolo de um raio que desce do céu: cheio no meio, macio nas bordas, com fios que correm para baixo.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.76, 0.22);
uniform float forca = 1.0;
uniform float macio = 1.6;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

uniform sampler2D runas : repeat_enable, filter_linear_mipmap;
uniform float escrita = 0.0;            // quanto da escrita desce em espiral pelo raio

void fragment() {
	float meio = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), macio);
	float n = texture(ruido, vec2(UV.x * 6.0, UV.y * 0.6 - TIME * 2.4)).r;
	float fino = texture(ruido, vec2(UV.x * 23.0, UV.y * 0.25 - TIME * 3.6)).r;
	float fios = 0.34 + 0.80 * smoothstep(0.35, 0.8, n) + 0.55 * smoothstep(0.55, 0.85, fino);
	float alto = smoothstep(0.0, 0.30, UV.y);
	// quatro voltas de letras, que descem girando
	float v = fract(UV.y * 9.0 + UV.x * 2.0 - TIME * 0.9);
	float letra = texture(runas, vec2(UV.x * 6.0 + TIME * 0.12, (v - 0.36) / 0.28)).r * step(0.36, v) * step(v, 0.64);
	float fio = exp(-pow((abs(v - 0.5) - 0.19) / 0.012, 2.0));
	vec3 luz = mix(cor, vec3(1.0, 0.95, 0.74), pow(meio, 3.0) * 0.55) * meio * fios;
	ALBEDO = (luz + cor * (letra * 1.6 + fio * 0.8) * escrita * sqrt(meio)) * alto * forca;
}
