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

// Hair that trails behind the head. The model has no hair bones, so the strands
// are found by where they lie around the head joint (cm): behind the face and
// at the sides, away from the neck; the tips move most.
uniform vec3 head_pos = vec3(0.0, 1000.0, 0.0);
uniform mat3 head_inv = mat3(1.0);
uniform vec3 hair_sway = vec3(0.0);
uniform bool show_hair = false;          // paints the moving part red, to check it
varying float hair;

void vertex() {
	vec3 l = head_inv * (VERTEX - head_pos);
	float back = smoothstep(3.0, -5.0, l.z);
	float sides = smoothstep(6.0, 8.5, abs(l.x)) * smoothstep(8.0, 2.0, l.z);
	float tip = smoothstep(22.0, 0.0, l.y);
	float above_shoulders = smoothstep(-4.5, -1.0, l.y);
	float off_neck = smoothstep(5.5, 8.0, length(l.xz));
	float near_head = smoothstep(24.0, 18.0, length(l - vec3(0.0, 10.0, 0.0)));
	hair = max(back, sides) * tip * above_shoulders * off_neck * near_head;
	VERTEX += hair_sway * hair;
}

void fragment() {
	vec4 c = albedo;
	if (use_texture) {
		c *= texture(albedo_tex, UV);
	}
	ALBEDO = show_hair ? mix(c.rgb, vec3(1.0, 0.0, 0.0), hair) : c.rgb;
	ROUGHNESS = 1.0;
}

void light() {
	// DIFFUSE_LIGHT is multiplied by ALBEDO by the engine afterwards.
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(shadow_edge - shadow_soft, shadow_edge + shadow_soft, ndl) * ATTENUATION;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * rim_strength * lit;
	DIFFUSE_LIGHT += (mix(shadow_tint, vec3(1.0), lit) + rim) * LIGHT_COLOR / PI;
}
