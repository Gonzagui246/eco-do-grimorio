// Fita de luz: a malha traz a linha do meio e a direção (NORMAL); aqui ela ganha largura virada para a câmera.
// UV.x = lado (0 ou 1), UV.y = do começo ao fim; COLOR.a = força.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;

uniform vec3 cor : source_color = vec3(1.0, 0.74, 0.36);
uniform float forca = 1.0;
uniform float largura = 0.012;
uniform sampler2D runas : repeat_enable, filter_linear_mipmap;
uniform float simbolos = 0.0;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = mat3(MODELVIEW_MATRIX) * NORMAL;
	vec3 l = cross(normalize(v), t);
	l /= max(length(l), 1e-4);
	float w = max(largura * COLOR.r, -v.z * 0.0009);
	VERTEX = v + l * (UV.x - 0.5) * 2.0 * w;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float meio = exp(-x * x * 7.0);
	float corre = 0.55 + 0.45 * sin(UV.y * 19.0 - TIME * 3.2);
	float luz = meio * (0.5 + 0.7 * corre);
	if (simbolos > 0.0) {
		float r = texture(runas, vec2(UV.y * 1.6 - TIME * 0.05, UV.x)).r;
		luz = r * 0.9 + exp(-pow((x - 0.94) / 0.05, 2.0)) * 0.8;
	}
	ALBEDO = mix(cor, vec3(1.0, 0.90, 0.66), 0.30 * meio * COLOR.a) * luz * COLOR.a * forca * 1.8;
}
