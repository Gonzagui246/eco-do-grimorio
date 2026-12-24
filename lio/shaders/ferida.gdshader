// Bordas da tela quando o Lio está ferido.
shader_type canvas_item;

uniform float forca = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, 1.7);
	float r = length(p);
	float pulso = 0.92 + 0.08 * sin(TIME * 5.0);
	COLOR = vec4(0.10, 0.004, 0.006, smoothstep(1.35 - 0.75 * forca, 1.55, r * pulso) * min(1.0, forca * 1.3));
}
