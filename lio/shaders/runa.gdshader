// Uma runa de luz solta no ar: um símbolo da faixa de runas, com o traço vivo e um halo em volta.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D runas : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(1.0, 0.62, 0.22);
uniform float qual = 0.0;              // 0 a 23
uniform float forca = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0), vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = p / 0.62;
	float dentro = step(max(abs(q.x), abs(q.y)), 1.0);
	vec2 u = vec2((floor(qual) + 0.5 + q.x * 0.5) / 24.0, 0.5 + q.y * 0.5);
	float s = texture(runas, u).r * dentro;
	float macio = textureLod(runas, u, 2.5).r * dentro;
	float acende = 0.86 + 0.14 * sin(TIME * 2.3 + qual * 1.7);
	float halo = exp(-dot(p, p) * 5.0) * 0.16;
	ALBEDO = mix(cor, vec3(1.0, 0.92, 0.72), s * 0.45) * (s * 2.2 + macio * 0.9 + halo) * forca * acende;
}
