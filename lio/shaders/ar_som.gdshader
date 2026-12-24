// O ar que a voz empurra: calotas que entortam o que está atrás e se acendem só de raspão. A forma vem do Blender (Onda_ de voz_grito.glb).
// UV: x = volta, y = do meio (0) à beira (1). COLOR.x = fase.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.72, 0.30);
uniform sampler2D tela : hint_screen_texture, filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float forca = 1.0;
uniform float relogio = 0.0;

void fragment() {
	float r = UV.y;
	float n = texture(ruido, vec2(UV.x * 3.0, r * 0.5 - relogio * 0.8 + COLOR.x)).r;
	float corda = sin(r * 60.0 - relogio * 42.0 + n * 5.0 + COLOR.x * 9.0);
	float a = smoothstep(0.15, 0.80, r) * smoothstep(1.0, 0.90, r) * forca;
	float raspa = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
	vec2 d = normalize(NORMAL.xy + vec2(0.001)) * (0.012 * corda + 0.020) * a;
	vec3 fundo = textureLod(tela, clamp(SCREEN_UV + d * vec2(1.0, -1.0), 0.002, 0.998), 0.0).rgb;
	float luz = (0.10 * raspa + 0.075 * pow(max(corda, 0.0), 6.0) * (0.3 + n) + 0.22 * smoothstep(0.86, 0.95, r) * smoothstep(1.0, 0.95, r)) * a;
	ALBEDO = fundo + cor * luz;
	ALPHA = smoothstep(0.0, 0.12, a);
}
