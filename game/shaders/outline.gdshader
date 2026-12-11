shader_type spatial;
render_mode cull_front, unshaded;

// Drawn contour: the mesh again, pushed outwards on screen, back faces only.
uniform vec4 outline_color : source_color = vec4(0.16, 0.09, 0.10, 1.0);
uniform float width : hint_range(0.0, 0.02) = 0.004;   // fraction of the view height

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 n = mat3(PROJECTION_MATRIX) * (MODELVIEW_NORMAL_MATRIX * NORMAL);
	if (length(n.xy) > 0.0001) {
		clip.xy += normalize(n.xy) * width * 2.0 * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
