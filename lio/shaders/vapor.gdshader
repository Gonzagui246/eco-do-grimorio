// Vapor de panela ou tigela: fios que sobem e se desfazem, num cartão que olha para a câmera (gira só na vertical).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 cor : source_color = vec4(0.92, 0.80, 0.68, 1.0);
uniform float forca = 0.30;
uniform float semente = 0.0;
uniform sampler2D profundidade : hint_depth_texture, filter_nearest;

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
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(d, 0.0), vec4(c, 1.0));
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME + semente * 11.0;
	float beira = smoothstep(1.0, 0.45, abs(p.x));
	p.x += (fbm(vec2(p.y * 1.4 - t * 0.30, semente * 5.0)) - 0.5) * 1.5 * p.y;      // quanto mais alto, mais o ar leva
	float dobra = fbm(vec2(p.x * 1.6 + semente * 3.0, p.y * 1.3 - t * 0.36));
	float fio = fbm(vec2(p.x * 3.4 + dobra * 2.4 - semente, p.y * 1.9 - t * 0.55));
	float a = smoothstep(0.40, 0.78, fio * 0.72 + dobra * 0.36);
	a *= smoothstep(mix(0.50, 0.92, p.y), 0.0, abs(p.x));
	a *= beira * smoothstep(0.0, 0.10, p.y) * pow(max(1.0 - p.y, 0.0), 1.4);
	// some ao encostar em alguma coisa ou na lente
	float z = texture(profundidade, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	a *= smoothstep(0.0, 0.05, VERTEX.z - v.z / v.w) * smoothstep(0.15, 0.45, -VERTEX.z);
	ALBEDO = cor.rgb;
	ALPHA = a * forca;
}
