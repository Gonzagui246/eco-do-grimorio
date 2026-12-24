// Anel de magia: dois fios finos e, entre eles, símbolos acesos por uma onda de luz que dá a volta.
// UV.x = volta (0 a 1), UV.y = da borda de dentro para a de fora.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.74, 0.36);
uniform float forca = 1.0;
uniform sampler2D runas : repeat_enable, filter_linear_mipmap;
uniform float simbolos = 1.0;          // 0 = só os fios
uniform float voltas = 2.0;            // quantas vezes a faixa de símbolos se repete
uniform float fase = 0.0;
uniform float gira = 0.03;

void fragment() {
	float a = UV.x;
	float fio = exp(-pow((UV.y - 0.06) / 0.030, 2.0)) + 0.7 * exp(-pow((UV.y - 0.94) / 0.030, 2.0));
	// o fio nunca fica mais fino que um ponto da tela
	fio = max(fio, 0.35 * smoothstep(0.10 + fwidth(UV.y), 0.0, abs(UV.y - 0.06)));
	float r = texture(runas, vec2(a * voltas + TIME * gira, (UV.y - 0.20) / 0.60)).r * step(0.20, UV.y) * step(UV.y, 0.80);
	// ondas que percorrem o anel: parte dele acende, parte quase some
	float o1 = 0.5 + 0.5 * sin(TAU * (a * 2.0 + fase) - TIME * 0.9);
	float o2 = 0.5 + 0.5 * sin(TAU * (a * 3.0 - fase * 1.7) + TIME * 0.6);
	float onda = 0.16 + 0.84 * pow(o1 * 0.65 + o2 * 0.35, 2.0);
	vec3 quente = mix(cor, vec3(1.0, 0.90, 0.66), 0.25 * onda * onda);
	ALBEDO = quente * (fio * 1.7 + r * simbolos * 1.6) * onda * forca;
}
