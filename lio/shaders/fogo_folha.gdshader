// Fogo simulado no Blender, tocado de uma folha de quadros (blender/conjuracoes/). R = calor, G = fumaça iluminada de cima,
// B = fumaça iluminada pela chama, A = opacidade. O cartão gira em pé para a câmera ou, em voo, em volta do rumo.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D folha : filter_linear_mipmap;
uniform sampler2D movimento : filter_linear, hint_default_white;
uniform sampler2D profundidade : hint_depth_texture, filter_nearest;
uniform float lado = 8.0;                    // quadros por linha
uniform float quadros = 64.0;
uniform float com_movimento = 1.0;           // 0 na versão leve: os quadros só se dissolvem
uniform float passo = 0.06;                  // o PASSO de folha_de_quadros.py
uniform vec2 tamanho = vec2(1.0);
uniform vec3 rumo = vec3(0.0, 1.0, 0.0);     // para onde aponta o alto do cartão, no mundo
uniform vec3 arrasto = vec3(0.0);            // quanto a ponta da chama fica para trás (metros)
uniform vec3 cor : source_color = vec3(1.0, 0.42, 0.10);
uniform vec3 luz_fumo : source_color = vec3(0.10, 0.13, 0.17);
uniform float forca = 1.0;
uniform float brilho = 2.6;
uniform float fumo = 1.0;
uniform float contraste = 1.0;               // maior = mais vão escuro entre as labaredas
uniform float macio = 0.12;                  // metros até sumir ao encostar em outra coisa

instance uniform float quadro = 0.0;
instance uniform float vida = 1.0;           // 1 = inteiro; os sopros do rastro vão a zero
instance uniform float espelho = 1.0;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 y = normalize(rumo);
	vec3 v = CAMERA_POSITION_WORLD - centro;
	vec3 x = cross(y, normalize(v));
	x = length(x) > 0.08 ? normalize(x) : normalize(cross(y, INV_VIEW_MATRIX[2].xyz + vec3(0.01, 0.0, 0.02)));
	float e = length(MODEL_MATRIX[0].xyz);
	vec2 p = VERTEX.xy * tamanho * e;
	float alto = UV.y < 0.5 ? 1.0 : 0.0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(centro + x * p.x * espelho + y * p.y + arrasto * alto, 1.0)).xyz;
}

vec4 le(vec2 uv, float q, vec2 dx, vec2 dy) {
	vec2 c = vec2(mod(q, lado), floor(q / lado));
	return textureGrad(folha, (clamp(uv, 0.004, 0.996) + c) / lado, dx, dy);
}

vec2 anda(vec2 uv, float q) {
	vec2 c = vec2(mod(q, lado), floor(q / lado));
	return (textureLod(movimento, (clamp(uv, 0.02, 0.98) + c) / lado, 0.0).rg * 2.0 - 1.0) * passo;
}

void fragment() {
	float q0 = mod(floor(quadro), quadros);
	float q1 = mod(q0 + 1.0, quadros);
	float f = fract(quadro);
	vec2 dx = dFdx(UV) / lado;
	vec2 dy = dFdy(UV) / lado;
	vec4 a;
	if (com_movimento > 0.5) {
		vec2 m = anda(UV, q0);
		a = mix(le(UV - m * f, q0, dx, dy), le(UV + m * (1.0 - f), q1, dx, dy), f);
	} else {
		a = mix(le(UV, q0, dx, dy), le(UV, q1, dx, dy), f);
	}
	// apagar é esfriar: primeiro somem as bordas, por último o miolo
	float h = clamp((a.r - (1.0 - vida) * 0.75) / max(0.25 + 0.75 * vida, 0.01), 0.0, 1.0) * sqrt(clamp(forca, 0.0, 1.0));
	h = pow(h, contraste);
	vec3 chama = cor * (0.35 * h + 1.5 * h * h) + vec3(1.0, 0.62, 0.22) * 1.6 * pow(h, 4.0) + vec3(1.0, 0.86, 0.60) * 2.6 * pow(h, 9.0);
	float o = a.a * fumo * vida;
	vec3 fumaca = (luz_fumo * a.g * a.g * 1.6 + cor * vec3(1.0, 0.72, 0.5) * a.b * a.b * 1.3 * forca) * fumo * vida;
	float corta = 1.0;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	float z = textureLod(profundidade, SCREEN_UV, 0.0).r;
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	corta = smoothstep(0.0, macio, VERTEX.z - w.z / w.w);
#endif
	ALBEDO = (chama * brilho * max(forca, 0.0) + fumaca) * corta;
	ALPHA = clamp(max(o, h * 0.55), 0.0, 1.0) * corta;
}
