shader_type spatial;
render_mode cull_disabled;
// Marks visible survivor pixels so survivor_silhouette.gdshader only draws behind cover.
stencil_mode write, 1;

#include "res://shaders/survivor_skin.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap;
uniform sampler2D metallic_tex : hint_default_black, filter_linear_mipmap;

void fragment() {
	vec3 glow;
	ALBEDO = recolor_clothing(texture(albedo_tex, UV).rgb, UV, glow);
	EMISSION = glow + rim_light(NORMAL, VIEW);
	ROUGHNESS = texture(roughness_tex, UV).g;
	METALLIC = texture(metallic_tex, UV).b;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
}
