// Riacho raso: água escura que corre em UV.y, reflete o céu na beira e deixa ver o fundo no meio.
shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, cull_disabled;

global uniform vec3 luz_longe;
uniform sampler2D ondas : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fundo : hint_depth_texture, filter_linear;

void fragment() {
	vec2 a = UV * vec2(1.9, 0.8) + vec2(0.0, -TIME * 0.22);
	vec2 b = UV * vec2(1.1, 1.5) + vec2(TIME * 0.02, -TIME * 0.15);
	vec3 n = texture(ondas, a).xyz + texture(ondas, b).xyz - 1.0;
	NORMAL_MAP = vec3(0.5 + n.xy * 0.55, 1.0);
	NORMAL_MAP_DEPTH = 0.55;
	float z = texture(fundo, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 p = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, z) * 2.0 - 1.0, 1.0);
#else
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
#endif
	float funda = max(0.0, VERTEX.z - p.z / p.w);
	// o céu só aparece entre as copas: manchas de reflexo quebradas pelas ondas
	vec3 nv = normalize((VIEW_MATRIX * vec4(n.x * 0.55, 1.0, n.y * 0.55, 0.0)).xyz);
	float olho = pow(1.0 - clamp(dot(nv, VIEW), 0.0, 1.0), 5.0);
	float copa = smoothstep(-0.10, 0.45, texture(ondas, UV * vec2(0.10, 0.14) + n.xy * 0.05).x * 2.0 - 1.0 + 0.6 * n.x);
	ALBEDO = vec3(0.012, 0.016, 0.014);
	EMISSION = luz_longe * (0.05 + copa * (3.0 + 6.0 * olho) * smoothstep(0.03, 0.16, n.y));
	ROUGHNESS = 0.17;
	SPECULAR = 0.6;
	// a beira é rasa e some na terra; onde a água bate, uma linha clara de espuma
	ALPHA = smoothstep(0.0, 0.05, funda) * mix(0.50, 0.94, smoothstep(0.0, 0.5, funda));
	float espuma = smoothstep(0.07, 0.02, funda) * smoothstep(0.0, 0.02, funda) * smoothstep(0.05, 0.35, n.x + n.y);
	EMISSION += luz_longe * espuma * 0.8;
}
