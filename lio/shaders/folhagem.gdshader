// Igual ao cenario.gdshader, para folhas: recorte pela transparência e duas faces.
// COLOR: r = rebatida do fogo, g = céu e lua, b = velas (raiz cúbica); a = tinta da peça.
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

global uniform float casa_fogo;
uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alfa : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tinta = vec3(1.0);
uniform float aspereza = 1.0;
uniform float metal = 0.0;
uniform float brilho = 0.35;
uniform float brasa = 0.0;
uniform vec3 cor_fogo = vec3(1.0, 0.45, 0.16);
uniform vec3 cor_vela = vec3(1.0, 0.55, 0.22);
uniform vec3 cor_noite = vec3(0.36, 0.60, 1.0);
uniform vec3 minima = vec3(0.085, 0.095, 0.112);      // o que o olho ainda enxerga na sombra
uniform float f_fogo = 5.0;
uniform float f_vela = 3.0;
uniform float f_noite = 0.35;

void fragment() {
	vec3 a = texture(cor, UV).rgb * tinta * (COLOR.a * 2.0);
	ALPHA = texture(alfa, UV).r;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 o = texture(orm, UV).rgb;
	NORMAL_MAP = texture(relevo, UV).rgb;
	ALBEDO = a;
	ROUGHNESS = clamp(o.g * aspereza, 0.05, 1.0);
	METALLIC = o.b * metal;
	SPECULAR = brilho;
	vec3 l = COLOR.rgb * COLOR.rgb * COLOR.rgb;
	EMISSION = a * mix(1.0, o.r, 0.8) * (minima + l.r * f_fogo * casa_fogo * cor_fogo + l.g * f_noite * cor_noite + l.b * f_vela * cor_vela);
	if (brasa > 0.0) {
		float q = texture(cor, UV * 1.7 + vec2(TIME * 0.006, 0.0)).g;
		float p = smoothstep(0.30, 0.02, q) * (0.7 + 0.3 * sin(TIME * 1.7 + UV.x * 20.0));
		EMISSION += vec3(1.0, 0.20, 0.03) * p * brasa * casa_fogo;
	}
}
