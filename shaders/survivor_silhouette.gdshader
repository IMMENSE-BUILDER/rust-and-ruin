shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, depth_test_inverted, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;

uniform vec4 silhouette_color : source_color = vec4(0.45, 0.85, 1.0, 0.55);

void fragment() {
	ALBEDO = silhouette_color.rgb;
	ALPHA = silhouette_color.a;
}
