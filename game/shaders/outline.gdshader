shader_type spatial;
render_mode cull_front, unshaded;

// Drawn contour: the mesh again, slightly inflated, back faces only.
uniform vec4 outline_color : source_color = vec4(0.10, 0.07, 0.10, 1.0);
uniform float width : hint_range(0.0, 0.05) = 0.006;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
