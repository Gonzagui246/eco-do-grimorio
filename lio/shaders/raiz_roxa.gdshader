// Raízes roxas que fecham passagens. COLOR.a = distância da base (0) à ponta (1), gravada por construcoes.raizes().
// `queima` vai de 0 a 1: o fogo entra pelas pontas e elas se encolhem até o chão. `pulsa` = dor de quem apanhou sem ser queimado.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform sampler2D cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 tinta = vec3(0.34, 0.27, 0.42);
uniform vec3 veia : source_color = vec3(0.50, 0.13, 0.74);
uniform float queima = 0.0;
uniform float pulsa = 0.0;

varying float ponta;
varying vec3 mundo;

void vertex() {
	ponta = COLOR.a;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mundo = p;
	// respiram devagar; feridas, se retorcem
	float onda = sin(TIME * 0.9 + p.x * 1.7 + p.y * 2.1) * 0.018 + sin(TIME * 23.0 + p.y * 9.0) * 0.035 * pulsa;
	VERTEX += NORMAL * (onda * ponta + 0.012 * pulsa);
	// perto do fogo murcham
	float k = smoothstep(1.0 - queima * 1.25 - 0.22, 1.0 - queima * 1.25 + 0.02, ponta);
	VERTEX -= NORMAL * 0.05 * k * step(0.001, queima);
	VERTEX.y -= 0.25 * k * step(0.001, queima);
}

void fragment() {
	vec2 u = UV * 1.3;
	vec3 c = texture(cor, u).rgb * tinta * 1.7;
	vec3 o = texture(orm, u).rgb;
	float r = texture(ruido, vec2(mundo.x + mundo.z, mundo.y) * 0.55).r;
	float r2 = texture(ruido, UV * vec2(1.0, 0.35) * 0.8 + vec2(0.0, -TIME * 0.05)).r;
	float corte = 1.0 - queima * 1.25 + (r - 0.5) * 0.30;
	if (queima > 0.0 && ponta > corte) {
		discard;
	}
	float brasa = queima > 0.0 ? smoothstep(corte - 0.16, corte, ponta) : 0.0;
	float carvao = queima > 0.0 ? smoothstep(corte - 0.42, corte - 0.10, ponta) : 0.0;
	float luz = pow(COLOR.g, 3.0) * 2.0;
	c = mix(c, vec3(0.012, 0.010, 0.012), carvao * 0.92);
	ALBEDO = c;
	ROUGHNESS = clamp(o.g * 0.62, 0.22, 1.0);        // úmidas
	SPECULAR = 0.55;
	NORMAL_MAP = texture(normal, u).rgb;
	NORMAL_MAP_DEPTH = 1.6;
	AO = clamp(luz * 3.0, 0.3, 1.0) * o.r;
	AO_LIGHT_AFFECT = 0.5;
	// veias finas e sujas: só se vê bem quando o pulso passa por elas
	float v = smoothstep(0.665, 0.70, r2) * (1.0 - smoothstep(0.70, 0.78, r2)) * (0.35 + 0.65 * smoothstep(0.35, 0.65, r)) * (1.0 - carvao);
	float bate = 0.45 + 0.55 * pow(0.5 + 0.5 * sin(TIME * 1.5 - ponta * 6.0), 3.0);
	EMISSION = veia * v * (0.10 + 0.55 * bate * bate + 3.0 * pulsa) + mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.20), brasa) * pow(brasa, 2.0) * 7.0;
}
