// Cogumelos da beira da trilha: apagados e pálidos, acendem quando a luz-guia passa e continuam acesos atrás dela.
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

global uniform vec3 luz_ceu;
global uniform vec4 ao_ar_livre;
global uniform vec4 luz_guia;         // xyz = onde ela está, w = força
uniform sampler2D cor : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tinta = vec3(1.0);
uniform vec3 minima = vec3(0.085, 0.095, 0.112);
uniform vec3 brilho : source_color = vec3(1.0, 0.56, 0.18);

varying float aceso;
varying float alto;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 o = MODEL_MATRIX[3].xyz;
	float d = distance(o.xz, luz_guia.xz);
	// a trilha corre para z negativo: quem tem z maior que o dela já foi visitado
	float passou = smoothstep(-3.5, 0.5, o.z - luz_guia.z);
	aceso = luz_guia.w * passou * exp(-d * 0.075) * (0.75 + 0.25 * sin(TIME * 1.4 + o.x * 3.0 + o.z));
	alto = clamp((w.y - o.y) / 0.10, 0.0, 1.0);
}

void fragment() {
	vec3 a = texture(cor, UV).rgb * tinta * (COLOR.a * 2.0);
	ALBEDO = a;
	ROUGHNESS = 0.6;
	SPECULAR = 0.4;
	float g = COLOR.g * COLOR.g * COLOR.g;
	EMISSION = a * (minima * ao_ar_livre.rgb + g * luz_ceu * ao_ar_livre.a) + brilho * aceso * (0.10 + 1.15 * alto * alto);
}
