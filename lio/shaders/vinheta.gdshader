// Fecha a imagem nas bordas, mais em cima e dos lados, como olhar de dentro do mato.
shader_type canvas_item;

uniform float forca = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.56)) * vec2(1.75, UV.y < 0.56 ? 1.55 : 1.35);
	float grao = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) / 255.0;
	COLOR = vec4(0.0, 0.004, 0.008, smoothstep(0.35, 1.25, length(p)) * forca + grao);
}
