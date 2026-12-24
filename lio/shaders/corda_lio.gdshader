// Cordas, cordões, argolas e fivelas do Lio novo: sem folha de textura. COLOR = cor (como na tela) e sombra dos cantos; UV = (volta em torno da perna da corda, comprimento em metros); UV2 = (aspereza, metal ou -1 para corda).
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform float fibra = 1.0;                  // as fibras torcidas dentro de cada perna da corda
uniform float dobra = 0.6;

varying vec3 v_cor;

// a cor de cada ponto vem gravada como na tela; o modo leve (OpenGL) já a entrega em luz
vec3 luz(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
#endif
}

void vertex() {
	v_cor = luz(COLOR.rgb);
}

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ondula(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1.0, 0.0)), f.x), mix(acaso(i + vec2(0.0, 1.0)), acaso(i + vec2(1.0, 1.0)), f.x), f.y);
}

// quanto o desenho anda de um ponto da tela ao outro
float passo(float x) {
	return length(vec2(dFdx(x), dFdy(x)));
}

void fragment() {
	vec3 c = v_cor;
	vec3 n = NORMAL;
	if (UV2.y < -0.5) {
		// a mesma conta do Blender: dois feixes de fibras torcidas, entortados por um ruído
		float z = ondula(vec2(sin(UV.x) * 1.4, UV.y * 160.0) + UV.y * 40.0);
		float a = UV.x * 15.0 + UV.y * 1150.0 + z * 9.0;
		float b = UV.x * 37.0 + UV.y * 2650.0 + z * 16.0;
		float fa = fibra * (1.0 - smoothstep(1.7, 3.8, passo(UV.x * 15.0 + UV.y * 1150.0)));
		float fb = fibra * (1.0 - smoothstep(1.7, 3.8, passo(UV.x * 37.0 + UV.y * 2650.0)));
		float s = sin(a);
		c = mix(c, vec3(0.030, 0.019, 0.011), 0.45 * mix(0.17, smoothstep(-0.2, -1.0, s), fa));
		c = mix(c, vec3(0.44, 0.34, 0.22), 0.3 * mix(0.13, smoothstep(0.3, 1.0, sin(b)), fb) * step(0.08, v_cor.r));
		// relevo das fibras: a inclinação do desenho na tela
		vec3 gx = dFdx(VERTEX);
		vec3 gy = dFdy(VERTEX);
		vec2 da = vec2(dFdx(UV.x), dFdy(UV.x)) * 15.0 + vec2(dFdx(UV.y), dFdy(UV.y)) * 1150.0;
		da *= cos(a) * fa * 0.00035;
		vec3 r1 = cross(gy, n);
		vec3 r2 = cross(n, gx);
		float det = dot(gx, r1);
		n = normalize(abs(det) * n - sign(det) * (da.x * r1 + da.y * r2));
	}
	ALBEDO = c;
	NORMAL = n;
	ROUGHNESS = UV2.x;
	METALLIC = max(UV2.y, 0.0);
	SPECULAR = UV2.y < -0.5 ? 0.16 : mix(0.1, 0.5, step(0.05, UV2.y));
	AO = COLOR.a;
	AO_LIGHT_AFFECT = dobra;
}
