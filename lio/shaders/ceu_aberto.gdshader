// O céu que se abre: nuvens em redemoinho, acesas por dentro, com um olho de luz no meio. UV vai de 0 a 1 num quadro deitado.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.72, 0.24);
uniform float forca = 0.0;
uniform float gira = 1.0;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME * 0.35 * gira;
	float torce = a / TAU + 0.55 * log(r + 0.08) - t * 0.35 / (0.35 + r);
	float n1 = texture(ruido, vec2(torce * 2.0, r * 0.9 - t * 0.10)).r;
	float n2 = texture(ruido, vec2(torce * 5.0 + n1 * 0.3, r * 2.1 + t * 0.16)).r;
	float nuvem = smoothstep(0.32, 0.82, n1 * 0.65 + n2 * 0.45);
	float olho = smoothstep(0.34, 0.06, r + (n2 - 0.5) * 0.10);
	float beira = smoothstep(1.0, 0.45, r + (n1 - 0.5) * 0.35);
	float acesa = exp(-r * 2.6) * 2.2 + 0.25 * pow(nuvem, 3.0);
	vec3 escuro = vec3(0.16, 0.085, 0.035);
	vec3 c = mix(escuro, cor, clamp(acesa * (0.35 + 0.9 * nuvem), 0.0, 1.0)) + cor * acesa * nuvem * 0.6 + vec3(1.0, 0.93, 0.68) * olho * 2.6;
	ALBEDO = c;
	ALPHA = clamp((0.35 + 0.65 * nuvem) * beira + olho, 0.0, 1.0) * clamp(forca, 0.0, 1.0);
}
