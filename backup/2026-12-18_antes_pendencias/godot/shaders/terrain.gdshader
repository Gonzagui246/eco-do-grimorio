// Chão do bosque: mistura grama / trilha de terra / musgo escuro / corrupção roxa a partir de um mapa (splat) no mundo.
shader_type spatial;
render_mode cull_back;

uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform vec2 world_min = vec2(-120.0, -120.0);
uniform vec2 world_size = vec2(240.0, 240.0);
uniform vec4 grass_a : source_color = vec4(0.42, 0.72, 0.25, 1.0);
uniform vec4 grass_b : source_color = vec4(0.58, 0.80, 0.30, 1.0);
uniform vec4 moss : source_color = vec4(0.25, 0.47, 0.2, 1.0);
uniform vec4 dirt : source_color = vec4(0.78, 0.6, 0.38, 1.0);
uniform vec4 dirt_edge : source_color = vec4(0.6, 0.45, 0.28, 1.0);
uniform vec4 cliff : source_color = vec4(0.55, 0.5, 0.48, 1.0);
uniform vec4 corrupt : source_color = vec4(0.3, 0.2, 0.36, 1.0);
uniform vec4 village : source_color = vec4(0.72, 0.68, 0.6, 1.0);

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = (wpos.xz - world_min) / world_size;
	vec4 s = texture(splat, uv);
	float n1 = texture(detail, wpos.xz * 0.045).r;
	float n2 = texture(detail, wpos.xz * 0.21).r;
	vec3 g = mix(grass_a.rgb, grass_b.rgb, smoothstep(0.35, 0.65, n1));
	g *= 0.9 + 0.2 * n2;
	g = mix(g, moss.rgb, s.g * 0.85);
	float p = smoothstep(0.35, 0.6, s.r + (n2 - 0.5) * 0.35);
	float pe = smoothstep(0.15, 0.4, s.r + (n2 - 0.5) * 0.3) - p;
	vec3 c = mix(g, dirt_edge.rgb, clamp(pe, 0.0, 1.0));
	c = mix(c, dirt.rgb * (0.9 + 0.2 * n2), p);
	c = mix(c, village.rgb * (0.85 + 0.25 * n2), smoothstep(0.4, 0.7, s.a) * p);
	float steep = 1.0 - smoothstep(0.62, 0.8, wnorm.y);
	c = mix(c, cliff.rgb * (0.8 + 0.3 * n2), steep);
	c = mix(c, corrupt.rgb * (0.75 + 0.45 * n1), s.b * smoothstep(0.35, 0.95, n2 + s.b * 0.5) * 0.6);
	ALBEDO = c;
	EMISSION = vec3(0.55, 0.2, 0.75) * s.b * s.b * (0.08 + 0.1 * sin(TIME * 2.0 + wpos.x * 0.3 + wpos.z * 0.2));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.1, 0.25, nl) * 0.8 + smoothstep(0.5, 0.65, nl) * 0.2;
	float att = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		att = mix(0.0, 1.0, smoothstep(0.25, 0.75, att));
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * att;
}
