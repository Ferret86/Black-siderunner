shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;

// Anime look: flat colour with one hard shadow step and a soft rim light.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform bool use_texture = false;
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec3 shadow_tint : source_color = vec3(0.62, 0.52, 0.66);
uniform float shadow_edge : hint_range(-1.0, 1.0) = 0.05;
uniform float shadow_soft : hint_range(0.001, 0.5) = 0.03;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	vec4 c = albedo;
	if (use_texture) {
		c *= texture(albedo_tex, UV);
	}
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
}

void light() {
	// DIFFUSE_LIGHT is multiplied by ALBEDO by the engine afterwards.
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(shadow_edge - shadow_soft, shadow_edge + shadow_soft, ndl) * ATTENUATION;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * rim_strength * lit;
	DIFFUSE_LIGHT += (mix(shadow_tint, vec3(1.0), lit) + rim) * LIGHT_COLOR / PI;
}
