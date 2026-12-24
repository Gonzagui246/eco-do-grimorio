// Medalhão de luz que paira em volta do mago: dois aros, riscos de relógio e uma runa no meio. Sempre virado para a câmera.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D runas : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(1.0, 0.70, 0.22);
uniform float qual = 0.0;
uniform float forca = 0.0;

void vertex() {
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * e, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * e, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float aro(float r, float onde, float larg) {
	return exp(-pow((r - onde) / larg, 2.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU;
	float riscos = smoothstep(0.86, 0.96, cos(TAU * (a + TIME * 0.05) * 24.0)) * step(0.72, r) * step(r, 0.80);
	float raios = smoothstep(0.93, 1.0, cos(TAU * (a - TIME * 0.03) * 8.0)) * step(0.50, r) * smoothstep(1.0, 0.55, r);
	vec2 q = p / 0.44;
	float s = texture(runas, vec2((floor(qual) + 0.5 + q.x * 0.5) / 24.0, 0.5 + q.y * 0.5)).r * step(max(abs(q.x), abs(q.y)), 1.0);
	float luz = aro(r, 0.84, 0.020) * 1.4 + aro(r, 0.68, 0.014) + aro(r, 0.50, 0.012) * 0.7 + riscos * 0.8 + raios * 0.7 + s * 1.7 + 0.10 * smoothstep(0.84, 0.3, r);
	ALBEDO = mix(cor, vec3(1.0, 0.93, 0.70), s * 0.4) * luz * forca * step(r, 1.0);
}
