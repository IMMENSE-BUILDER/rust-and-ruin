// Recolors survivor clothing from a region mask baked by tools/bake_skin_masks.py.
uniform sampler2D skin_mask : hint_default_black, filter_linear_mipmap;
uniform vec3 vest_color : source_color = vec3(0.5);
uniform vec3 sleeves_color : source_color = vec3(0.5);
uniform vec3 pants_color : source_color = vec3(0.5);
uniform vec3 pack_color : source_color = vec3(0.5);
uniform vec3 accent_color : source_color = vec3(0.5);
uniform float accent_glow = 0.0;
// Average clothing luminance of the source texture, so folds and seams survive the recolor.
uniform float reference_luminance = 0.1;
uniform vec3 rim_color : source_color = vec3(0.75, 0.88, 1.0);
uniform float rim_strength = 0.6;

vec3 recolor_clothing(vec3 albedo, vec2 uv, out vec3 glow) {
	vec3 m = texture(skin_mask, uv).rgb;
	float pack = min(m.r, m.g);
	float accent = min(m.g, m.b);
	float vest = m.r - pack;
	float sleeves = m.g - max(pack, accent);
	float pants = m.b - accent;
	vec3 tint = vest * vest_color + sleeves * sleeves_color + pants * pants_color + pack * pack_color + accent * accent_color;
	float weight = clamp(vest + sleeves + pants + pack + accent, 0.0, 1.0);
	float lum = dot(albedo, vec3(0.2126, 0.7152, 0.0722));
	float shade = mix(1.0, clamp(lum / reference_luminance, 0.25, 1.5), 0.65);
	glow = accent_color * accent * accent_glow;
	return mix(albedo, tint * shade, weight);
}

vec3 rim_light(vec3 normal, vec3 view) {
	float edge = 1.0 - clamp(dot(normalize(normal), normalize(view)), 0.0, 1.0);
	return rim_color * edge * edge * rim_strength;
}
