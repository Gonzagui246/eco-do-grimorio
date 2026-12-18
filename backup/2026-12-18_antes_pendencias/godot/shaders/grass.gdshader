// Grama instanciada: dupla face, luz "de cima" (fica macia), vento forte, encolhe com a distância (some sem estalo).
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(0.47, 0.77, 0.28, 1.0);
uniform vec4 tip_color : source_color = vec4(0.85, 0.95, 0.45, 1.0);
uniform float fade_start = 26.0;
uniform float fade_end = 36.0;
uniform float wind = 1.0;
uniform vec3 player_pos = vec3(0.0);

varying float hgt;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float d = distance(origin, CAMERA_POSITION_WORLD);
	float k = smoothstep(fade_end, fade_start, d);
	hgt = clamp(VERTEX.y / 0.8, 0.0, 1.0);
	VERTEX.y *= k;
	float t = TIME;
	float s = sin(t * 2.1 + wp.x * 0.45 + wp.z * 0.33) * 0.6 + sin(t * 3.7 + wp.x * 1.3) * 0.25;
	VERTEX.x += s * wind * hgt * hgt * 0.16;
	VERTEX.z += cos(t * 1.7 + wp.z * 0.4) * wind * hgt * hgt * 0.1;
	// o mago empurra a grama
	vec3 away = wp - player_pos;
	float pd = length(away.xz);
	float push = (1.0 - smoothstep(0.3, 1.2, pd)) * hgt;
	VERTEX.xz += normalize(away.xz + vec2(0.001)) * push * 0.35;
	VERTEX.y -= push * 0.15;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 c = mix(albedo.rgb, tip_color.rgb, hgt * hgt) * COLOR.rgb;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float att = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		att = mix(0.35, 1.0, smoothstep(0.25, 0.75, att));
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.55 + 0.45 * nl) * att;
}
