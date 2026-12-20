shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 slash_color : source_color = vec4(0.83, 0.70, 0.48, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.96, 0.83, 1.0);
uniform float base_opacity : hint_range(0.0, 1.0) = 0.76;
uniform float edge_intensity : hint_range(0.0, 1.0) = 0.98;
uniform float trail_intensity : hint_range(0.0, 1.0) = 0.35;
uniform float spark_intensity : hint_range(0.0, 1.0) = 0.22;
uniform float arc_degrees = 140.0;
uniform float arc_segments = 8.0;
uniform float inner_radius = 0.52;
uniform float outer_radius = 1.24;
uniform float opacity = 1.0;
uniform float phase = 0.0;

varying vec2 local_plane;

void vertex() {
	local_plane = VERTEX.xz;
}

float ribbon(float distance_to_center, float width) {
	return 1.0 - smoothstep(width * 0.25, width, abs(distance_to_center));
}

void fragment() {
	float angle = atan(local_plane.x, local_plane.y);
	float sweep = angle / max(radians(arc_degrees) * 0.5, 0.001);
	float along = abs(sweep);
	// The collision arc uses straight chords between neighboring radial edges.
	float half_segment = radians(arc_degrees) * 0.5 / arc_segments;
	float chord_angle = (fract((sweep + 1.0) * 0.5 * arc_segments) * 2.0 - 1.0) * half_segment;
	float radius = length(local_plane) * cos(chord_angle) / cos(half_segment);
	float across = (radius - inner_radius) / max(outer_radius - inner_radius, 0.001);
	if (along >= 1.0 || across <= 0.0 || across >= 1.0) {
		discard;
	}

	// Express every layer in hit-arc coordinates so it scales with the attack.
	float width = max(1.0 - pow(along, 1.45), 0.001);
	float depth = (1.0 - across) / width;
	float tip = 1.0 - smoothstep(0.90, 1.0, along);
	float rim = smoothstep(0.0, 0.035, depth);
	float edge = ribbon(depth - 0.11, 0.10) * rim;
	float veil = rim * (1.0 - smoothstep(0.27, 1.0, depth));
	float wind = 0.78 + 0.22 * sin(sweep * 13.0 - depth * 8.0 - phase * 7.0);
	float inner = ribbon(depth - (0.36 + 0.09 * sin(sweep * 4.0 - phase * 4.0)), 0.10);
	float wake = ribbon(depth - (0.61 + 0.23 * phase + 0.07 * cos(sweep * 7.0)), 0.085);
	inner *= smoothstep(-0.95, -0.35, sweep);
	wake *= 1.0 - smoothstep(0.31, 0.94, sweep);

	// Sparse drifting flecks share the sheet's draw, depth and lifetime.
	vec2 cell_uv = vec2((sweep + 1.0) * 15.0 - phase * 2.0, (depth - phase * 0.26) * 8.0);
	vec2 cell = floor(cell_uv);
	float seed = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 fleck = (fract(cell_uv) - vec2(0.25 + seed * 0.5, 0.5)) * vec2(1.0, 2.7);
	float sparks = (1.0 - smoothstep(0.06, 0.21, length(fleck))) * step(0.78, seed);
	sparks *= smoothstep(0.25, 0.40, depth) * (1.0 - smoothstep(0.76, 0.98, depth));

	float light = clamp(edge + inner * 0.44 + sparks * 0.66, 0.0, 1.0);
	ALBEDO = mix(slash_color.rgb, edge_color.rgb, light);
	float density = 0.30 * veil * wind + edge * edge_intensity
		+ (inner * 0.68 + wake * (1.0 - phase) * 0.55) * trail_intensity
		+ sparks * spark_intensity * (1.0 - phase);
	ALPHA = clamp(density, 0.0, 1.0) * tip * base_opacity * slash_color.a * opacity
		* mix(1.0, 0.73, phase);
}
