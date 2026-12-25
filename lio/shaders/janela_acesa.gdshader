shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// O pano claro atrás de uma janela: a luz vem do fogão, de baixo, e treme com ele.
uniform vec3 cor : source_color = vec3(1.0, 0.55, 0.25);
uniform float forca = 0.0;

void fragment() {
	if (forca < 0.01) {
		discard;
	}
	float treme = 0.90 + 0.06 * sin(TIME * 7.3 + NODE_POSITION_WORLD.x * 3.0) + 0.04 * sin(TIME * 17.9 + NODE_POSITION_WORLD.y);
	vec2 q = (UV - vec2(0.5, 0.72)) * vec2(1.0, 0.8);
	ALBEDO = cor * mix(0.45, 2.1, smoothstep(0.75, 0.0, length(q))) * forca * treme;
}
