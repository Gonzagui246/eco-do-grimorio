// Aro de luz com escrita: dois fios nas bordas, as letras correndo entre eles e, nas rodas grandes, olhos abertos entre as palavras.
// UV.x = volta (0 a 1), UV.y = de uma borda à outra.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.74, 0.20);
uniform float forca = 1.0;
uniform sampler2D runas : repeat_enable, filter_linear_mipmap;
uniform float voltas = 3.0;             // quantas vezes a escrita se repete na volta
uniform float gira = 0.03;
uniform float olhos = 0.0;              // quantos olhos em volta; 0 = só escrita
uniform float acende = 1.0;             // 0 a 1: a roda se escreve, de uma ponta à outra
uniform float some_perto = 0.0;

void fragment() {
	float a = UV.x;
	float y = UV.y;
	float w = max(fwidth(y), 0.001);
	float g = max(0.030, w);
	float fio = exp(-pow((y - 0.07) / g, 2.0)) + exp(-pow((y - 0.93) / g, 2.0)) + 0.35 * exp(-pow((y - 0.16) / g, 2.0)) + 0.35 * exp(-pow((y - 0.84) / g, 2.0));
	float letra = texture(runas, vec2(a * voltas + TIME * gira, (y - 0.22) / 0.56)).r * step(0.22, y) * step(y, 0.78);
	float olho = 0.0;
	if (olhos > 0.5) {
		float c = fract((a + TIME * gira / voltas) * olhos) * 2.0 - 1.0;
		float x = c / 0.30;
		float alto = 0.30 * sqrt(max(0.0, 1.0 - x * x));
		float d = abs(y - 0.5);
		float dentro = step(abs(x), 1.0);
		float palpebra = dentro * exp(-pow((d - alto) / 0.035, 2.0));
		float r = length(vec2(x * 0.30, y - 0.5));
		float iris = exp(-pow((r - 0.13) / 0.035, 2.0)) + exp(-pow(r / 0.05, 2.0)) * 1.8;
		letra *= smoothstep(1.0, 1.35, abs(x));
		olho = palpebra * 1.4 + iris * dentro;
	}
	float corre = 0.72 + 0.28 * sin(6.2832 * a * 3.0 - TIME * 2.1);
	float escrita = smoothstep(a - 0.02, a + 0.02, acende * 1.05);
	float ponta = exp(-pow((acende * 1.05 - a) / 0.02, 2.0)) * step(acende, 0.995);
	float lado = FRONT_FACING ? 1.0 : 0.42;
	float perto = some_perto > 0.0 ? smoothstep(some_perto * 0.35, some_perto, -VERTEX.z) : 1.0;
	vec3 quente = mix(cor, vec3(1.0, 0.95, 0.74), clamp(letra * 0.35 + olho * 0.3, 0.0, 0.7));
	ALBEDO = quente * ((0.05 + fio * 1.1 + letra * 1.5 + olho * 1.6) * corre * escrita + ponta * 3.0) * lado * forca * perto;
}
