shader_type canvas_item;
// FSR-style spatial upscaling pass for 2D (prototype).
// kernel: 0 = bilinear sample, 1 = Lanczos-2 bicubic with anti-ring clamp,
//         2 = kernel 1 + adaptive (RCAS-like) sharpening, 3 = nearest.
// use_screen_texture=true reads the main viewport screen texture (screen
// pass over a ColorRect); false reads TEXTURE (a TextureRect showing a
// low-resolution SubViewport) — the true upscale path.
// source_px is the low-resolution source size in pixels.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D source_texture : filter_linear_mipmap;
uniform bool use_screen_texture = true;
uniform vec2 source_px = vec2(1280.0, 720.0);
uniform float source_scale : hint_range(0.1, 1.0) = 1.0;
uniform float sharpen : hint_range(0.0, 1.0) = 0.35;
uniform int kernel = 2;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 fetch_uv(vec2 uv) {
	if (use_screen_texture) {
		return texture(screen_texture, uv).rgb;
	}
	return texture(source_texture, uv).rgb;
}

float lanczos2(float x) {
	x = abs(x);
	if (x < 0.001) {
		return 1.0;
	}
	if (x >= 2.0) {
		return 0.0;
	}
	float px = 3.14159265 * x;
	return (sin(px) / px) * (sin(px * 0.5) / (px * 0.5));
}

float tap_weight(float frac, int idx) {
	if (idx == -1) {
		return lanczos2(frac + 1.0);
	}
	if (idx == 0) {
		return lanczos2(frac);
	}
	if (idx == 1) {
		return lanczos2(1.0 - frac);
	}
	return lanczos2(2.0 - frac);
}

vec3 fetch_px(vec2 px) {
	return fetch_uv((px + 0.5) / source_px);
}

vec3 bicubic_clamped(vec2 uv) {
	vec2 src = uv * source_px - 0.5;
	vec2 base = floor(src);
	vec2 frac = src - base;
	vec3 sum = vec3(0.0);
	float wsum = 0.0;
	for (int j = -1; j <= 2; j++) {
		float wy = tap_weight(frac.y, j);
		for (int i = -1; i <= 2; i++) {
			float w = tap_weight(frac.x, i) * wy;
			sum += fetch_px(base + vec2(float(i), float(j))) * w;
			wsum += w;
		}
	}
	vec3 col = sum / max(wsum, 0.0001);
	// Anti-ringing clamp to the four nearest source pixels.
	vec3 c00 = fetch_px(base);
	vec3 c10 = fetch_px(base + vec2(1.0, 0.0));
	vec3 c01 = fetch_px(base + vec2(0.0, 1.0));
	vec3 c11 = fetch_px(base + vec2(1.0, 1.0));
	vec3 lo = min(min(c00, c10), min(c01, c11));
	vec3 hi = max(max(c00, c10), max(c01, c11));
	return clamp(col, lo, hi);
}

vec3 nearest_sample(vec2 uv) {
	vec2 px = floor(uv * source_px);
	return fetch_px(px);
}

void fragment() {
	vec2 uv = UV;
	vec3 col;
	if (kernel == 3) {
		col = nearest_sample(uv);
	} else if (kernel == 1 || kernel == 2) {
		col = bicubic_clamped(uv);
	} else {
		col = fetch_uv(uv);
	}
	if (kernel == 2 && sharpen > 0.001) {
		vec2 step_px = 1.0 / source_px;
		vec3 avg = (fetch_uv(uv + vec2(step_px.x, 0.0))
			+ fetch_uv(uv - vec2(step_px.x, 0.0))
			+ fetch_uv(uv + vec2(0.0, step_px.y))
			+ fetch_uv(uv - vec2(0.0, step_px.y))) * 0.25;
		float adapt = clamp(abs(luma(col) - luma(avg)) * 4.0, 0.0, 1.0);
		col += (col - avg) * sharpen * mix(0.35, 1.0, adapt);
	}
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
