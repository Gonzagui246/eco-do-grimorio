// Material dos cenários: textura escaneada + luz rebatida calculada no Blender (cor do vértice).
// COLOR: r = rebatida do fogo, g = céu e lua, b = velas (raiz cúbica); a = tinta da peça.
shader_type spatial;
#ifdef FORA
render_mode ambient_light_disabled, vertex_lighting;
#else
render_mode ambient_light_disabled;
#endif

global uniform float casa_fogo;
global uniform vec3 luz_ceu;          // cor e força do céu na hora do dia (atmosfera.gd)
global uniform vec4 ao_ar_livre;      // rgb = quanto resta da luz mínima lá fora, a = quanto resta do céu
uniform float fora = 0.0;             // 1 = peça ao ar livre
uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tinta = vec3(1.0);
uniform float aspereza = 1.0;
uniform float metal = 0.0;
uniform float brilho = 0.35;
uniform float brasa = 0.0;
uniform vec3 cor_fogo = vec3(1.0, 0.45, 0.16);
uniform vec3 cor_vela = vec3(1.0, 0.55, 0.22);
uniform vec3 minima = vec3(0.085, 0.095, 0.112);      // o que o olho ainda enxerga na sombra
uniform float f_fogo = 5.0;
uniform float f_vela = 3.0;
uniform float musgo = 0.0;                            // 0 a 1: verde que cresce na sombra e no topo das coisas ao ar livre

varying vec3 mundo;
varying float cima;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cima = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
}

void fragment() {
	// na borda de triângulos finos a interpolação passa dos limites e viraria um ponto branco
	vec4 v = clamp(COLOR, vec4(0.0), vec4(1.0, 0.8, 1.0, 0.75));
	if (!(dot(TANGENT, TANGENT) > 0.5) || !(dot(BINORMAL, BINORMAL) > 0.5)) {
		TANGENT = normalize(cross(NORMAL, vec3(0.31, 0.9, 0.3)));
		BINORMAL = cross(NORMAL, TANGENT);
	}
	vec3 a = texture(cor, UV).rgb * tinta * (v.a * 2.0);
	vec3 o = texture(orm, UV).rgb;
#ifdef LEVE
	if (musgo > 0.0) {
		float m = smoothstep(0.10, 0.75, a.g * 1.6 - 0.25 + cima * 0.55 + 0.35 * smoothstep(0.9, -0.2, mundo.y)) * musgo;
		a = mix(a, vec3(0.060, 0.078, 0.032) * (0.55 + 0.9 * o.g) * (v.a * 2.0), m);
	}
#else
	if (musgo > 0.0) {
		// manchas grandes pela própria textura, em escala larga; mais no topo e perto do chão
		float m = texture(cor, mundo.xz * 0.13 + mundo.y * vec2(0.11, 0.07)).g + 0.5 * texture(cor, mundo.zx * 0.41 + mundo.y * 0.23).g;
		float fio = texture(orm, UV * 2.0).g;
		m = m * 1.4 - 0.75 + cima * 0.55 + 0.35 * smoothstep(0.9, -0.2, mundo.y) + (fio - 0.5) * 0.5;
		m = smoothstep(0.10, 0.55, m) * musgo;
		a = mix(a, vec3(0.060, 0.078, 0.032) * (0.55 + 0.9 * fio) * (v.a * 2.0), m);
		o.g = mix(o.g, 1.0, m);
	}
#endif
#ifndef FORA
	NORMAL_MAP = texture(relevo, UV).rgb;
#endif
	ALBEDO = a;
	ROUGHNESS = clamp(o.g * aspereza, 0.05, 1.0);
	METALLIC = o.b * metal;
	SPECULAR = brilho;
	vec3 l = v.rgb * v.rgb * v.rgb;
	EMISSION = a * mix(1.0, o.r, 0.8) * (minima * mix(vec3(1.0), ao_ar_livre.rgb, fora) + l.r * f_fogo * casa_fogo * cor_fogo + l.g * luz_ceu * mix(1.0, ao_ar_livre.a, fora) + l.b * f_vela * cor_vela);
#ifdef LEVE
	// sem TIME: material parado deixa a sombra da lareira guardada
	EMISSION += vec3(1.0, 0.20, 0.03) * smoothstep(0.30, 0.02, texture(cor, UV * 1.7).g) * 0.7 * brasa * casa_fogo;
#else
	if (brasa > 0.0) {
		float q = texture(cor, UV * 1.7 + vec2(TIME * 0.006, 0.0)).g;
		float p = smoothstep(0.30, 0.02, q) * (0.7 + 0.3 * sin(TIME * 1.7 + UV.x * 20.0));
		EMISSION += vec3(1.0, 0.20, 0.03) * p * brasa * casa_fogo;
	}
#endif
}
