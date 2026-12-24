// Pinheiros ao longe: imagem recortada, sem luz em tempo real (só a cor do céu na hora do dia).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D cor : source_color, filter_linear_mipmap, repeat_disable;
global uniform vec3 luz_longe;

void vertex() {
	float t = VERTEX.y * 0.12;
	VERTEX.x += sin(TIME * 0.7 + float(INSTANCE_ID) * 1.7) * t * t * 0.05;
}

void fragment() {
	vec4 c = texture(cor, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALBEDO = c.rgb * luz_longe * (0.55 + 0.9 * (1.0 - UV.y));
}
