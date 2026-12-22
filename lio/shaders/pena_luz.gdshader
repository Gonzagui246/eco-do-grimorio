// Pena de luz: haste, barbas e contorno. UV.y vai da raiz (0) à ponta (1); a cor da instância dá o brilho.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.60, 0.20);
uniform float forca = 1.0;
uniform float some_perto = 0.0;        // no jogo: a pena que passa a menos destes metros da câmera se apaga, para não tapar a luta

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = UV.y;
	float larga = pow(sin(3.14159 * clamp(0.10 + 0.88 * y, 0.0, 1.0)), 0.55);
	float dentro = smoothstep(0.0, 0.22, larga - x);
	float barbas = 0.55 + 0.45 * sin(y * 74.0 - x * 26.0);
	float haste = exp(-pow(x / 0.07, 2.0)) * (1.0 - 0.7 * y);
	float contorno = dentro * exp(-pow((larga - x - 0.16) / 0.11, 2.0));
	float corre = 0.75 + 0.45 * sin(y * 5.0 - TIME * 3.1 + COLOR.r * 20.0);
	float perto = some_perto > 0.0 ? smoothstep(some_perto * 0.45, some_perto, -VERTEX.z) : 1.0;
	ALBEDO = mix(cor, vec3(1.0, 0.90, 0.68), haste * 0.6) * (dentro * 0.26 * barbas * (1.15 - 0.6 * y) + contorno * 0.24 + haste * 0.42) * corre * COLOR.a * forca * perto;
}
