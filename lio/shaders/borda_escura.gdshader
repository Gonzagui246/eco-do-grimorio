// Escurece as bordas da tela, para o nome de um poder ficar sozinho no meio.
shader_type canvas_item;

uniform float forca = 0.0;

void fragment() {
	float r = length((UV - 0.5) * vec2(1.7, 2.0));
	COLOR = vec4(0.012, 0.008, 0.012, mix(0.38, 0.97, smoothstep(0.25, 1.15, r)) * forca);
}
