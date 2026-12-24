// A magia das mãos que toma o corpo: veias acesas que sobem dos dedos pelo braço. Vai por cima da pele e do pano.
// Os braços chegam em pontos do mundo: dedos, pulso, cotovelo e ombro de cada lado.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.46, 0.10);
uniform float forca = 0.0;
uniform float ate = 0.4;                // até onde sobe: 0.33 = pulso, 0.66 = cotovelo, 1 = ombro
uniform vec3 pontos[8];
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 onde;

void vertex() {
	onde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 trecho(vec3 p, vec3 a, vec3 b) {   // distância até o osso e quanto dele já foi
	vec3 d = b - a;
	float t = clamp(dot(p - a, d) / max(dot(d, d), 1e-5), 0.0, 1.0);
	return vec2(length(p - a - d * t), t);
}

void fragment() {
	float melhor = 1.0;
	float sobe = 2.0;
	for (int l = 0; l < 2; l++) {
		for (int k = 0; k < 3; k++) {
			vec2 r = trecho(onde, pontos[l * 4 + k], pontos[l * 4 + k + 1]);
			if (r.x < melhor) {
				melhor = r.x;
				sobe = (float(k) + r.y) / 3.0;
			}
		}
	}
	float dentro = smoothstep(0.15, 0.09, melhor) * smoothstep(ate + 0.06, ate - 0.16, sobe);
	if (dentro < 0.01 || forca < 0.004) {
		discard;
	}
	float n1 = texture(ruido, UV * 5.0 + vec2(0.0, 0.01 * TIME)).r;
	float n2 = texture(ruido, UV * 11.0 + n1 * 0.12).r;
	float veia = pow(1.0 - abs(2.0 * n1 - 1.0), 16.0) + 0.55 * pow(1.0 - abs(2.0 * n2 - 1.0), 14.0);
	float pulso = 0.55 + 0.45 * sin(sobe * 16.0 - TIME * 5.5);
	float borda = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	float mao = smoothstep(0.40, 0.10, sobe);
	ALBEDO = mix(cor, vec3(1.0, 0.88, 0.60), veia * 0.5) * (veia * 1.5 * pulso + borda * 0.35 + mao * 0.10) * dentro * forca;
}
