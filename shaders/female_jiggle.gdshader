shader_type spatial;
render_mode cull_disabled;
// Marks visible survivor pixels so survivor_silhouette.gdshader only draws behind cover.
stencil_mode write, 1;

#include "res://shaders/survivor_skin.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap;
uniform sampler2D metallic_tex : hint_default_black, filter_linear_mipmap;

// Driven by real 2nd-order spring-damper physics on CPU (Skeleton3D local space: +X front, +Y up, +Z right)
uniform vec3 chest_spring = vec3(0.0);
uniform vec3 hip_spring = vec3(0.0);
uniform vec3 hair_spring = vec3(0.0);
uniform float chest_asym = 0.0;
uniform float breath_phase = 0.0;

// pow() with a negative base is undefined in GLSL and hides the body on some drivers.
float gauss(float x) {
	return exp(-x * x);
}

void vertex() {
	vec3 p = VERTEX;

	// 1. Upper-chest soft-tissue zone (front +X, Y in ~0.68..0.77, centered Z)
	float chest_y = gauss((p.y - 0.728) / 0.042);
	float chest_x = smoothstep(0.012, 0.052, p.x);
	float chest_z = gauss(abs(p.z) / 0.095) * smoothstep(0.14, 0.08, abs(p.z));
	float chest_w = chest_y * chest_x * chest_z;

	// Subtle left/right natural phase asymmetry so motion feels organic, never rigid
	float side_sign = clamp(p.z * 18.0, -1.0, 1.0);
	vec3 chest_disp = chest_spring;
	chest_disp.y += side_sign * chest_asym * 0.0045;
	chest_disp.x += breath_phase * 0.0022;

	// 2. Lower-hip / glute soft-tissue zone (rear -X, Y in ~0.47..0.59, centered Z)
	float hip_y = gauss((p.y - 0.525) / 0.056);
	float hip_x = smoothstep(-0.005, -0.048, p.x);
	float hip_z = gauss(abs(p.z) / 0.115) * smoothstep(0.16, 0.09, abs(p.z));
	float hip_w = hip_y * hip_x * hip_z;

	// 3. Hair tips gentle secondary sway (Y in ~0.81..0.90 around head/neck)
	float hair_y = gauss((p.y - 0.855) / 0.045);
	float hair_r = smoothstep(0.035, 0.075, length(vec2(p.x, p.z))) * smoothstep(0.13, 0.08, length(vec2(p.x, p.z)));
	float hair_w = hair_y * hair_r;

	VERTEX += chest_disp * chest_w + hip_spring * hip_w + hair_spring * hair_w;
}

void fragment() {
	vec3 glow;
	ALBEDO = recolor_clothing(texture(albedo_tex, UV).rgb, UV, glow);
	EMISSION = glow + rim_light(NORMAL, VIEW);
	ROUGHNESS = texture(roughness_tex, UV).g;
	METALLIC = texture(metallic_tex, UV).b;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
