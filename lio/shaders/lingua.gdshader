// Língua de fogo: o ruído rói a mancha de baixo para cima, amarela por dentro e vermelha na ponta.
// INSTANCE_CUSTOM.y = idade da partícula.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float brilho = 1.0;
uniform float frio = 0.0;               // 1 = o fogo tomado: roxo e escuro
uniform float branco = 0.0;             // 1 = o fogo de Brás quando é dele: branco e ouro
varying float idade;
varying vec2 sorte;

void vertex() {
	vec3 cima = normalize(vec3(0.0, 1.0, 0.0) - INV_VIEW_MATRIX[2].xyz * INV_VIEW_MATRIX[2].y + vec3(1e-5));
	vec3 lado = normalize(cross(cima, INV_VIEW_MATRIX[2].xyz));
	float t = length(MODEL_MATRIX[0].xyz) * mix(1.0, 0.55, INSTANCE_CUSTOM.y);
	idade = INSTANCE_CUSTOM.y;
	sorte = fract(vec2(float(INSTANCE_ID) * 0.371, float(INSTANCE_ID) * 0.713));
	float giro = (sorte.x - 0.5) * 0.9;
	vec3 l2 = lado * cos(giro) + cima * sin(giro), c2 = cima * cos(giro) - lado * sin(giro);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(l2 * t, 0.0), vec4(c2 * t, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * t, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float alto = 1.0 - UV.y;                       // 0 embaixo, 1 na ponta
	float n = texture(ruido, UV * vec2(0.55, 0.35) + sorte + vec2(0.0, idade * 0.55)).r;
	float n2 = texture(ruido, UV * vec2(1.3, 0.75) - sorte + vec2(0.0, idade * 1.1)).r;
	p.x += (n - 0.5) * 1.1 * alto;
	float gota = abs(p.x) / mix(0.62, 0.06, alto * alto) ;
	float corpo = (1.0 - gota) * smoothstep(0.0, 0.22, alto) * smoothstep(1.0, 0.70, alto);
	float calor = clamp(corpo * 1.25 - (n2 * 0.75 + idade * 0.70) + 0.30, 0.0, 1.0);
	vec3 c = mix(vec3(0.55, 0.035, 0.004), vec3(1.0, 0.24, 0.030), smoothstep(0.02, 0.35, calor));
	c = mix(c, vec3(1.0, 0.50, 0.11), smoothstep(0.45, 0.95, calor));
	c = mix(c, mix(vec3(0.07, 0.0, 0.17), vec3(0.46, 0.15, 1.0), smoothstep(0.05, 0.85, calor)), frio);
	c = mix(c, mix(vec3(0.70, 0.26, 0.03), vec3(1.0, 0.88, 0.62), smoothstep(0.02, 0.60, calor)), branco);
	ALBEDO = c * smoothstep(0.0, 0.22, calor) * brilho * smoothstep(0.0, 0.08, idade);
}
