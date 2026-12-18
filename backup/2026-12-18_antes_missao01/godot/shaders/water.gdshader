// Riacho: azul-turquesa com ondinhas que correm, brilho do sol e espuma nas margens (UV.x = atravessando o riacho).
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform vec4 deep : source_color = vec4(0.12, 0.55, 0.75, 0.82);
uniform vec4 shallow : source_color = vec4(0.4, 0.88, 0.9, 0.7);
uniform float speed = 0.35;

void fragment() {
	vec2 uv = UV;
	float n = texture(detail, vec2(uv.x * 0.8, uv.y * 0.25 - TIME * speed)).r;
	float n2 = texture(detail, vec2(uv.x * 1.7 + 0.3, uv.y * 0.6 - TIME * speed * 1.6)).r;
	float edge = abs(uv.x - 0.5) * 2.0;
	vec3 c = mix(deep.rgb, shallow.rgb, edge * edge);
	float foam = smoothstep(0.78, 0.95, edge + (n2 - 0.5) * 0.25) + smoothstep(0.72, 0.8, n * n2 * 1.8) * 0.6;
	c = mix(c, vec3(0.95, 1.0, 1.0), clamp(foam, 0.0, 1.0));
	float spark = smoothstep(0.82, 0.9, n2 * n * 1.9);
	ALBEDO = c;
	EMISSION = vec3(1.0) * spark * 0.6;
	ALPHA = mix(deep.a, 1.0, clamp(foam, 0.0, 1.0));
	ROUGHNESS = 0.2;
	SPECULAR = 0.6;
}
