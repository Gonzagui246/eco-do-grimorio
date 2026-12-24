// Papel velho visto de perto: beira roída, dobras, manchas e a luz da vela vindo de um canto.
shader_type canvas_item;

uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform vec2 tam = vec2(900.0, 1240.0);     // medidas do desenho; a beira e as dobras são contadas nelas
uniform float semente = 0.0;
uniform float beira = 11.0;                 // o quanto a beira é irregular
uniform float dobras = 1.0;                 // folha que andou dobrada em três
uniform float livro = 0.0;                  // 1 = duas páginas presas pelo meio
uniform float claro = 1.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return n(p) * 0.55 + n(p * 2.1 + 3.1) * 0.28 + n(p * 4.3 + 7.7) * 0.17; }

void fragment() {
	vec2 p = UV * tam;
	vec2 b = min(p, tam - p);
	float s = semente * 7.3;
	float roi = (fbm(p / 34.0 + s) - 0.5) * 2.6 + (n(p / 6.0 + s) - 0.5) * 0.7;
	float d = min(b.x, b.y) + roi * beira;
	d = min(d, length(b) - 26.0 + roi * beira);              // cantos gastos
	float a = smoothstep(beira * 0.75, beira * 0.75 + 2.2, d);

	vec2 e = p / 1875.0 + 0.1 + fract(semente * 0.37);
	vec3 c = textureGrad(papel, abs(fract(e * 0.5) * 2.0 - 1.0), dFdx(e), dFdy(e)).rgb;       // vai e volta, para não mostrar a emenda
	c = mix(vec3(dot(c, vec3(0.33))), c, 0.82) * 1.45;
	c *= 0.90 + 0.20 * fbm(p / 260.0 + s * 1.7);
	c *= mix(vec3(0.42, 0.33, 0.24), vec3(1.0), smoothstep(-6.0, 95.0, d + (fbm(p / 60.0 + s) - 0.5) * 60.0));
	float m = smoothstep(0.62, 0.74, fbm(p / 190.0 + s * 3.1));      // manchas de umidade
	c *= 1.0 - 0.13 * m - 0.10 * smoothstep(0.05, 0.0, abs(fbm(p / 190.0 + s * 3.1) - 0.62));
	if (dobras > 0.5) {
		for (int i = 1; i < 3; i++) {
			float v = p.y - tam.y * float(i) / 3.0 + (n(vec2(p.x / 90.0, float(i) + s)) - 0.5) * 5.0;
			c *= 1.0 - 0.20 * exp(-v * v / 5.0) + 0.09 * exp(-(v - 5.0) * (v - 5.0) / 40.0) - 0.05 * smoothstep(-70.0, 0.0, v) * step(v, 0.0);
		}
	}
	if (livro > 0.5) {
		float x = p.x - tam.x * 0.5;
		c *= 1.0 - 0.62 * exp(-abs(x) / 34.0) + 0.10 * exp(-(abs(x) - 120.0) * (abs(x) - 120.0) / 5000.0);
	}
	vec2 q = (UV - vec2(0.80, 0.86)) * vec2(tam.x / tam.y, 1.0);
	float luz = 1.0 - smoothstep(0.05, 1.25, length(q));
	c *= mix(vec3(0.50, 0.54, 0.66), vec3(1.16, 1.03, 0.84), luz) * claro;
	COLOR = vec4(c, a * COLOR.a);
}
