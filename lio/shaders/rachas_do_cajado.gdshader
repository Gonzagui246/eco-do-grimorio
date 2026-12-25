// O poder entra no cajado: as rachaduras da madeira acendem de baixo para cima.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.45, 0.14);
uniform vec3 miolo : source_color = vec3(1.0, 0.80, 0.42);
uniform vec3 pe = vec3(0.0);            // a ponta de baixo, no mundo
uniform vec3 alto = vec3(0.0, 1.0, 0.0); // a ponta de cima, no mundo
uniform float sobe = 0.0;               // 0 a 1: até onde já subiu
uniform float forca = 1.0;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 onde;
varying vec3 repouso;

void vertex() {
	onde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	repouso = VERTEX;
}

void fragment() {
	vec3 eixo = alto - pe;
	float h = dot(onde - pe, eixo) / max(dot(eixo, eixo), 0.001);
	vec2 u = vec2(atan(repouso.x, repouso.z) * 0.32, repouso.y * 1.3);
	float n = texture(ruido, u).r;
	float racha = 1.0 - smoothstep(0.0, 0.055, abs(n - 0.5));
	float feito = 1.0 - smoothstep(sobe - 0.03, sobe + 0.01, h);
	float frente = exp(-pow((h - sobe) / 0.05, 2.0)) * step(0.001, sobe) * step(sobe, 1.1);
	float vivo = 0.7 + 0.3 * texture(ruido, u * 0.7 + vec2(0.0, -TIME * 0.35)).r;
	ALBEDO = (mix(cor, miolo, racha) * racha * feito * 3.0 * vivo + miolo * frente * 2.2) * forca;
}
