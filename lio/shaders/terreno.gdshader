// Chão da floresta: folhas e musgo, com barro pisado na trilha (COLOR.r), usando a mesma luz dos cenários.
// COLOR: r = quanto é trilha, g = céu (raiz cúbica); a = tinta.
shader_type spatial;
#ifdef FORA
render_mode ambient_light_disabled, vertex_lighting;
#else
render_mode ambient_light_disabled;
#endif

global uniform vec3 luz_ceu;
global uniform vec4 ao_ar_livre;
uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D cor2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo2 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm2 : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tinta = vec3(1.0);
uniform vec3 tinta2 = vec3(1.0);
uniform vec3 minima = vec3(0.085, 0.095, 0.112);
uniform float brilho = 0.3;
uniform float poca = 0.0395;           // quanto maior, mais poças na trilha

void fragment() {
	// duas escalas da mesma textura escondem a repetição
	vec3 c1 = texture(cor, UV).rgb;
	vec3 c1b = texture(cor, UV * 0.31 + vec2(0.37, 0.11)).rgb;
	c1 *= 0.55 + 0.9 * dot(c1b, vec3(0.333)) / 0.30 * 0.5;
	vec3 c2 = texture(cor2, UV * 1.25).rgb;
	vec3 o1 = texture(orm, UV).rgb;
	vec3 o2 = texture(orm2, UV * 1.25).rgb;
	// a mistura segue o desenho das folhas em vez de um degradê liso
	float h = dot(c1, vec3(0.333));
	float k = smoothstep(0.32, 0.68, COLOR.r + (0.28 - h) * 0.9);
	vec3 a = mix(c1 * tinta, c2 * tinta2, k) * (COLOR.a * 2.0);
	vec3 o = mix(o1, o2, k);
#ifndef LEVE
	NORMAL_MAP = mix(texture(relevo, UV).rgb, texture(relevo2, UV * 1.25).rgb, k);
	// barro molhado: as partes baixas da trilha seguram água e refletem a lua
	float baixo = textureLod(cor2, UV * 0.11 + 0.2, 5.0).g + 0.35 * textureLod(cor2, UV * 0.43, 5.0).g;
	float agua = smoothstep(poca + 0.004, poca - 0.002, baixo) * smoothstep(0.35, 0.9, COLOR.r);
	NORMAL_MAP = mix(NORMAL_MAP, vec3(0.5, 0.5, 1.0), agua * 0.92);
#else
	float agua = 0.0;
#endif
	ALBEDO = a * (1.0 - 0.35 * agua);
	ROUGHNESS = clamp(mix(o.g * 0.92, 0.24, agua), 0.05, 1.0);
	SPECULAR = mix(brilho, 0.5, agua);
	float g = COLOR.g * COLOR.g * COLOR.g;
	EMISSION = a * mix(1.0, o.r, 0.8) * (minima * ao_ar_livre.rgb + g * luz_ceu * ao_ar_livre.a);
}
