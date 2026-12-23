// Igual ao cenario.gdshader, para folhas: recorte pela transparência e duas faces.
// COLOR: r = rebatida do fogo, g = céu e lua, b = velas (raiz cúbica); a = tinta da peça.
shader_type spatial;
#ifdef FORA
render_mode ambient_light_disabled, vertex_lighting, cull_disabled;
#else
render_mode ambient_light_disabled, cull_disabled;
#endif

global uniform float casa_fogo;
global uniform vec3 luz_ceu;          // cor e força do céu na hora do dia (atmosfera.gd)
global uniform vec4 ao_ar_livre;      // rgb = quanto resta da luz mínima lá fora, a = quanto resta do céu
global uniform float folha_abre;      // com o gigante, as folhas a menos destes metros da câmera se desfazem
global uniform vec4 sopro_1;          // golpes de ar: x, z, raio da onda agora, força (scripts/combat/sopro.gd)
global uniform vec4 sopro_2;
global uniform vec4 queimado_1;       // capim queimado: x, z, raio, quanto
global uniform vec4 queimado_2;
global uniform vec4 queimado_3;
uniform float fora = 0.0;             // 1 = peça ao ar livre
uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alfa : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tinta = vec3(1.0);
uniform float aspereza = 1.0;
uniform float metal = 0.0;
uniform float brilho = 0.35;
uniform vec3 cor_fogo = vec3(1.0, 0.45, 0.16);
uniform vec3 cor_vela = vec3(1.0, 0.55, 0.22);
uniform vec3 minima = vec3(0.085, 0.095, 0.112);      // o que o olho ainda enxerga na sombra
uniform float f_fogo = 5.0;
uniform float f_vela = 3.0;
uniform float vento = 0.0;             // quanto a ponta balança, em metros por metro de altura
uniform float contraluz = 0.0;
varying float longe;
varying float queimou;

vec2 empurrao(vec2 p, vec4 s) {
	vec2 d = p - s.xy;
	float r = length(d) + 0.001;
	return d / r * s.w * exp(-pow((r - s.z) / 1.3, 2.0));
}

float torra(vec2 p, vec4 q) {
	return q.w * smoothstep(q.z, q.z * 0.62, distance(p, q.xy) + 0.35 * sin(p.x * 3.1) * sin(p.y * 2.7));
}
#ifdef CAMPO
// capim alto que dobra e fica dobrado onde alguém passou (scripts/environments/capinzal.gd)
uniform sampler2D pisado : filter_linear, hint_default_black;      // r = quanto deitou, gb = para que lado
uniform vec4 area;                    // x, z do canto e o lado do quadrado, em metros
uniform vec4 bicho;                   // x, z, raio e força de quem corre escondido
#endif

void vertex() {
	longe = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
#if !defined(LEVE) || defined(FORA)
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.1 + w.x * 0.35 + w.z * 0.27;
	VERTEX.x += (sin(t) + 0.45 * sin(t * 2.7 + VERTEX.y * 3.0)) * vento * VERTEX.y;
	VERTEX.z += cos(t * 0.8) * vento * 0.6 * VERTEX.y;
	// a onda de um golpe deita o capim e sacode os galhos; onde queimou, ele encolhe e fica preto
	vec2 e = empurrao(w.xz, sopro_1) + empurrao(w.xz, sopro_2);
	queimou = max(torra(w.xz, queimado_1), max(torra(w.xz, queimado_2), torra(w.xz, queimado_3))) * smoothstep(3.0, 1.2, VERTEX.y);
	float deita = min(length(e), 1.0);
	if (deita > 0.002 || queimou > 0.002) {
		float haste = clamp(VERTEX.y, 0.0, 1.4);
		VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(e.x, -0.45 * deita, e.y)) * haste;
		VERTEX.y *= 1.0 - 0.45 * queimou * step(VERTEX.y, 1.6);
	}
#endif
#ifdef CAMPO
	vec3 pe = MODEL_MATRIX[3].xyz;
	vec3 m = textureLod(pisado, (pe.xz - area.xy) / area.z, 0.0).rgb;
	vec2 d = m.gb * 2.0 - 1.0;
	float treme = bicho.w * (1.0 - smoothstep(0.0, bicho.z, distance(pe.xz, bicho.xy)));
	vec3 empurra = vec3(d.x, 0.0, d.y) * m.r * 0.75 + vec3(sin(TIME * 31.0 + pe.x * 5.0), 0.0, cos(TIME * 27.0 + pe.z * 5.0)) * treme * 0.22;
	float alto = VERTEX.y * length(MODEL_MATRIX[1].xyz);
	VERTEX.y *= 1.0 - 0.80 * m.r;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * empurra) * alto;
#endif
}

void fragment() {
	vec3 a = texture(cor, UV).rgb * tinta * (COLOR.a * 2.0);
	ALPHA = texture(alfa, UV).r * (folha_abre > 0.0 ? smoothstep(folha_abre * 0.5, folha_abre, longe) : 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 o = texture(orm, UV).rgb;
#ifndef FORA
	NORMAL_MAP = texture(relevo, UV).rgb;
#endif
	a *= 1.0 - 0.90 * queimou;
	ALBEDO = a;
	ROUGHNESS = clamp(o.g * aspereza, 0.05, 1.0);
	METALLIC = o.b * metal;
	SPECULAR = brilho;
	BACKLIGHT = a * contraluz;
	vec3 l = COLOR.rgb * COLOR.rgb * COLOR.rgb;
	EMISSION = a * mix(1.0, o.r, 0.8) * (minima * mix(vec3(1.0), ao_ar_livre.rgb, fora) + l.r * f_fogo * casa_fogo * cor_fogo + l.g * luz_ceu * mix(1.0, ao_ar_livre.a, fora) + l.b * f_vela * cor_vela);
}
