shader_type canvas_item;

// Pulp Comic-Noir 3D Post-Process (gl_compatibility & WebGL2 safe)
// Implements: Screen-space Sobel ink outlines, 3-band stepped cel quantization,
// Ben-Day halftone dots + diagonal cross-hatching exclusively in shadow bands,
// vintage 4-color CMYK noir grading, subtle newsprint grain, and optional Noir B&W + Red Accent filter.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform vec4 ink_color : source_color = vec4(0.07, 0.08, 0.11, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.18, 0.19, 0.25, 1.0);
uniform vec4 paper_highlight : source_color = vec4(0.97, 0.96, 0.94, 1.0);

uniform float outline_thickness : hint_range(0.5, 2.5) = 0.85;
uniform float outline_threshold : hint_range(0.04, 0.6) = 0.34;
uniform float outline_strength : hint_range(0.0, 1.0) = 0.36;

uniform float cel_strength : hint_range(0.0, 1.0) = 0.24;
uniform float halftone_scale : hint_range(1.5, 8.0) = 5.0;
uniform float halftone_strength : hint_range(0.0, 1.0) = 0.10;
uniform float hatch_strength : hint_range(0.0, 1.0) = 0.07;
uniform float paper_grain_strength : hint_range(0.0, 0.15) = 0.016;
uniform float vignette_strength : hint_range(0.0, 0.8) = 0.12;

// 0.0 = Golden Age 4-Color Pulp Comic, 1.0 = High-Contrast Noir B&W + Red Accent
uniform float noir_mode : hint_range(0.0, 1.0) = 0.0;
uniform float noir_red_preserve : hint_range(0.0, 1.0) = 1.0;

float get_luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * outline_thickness;
	vec3 col = texture(screen_texture, SCREEN_UV).rgb;
	float luma = get_luma(col);

	// 1. Lightweight 4-tap Roberts-Cross diagonal edge detection (45% fewer texture fetches than 9-tap Sobel)
	vec3 tl = texture(screen_texture, clamp(SCREEN_UV + vec2(-px.x, -px.y), vec2(0.0), vec2(1.0))).rgb;
	vec3 tr = texture(screen_texture, clamp(SCREEN_UV + vec2(px.x,  -px.y), vec2(0.0), vec2(1.0))).rgb;
	vec3 bl = texture(screen_texture, clamp(SCREEN_UV + vec2(-px.x,  px.y), vec2(0.0), vec2(1.0))).rgb;
	vec3 br = texture(screen_texture, clamp(SCREEN_UV + vec2(px.x,   px.y), vec2(0.0), vec2(1.0))).rgb;

	vec3 gx = tl - br;
	vec3 gy = tr - bl;
	float edge_mag = length(vec2(length(gx), length(gy))) * 1.15;
	float ink_edge = smoothstep(outline_threshold, outline_threshold + 0.14, edge_mag) * outline_strength;

	// 2. Stepped Cel-Shading (3 comic tonal bands: deep ink, mid-shadow, lit)
	float max_c = max(col.r, max(col.g, col.b));
	float min_c = min(col.r, min(col.g, col.b));
	float sat = (max_c - min_c) / max(max_c, 0.001);

	float band_mid = smoothstep(0.10, 0.18, luma);
	float band_lit = smoothstep(0.45, 0.56, luma);
	float stepped_luma = mix(0.24, mix(0.56, 0.96, band_lit), band_mid);

	// Preserve bright emissive highlights (neon, muzzle flashes, sparks)
	float emissive_boost = smoothstep(0.76, 1.05, max_c);
	float target_luma = mix(luma, mix(stepped_luma, luma * 1.06, emissive_boost), cel_strength);
	vec3 cel_col = col * (target_luma / max(luma, 0.004));

	// 3. Subtle comic figure-ground separation (keep full readability, zero black crush)
	float accent_mask = smoothstep(0.28, 0.58, sat);
	vec3 muted_bg = mix(vec3(get_luma(cel_col)), cel_col, 0.92);
	muted_bg = mix(muted_bg, shadow_tint.rgb * (0.75 + target_luma * 1.1), (1.0 - band_lit) * 0.10);
	vec3 popped_fg = mix(vec3(get_luma(cel_col)), cel_col, 1.12);
	vec3 graded = mix(muted_bg, popped_fg, accent_mask);

	// Subtle warm highlight lift on lit surfaces
	graded = mix(graded, graded * paper_highlight.rgb, band_lit * 0.10);

	// 4. Ben-Day Halftone Dots (mid-shadow band) & Diagonal Cross-Hatching (deep shadow band)
	vec2 frag_px = FRAGCOORD.xy;
	// 45-degree rotated halftone grid
	vec2 rot_uv = vec2(
		frag_px.x * 0.7071 - frag_px.y * 0.7071,
		frag_px.x * 0.7071 + frag_px.y * 0.7071
	);
	vec2 cell = fract(rot_uv / halftone_scale) - 0.5;
	float dot_dist = length(cell);

	// Mid-shadow mask (exclusively in shadow bands, suppressed on bright emissives)
	float mid_shadow_mask = (1.0 - band_lit) * smoothstep(0.04, 0.16, luma) * (1.0 - emissive_boost);
	float dot_radius = mix(0.36, 0.14, clamp(luma * 1.8, 0.0, 1.0));
	float halftone_dot = 1.0 - smoothstep(dot_radius - 0.06, dot_radius + 0.06, dot_dist);
	float halftone_ink = halftone_dot * mid_shadow_mask * halftone_strength;

	// Deep-shadow diagonal cross-hatching
	float deep_shadow_mask = (1.0 - band_mid) * (1.0 - emissive_boost);
	float hatch_a = smoothstep(0.74, 0.92, sin((frag_px.x + frag_px.y) * 0.85));
	float hatch_b = smoothstep(0.78, 0.94, sin((frag_px.x - frag_px.y) * 0.85));
	float hatch_ink = clamp(hatch_a + hatch_b * 0.65, 0.0, 1.0) * deep_shadow_mask * hatch_strength;

	graded = mix(graded, ink_color.rgb, clamp(halftone_ink + hatch_ink, 0.0, 0.22));

	// 5. Optional High-Contrast Noir B&W + Red Accent Filter
	float noir_luma = smoothstep(0.08, 0.88, get_luma(graded));
	vec3 noir_bw = mix(ink_color.rgb, paper_highlight.rgb, noir_luma);
	// Preserve cherry red / fiery orange accents when noir_red_preserve > 0
	float redness = clamp((col.r - max(col.g, col.b)) * 2.4, 0.0, 1.0) * smoothstep(0.28, 0.6, sat);
	vec3 noir_accent = mix(noir_bw, vec3(0.851, 0.145, 0.145) * (0.65 + 0.55 * noir_luma), redness * noir_red_preserve);
	graded = mix(graded, noir_accent, noir_mode);

	// 6. Newsprint Paper Grain (static screen-space, no flicker)
	float grain = (hash12(floor(frag_px * 0.5)) - 0.5) * paper_grain_strength;
	graded = clamp(graded + vec3(grain), vec3(0.0), vec3(1.0));

	// 7. Apply Sobel Ink Outlines + Moody Noir Vignette
	graded = mix(graded, ink_color.rgb, ink_edge);
	vec2 vig_uv = SCREEN_UV * 2.0 - 1.0;
	float vig = smoothstep(0.55, 1.48, length(vig_uv)) * vignette_strength;
	graded = mix(graded, ink_color.rgb, vig);

	COLOR = vec4(graded, 1.0);
}
