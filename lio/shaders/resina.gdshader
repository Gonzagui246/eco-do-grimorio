// Fio de resina no chão. UV.x = metros desde o começo, UV.y = de um lado (0) ao outro (1).
// O fogo entra num ponto e corre para os dois lados: já queimou tudo entre `de` e `ate`.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled, depth_draw_opaque, ambient_light_disabled;

global uniform vec3 luz_longe;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float de = 1000.0;
uniform float ate = 1000.0;
uniform float esfria = 0.0;            // 1 = brasa apagada, só a marca preta

void fragment() {
	float r = texture(ruido, vec2(UV.x * 0.19, UV.y * 0.23)).r;
	float r2 = texture(ruido, vec2(UV.x * 0.73, UV.y * 0.6)).r;
	float r3 = texture(ruido, vec2(UV.x * 0.07, 0.37)).r;
	float vivo = texture(ruido, vec2(UV.x * 0.9, UV.y * 0.6) + vec2(TIME * 0.03, 0.0)).r;
	// a largura engorda e afina; aqui e ali ela quase some e sobra um fio
	float borda = abs(UV.y - 0.5 + (r2 - 0.5) * 0.22) * 2.0 / mix(0.40, 1.0, smoothstep(0.30, 0.66, r3)) + (r - 0.5) * 1.1;
	float cobre = 1.0 - smoothstep(0.52, 0.66, borda);
	float gordo = 1.0 - smoothstep(0.0, 0.60, borda);
	float q = step(de, UV.x) * step(UV.x, ate);
	float frente = min(abs(UV.x - de), abs(UV.x - ate));
	float brasa = q * exp(-frente * 1.1) * (1.0 - esfria);
	float cinza = q * (1.0 - smoothstep(0.7, 1.15, borda));
	// âmbar: escuro onde é grosso, mel onde afina, com um fio de céu refletido
	vec3 mel = mix(vec3(0.115, 0.040, 0.006), vec3(0.036, 0.011, 0.002), gordo) * (0.6 + 0.8 * r2);
	ALBEDO = mix(mel, vec3(0.008, 0.007, 0.007), q);
	ROUGHNESS = mix(0.24 + 0.22 * r2, 0.95, q);
	SPECULAR = mix(0.42, 0.2, q);
	vec3 n = normalize(vec3((r2 - 0.5) * 0.9 * (1.0 - q), 1.0, (r - 0.5) * 0.9 * (1.0 - q) + (UV.y - 0.5) * 0.5));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = (1.0 - q) * (luz_longe * fres * 0.7 + mel * luz_longe * 16.0) + vec3(1.0, 0.30, 0.05) * (brasa * 5.0 + q * step(0.62, vivo) * 0.5 * (1.0 - esfria));
	ALPHA = max(cobre * mix(0.90, 0.9, q), cinza * 0.85);
}
