// Pinheiros ao longe: imagem recortada, sem luz em tempo real (só o azul da noite).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D cor : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 noite = vec3(0.10, 0.17, 0.27);

void vertex() {
	float t = VERTEX.y * 0.12;
	VERTEX.x += sin(TIME * 0.7 + float(INSTANCE_ID) * 1.7) * t * t * 0.05;
}

void fragment() {
	vec4 c = texture(cor, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALBEDO = c.rgb * noite * (0.55 + 0.9 * (1.0 - UV.y));
}
