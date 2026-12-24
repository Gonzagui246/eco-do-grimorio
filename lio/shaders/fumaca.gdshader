// Fumaça escura que se desfaz em fiapos; a cor e a força vêm da partícula, INSTANCE_CUSTOM.y = idade.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 brilho : source_color = vec3(0.30, 0.08, 0.62);
uniform float aceso = 0.08;
uniform float denso = 0.0;       // 1 = fumaça grossa, que fica acesa por mais tempo (a Sombra gigante do sonho)
uniform sampler2D fundo : hint_depth_texture, filter_nearest;
varying float idade;
varying vec2 sorte;

void vertex() {
	mat4 m = mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	m = m * mat4(vec4(cos(INSTANCE_CUSTOM.x), -sin(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(sin(INSTANCE_CUSTOM.x), cos(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
	idade = INSTANCE_CUSTOM.y;
	sorte = vec2(float(INSTANCE_ID) * 0.371, float(INSTANCE_ID) * 0.713);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = texture(ruido, UV * 0.55 + sorte + vec2(0.0, idade * 0.25)).r;
	float n2 = texture(ruido, UV * 1.4 - sorte + n * 0.35).r;
	float fiapo = smoothstep(0.30 + idade * 0.32 - 0.20 * denso, 0.78 - 0.14 * denso, n * 0.6 + n2 * 0.55);
	float a = fiapo * smoothstep(1.0, 0.25, r + (n - 0.5) * 0.7);
	float z = textureLod(fundo, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	a *= clamp((-v.z / v.w + VERTEX.z) * 3.0, 0.0, 1.0);
	ALBEDO = COLOR.rgb + brilho * aceso * (1.0 - idade) * mix(1.0 - idade, 1.0, denso) * fiapo;
	ALPHA = a * COLOR.a;
}
