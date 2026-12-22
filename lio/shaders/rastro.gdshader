// Rastro do cajado: uma lâmina de luz entre a ponta de agora e a de um instante atrás.
// UV.x = idade (0 = agora), UV.y = do meio do cajado (0) até a ponta (1); COLOR.r = velocidade da ponta.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.5, 0.16);
uniform float forca = 1.0;
uniform float magia = 1.0;              // 0 = só o ar cortado, 1 = a magia do cajado
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

void fragment() {
	// na beirada da malha a interpolação passa um pouco de 0 e de 1
	float idade = clamp(UV.x, 0.0, 1.0);
	float alto = clamp(UV.y, 0.0, 1.0);
	// riscos finos que acompanham o arco e se soltam em farrapos no fim
	float risco = texture(ruido, vec2(idade * 0.35 - TIME * 0.25, alto * 2.4)).r;
	float fino = texture(ruido, vec2(idade * 0.8 - TIME * 0.5, alto * 7.0 + 0.37)).r;
	float rasga = smoothstep(idade * 0.95 - 0.05, idade * 0.95 + 0.30, alto * 0.62 + risco * 0.75 - 0.22);
	float fio = exp(-pow((1.0 - alto) * 11.0, 2.0));
	float corpo = pow(alto, 2.6) * smoothstep(0.28, 0.75, risco * 0.55 + fino * 0.55);
	float some = pow(1.0 - idade, 1.5);
	vec3 quente = mix(cor, vec3(1.0, 0.95, 0.85), 0.75 * fio * some * some);
	ALBEDO = max(quente * (fio * 3.0 + corpo * 1.9 * magia) * rasga * some * COLOR.r * forca, vec3(0.0));
}
