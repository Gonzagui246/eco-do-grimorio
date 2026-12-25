// Chama em cartão que sempre olha para a câmera (gira só na vertical).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float vela = 0.0;      // 1 = chama de vela, 0 = labareda
uniform float forca = 3.0;
uniform float semente = 0.0;
uniform float macia = 0.0;     // 1 = a base se desfaz, sem a linha reta do cartão (fogo grande visto de perto)
uniform vec3 pende = vec3(0.0);
uniform float frio = 0.0;               // 1 = o fogo tomado: roxo e escuro   // para onde a chama se inclina (mundo)

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return n(p) * 0.55 + n(p * 2.1 + 3.1) * 0.28 + n(p * 4.3 + 7.7) * 0.17; }

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	vec3 d = CAMERA_POSITION_WORLD - c;
	d.y = 0.0;
	d = normalize(d + vec3(1e-5, 0.0, 0.0));
	vec3 x = cross(vec3(0.0, 1.0, 0.0), d);
	float ex = length(MODEL_MATRIX[0].xyz), ey = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * ex, 0.0), vec4(normalize(vec3(0.0, 1.0, 0.0) + pende) * ey, 0.0), vec4(d, 0.0), vec4(c, 1.0));
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME;
	vec3 c;
	float a;
	if (vela > 0.5) {
		p.x += (n(vec2(t * 2.3 + semente, p.y * 1.2)) - 0.5) * 0.45 * p.y;
		float w = 0.42 * pow(max(0.0, sin(3.1416 * pow(p.y, 0.62))), 0.8) + 0.001;
		float r = abs(p.x) / w;
		a = smoothstep(1.0, 0.35, r) * smoothstep(0.0, 0.06, p.y) * smoothstep(1.0, 0.9, p.y);
		c = mix(vec3(1.0, 0.42, 0.08), vec3(1.0, 0.80, 0.42), smoothstep(0.9, 0.1, r));
		c = mix(vec3(0.10, 0.18, 0.5), c, smoothstep(0.02, 0.28, p.y));
	} else {
		vec2 q = vec2(p.x * 1.5 + semente, p.y * 1.5 - t * 1.55);
		float d = fbm(q * 1.6 + vec2(0.0, 0.0));
		p.x += (d - 0.5) * 1.1 * p.y;
		float f = fbm(vec2(p.x * 2.6 + semente * 3.0, p.y * 1.7 - t * 2.1));
		float w = (1.0 - p.y) * (0.55 + 0.45 * n(vec2(p.x * 3.0 + semente, t * 1.4)));
		float r = abs(p.x);
		float v = f * 1.25 + 0.42 - p.y * 1.15 - r * r * 1.25 - r * 0.25;
		a = smoothstep(0.18, 0.62, v) * smoothstep(0.0, 0.05, p.y) * smoothstep(1.0, 0.75, r) * smoothstep(1.0, 0.8, p.y);
		a *= mix(1.0, smoothstep(0.0, 0.30, p.y + (f - 0.5) * 0.25 - r * 0.10), macia);
		c = mix(vec3(0.95, 0.14, 0.015), vec3(1.0, 0.46, 0.08), smoothstep(0.25, 0.65, v));
		c = mix(c, vec3(1.0, 0.80, 0.38), smoothstep(0.62, 1.0, v));
	}
	float claro = clamp(dot(c, vec3(0.35, 0.60, 0.25)), 0.0, 1.0);
	c = mix(c, mix(vec3(0.05, 0.0, 0.12), vec3(0.42, 0.13, 0.95), smoothstep(0.10, 0.90, claro)), frio);
	ALBEDO = c * a * forca;
	ALPHA = 1.0;
}
