// O ar empurrado por um impacto: um anel transparente que entorta o que está atrás dele.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D tela : hint_screen_texture, filter_linear;
uniform vec3 cor : source_color = vec3(1.0);
uniform float t = 0.0;
uniform float forca = 1.0;

void vertex() {
	float k = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * k, INV_VIEW_MATRIX[1] * k, INV_VIEW_MATRIX[2] * k, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = exp(-pow((r - 0.80 * sqrt(max(t, 0.0))) / (0.10 + 0.05 * t), 2.0)) * (1.0 - t) * smoothstep(1.0, 0.92, r);
	vec2 d = p / max(r, 0.001) * a * 0.045 * forca;
	ALBEDO = textureLod(tela, clamp(SCREEN_UV - d * vec2(1.0, -1.0), 0.002, 0.998), 0.0).rgb + cor * a * 0.03 * forca;
	ALPHA = smoothstep(0.0, 0.05, a);
}
