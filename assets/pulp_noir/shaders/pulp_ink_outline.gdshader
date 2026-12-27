shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;
// See survivor_silhouette.gdshader: outlines must not count as cover.
stencil_mode write, 1;

// Inverted-Hull Comic Ink Outline Shader (batch-safe, distance-compensated)
// Applied as material_overlay on key interactive 3D characters, enemies, turrets & props.

uniform vec4 outline_color : source_color = vec4(0.06, 0.07, 0.10, 1.0);
uniform float outline_width : hint_range(0.001, 0.04) = 0.008;
uniform float distance_scale : hint_range(0.0, 0.01) = 0.00035;

void vertex() {
	float cam_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float thickness = clamp(outline_width + cam_dist * distance_scale, outline_width, 0.018);
	VERTEX += normalize(NORMAL) * thickness;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
