// Lago parado à noite: água escura, a mata da outra margem refletida em sombra, o céu claro acima dela e anéis onde algo toca a água.
shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, cull_disabled;

global uniform vec3 luz_longe;
uniform sampler2D ondas : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fundo : hint_depth_texture, filter_linear;
uniform vec4 aneis[10];                // x, z, idade em segundos e força (0 = nenhum)
uniform float sombra = 0.0;            // 0 a 1: a água fica negra e agitada quando as criaturas acordam
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float t = TIME;
	vec2 n = texture(ondas, p * 0.085 + vec2(t * 0.006, t * 0.004)).xy + texture(ondas, p * 0.21 - vec2(t * 0.009, -t * 0.007)).xy - 1.0;
	n *= (0.30 + 0.55 * sombra) / (1.0 + 0.06 * distance(mundo, CAMERA_POSITION_WORLD));      // de longe a ondulação se perde
	for (int i = 0; i < 10; i++) {
		vec4 a = aneis[i];
		if (a.w <= 0.0) { continue; }
		vec2 d = p - a.xy;
		float r = length(d) + 1e-4;
		float frente = 0.25 + a.z * 1.15;
		float o = sin((r - frente) * 14.0) * exp(-pow((r - frente * 0.8) / (0.35 + a.z * 0.30), 2.0)) * a.w * exp(-a.z * 0.9);
		n += d / r * o * 0.55;
	}
	vec3 nm = normalize(vec3(n.x, 1.0, n.y));
	vec3 olha = normalize(mundo - CAMERA_POSITION_WORLD);
	vec3 r = reflect(olha, nm);
	r.y = abs(r.y);
	// a linha das copas do outro lado: recorte escuro e irregular
	float ang = atan(r.x, -r.z);
	float copas = 0.20 + 0.10 * texture(ondas, vec2(ang * 0.9, 0.35)).x + 0.07 * texture(ondas, vec2(ang * 4.1, 0.7)).y;
	float ceu = smoothstep(copas - 0.08, copas + 0.12, r.y);
	vec3 alto = luz_longe * mix(1.15, 0.6, smoothstep(0.15, 0.9, r.y));
	vec3 cor = mix(luz_longe * 0.22, alto, ceu);
	float fresnel = 0.03 + 0.97 * pow(1.0 - clamp(dot(nm, -olha), 0.0, 1.0), 4.0);
	float z = texture(fundo, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 q = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, z) * 2.0 - 1.0, 1.0);
#else
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
#endif
	float funda = max(0.0, VERTEX.z - q.z / q.w);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x * 0.6, 1.0, n.y * 0.6)), 0.0)).xyz);
	ALBEDO = vec3(0.006, 0.010, 0.011) * (1.0 - 0.8 * sombra);
	EMISSION = cor * fresnel * (1.0 - 0.55 * sombra);
	ROUGHNESS = 0.14;
	SPECULAR = 0.25;
	ALPHA = smoothstep(0.0, 0.10, funda) * mix(0.55, 0.97, smoothstep(0.0, 1.1, funda));
	// na beira, uma linha fina de espuma que vai e volta
	float beira = 0.05 + 0.03 * sin(t * 0.8 + p.x * 0.7 + p.y * 0.5);
	EMISSION += luz_longe * 0.9 * smoothstep(beira + 0.03, beira, funda) * smoothstep(0.0, 0.02, funda) * smoothstep(-0.05, 0.25, n.x + n.y);
}
