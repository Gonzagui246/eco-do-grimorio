// Toon do Eco do Grimório: 2 faixas de luz suaves, borda iluminada (rim), cor por vértice pintada no Blender.
// wind > 0 faz a peça balançar (folhas). translucent clareia o lado de trás das folhas contra o sol.
shader_type spatial;
render_mode cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float vcol = 1.0;
uniform float band_soft = 0.06;
uniform float rim_strength = 0.3;
uniform float wind = 0.0;
uniform float translucent = 0.0;
uniform float hit_flash = 0.0;
uniform vec3 hit_color : source_color = vec3(1.0);

void vertex() {
	if (wind > 0.0) {
		vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float h = max(VERTEX.y, 0.0);
		float t = TIME;
		float s = sin(t * 1.4 + wp.x * 0.35 + wp.z * 0.27) + 0.45 * sin(t * 2.9 + VERTEX.x * 1.7 + wp.z);
		VERTEX.x += s * wind * h * 0.025;
		VERTEX.z += cos(t * 1.15 + wp.z * 0.31 + VERTEX.y) * wind * h * 0.018;
	}
}

void fragment() {
	// vcol 0 = cor lisa, 1 = cor x pintura, 2 = cor já embutida no vértice (Game.fundir guarda a raiz quadrada)
	vec3 vc = vcol > 1.5 ? COLOR.rgb * COLOR.rgb : mix(vec3(1.0), COLOR.rgb, vcol);
	ALBEDO = mix(albedo.rgb * vc, hit_color, hit_flash);
	EMISSION = emission_color * emission_energy + hit_color * hit_flash * 0.6;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float b1 = smoothstep(-0.02, -0.02 + band_soft, nl);
	float b2 = smoothstep(0.42, 0.42 + band_soft, nl);
	float lit = b1 * 0.78 + b2 * 0.22;
	float att = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		att = smoothstep(0.25, 0.75, att);
	}
	lit += translucent * (1.0 - b1) * 0.35;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * att;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * rim * rim_strength * b1 * att * ALBEDO;
}
