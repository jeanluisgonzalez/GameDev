shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 slash_color : source_color = vec4(0.74, 0.87, 0.98, 1.0);
uniform float base_opacity : hint_range(0.0, 1.0) = 0.62;
uniform float edge_intensity : hint_range(0.0, 1.0) = 0.95;
uniform float trail_intensity : hint_range(0.0, 1.0) = 0.34;
uniform float arc_degrees = 140.0;
uniform float inner_radius = 0.52;
uniform float outer_radius = 1.24;
uniform float opacity = 1.0;

varying vec2 local_plane;

void vertex() {
	local_plane = VERTEX.xz;
}

void fragment() {
	float angle = atan(local_plane.x, local_plane.y);
	float along = abs(angle) / max(radians(arc_degrees) * 0.5, 0.001);
	float across = (length(local_plane) - inner_radius) / max(outer_radius - inner_radius, 0.001);
	if (along >= 1.0 || across <= 0.0 || across >= 1.0) {
		discard;
	}

	float tip = 1.0 - smoothstep(0.68, 1.0, along);
	float leading_edge = smoothstep(0.79, 0.96, across) * (1.0 - smoothstep(0.97, 1.0, across));
	float body = smoothstep(0.18 + 0.62 * along * along, 0.93, across) * 0.30;
	float bend = angle * angle;
	float wisps = pow(0.5 + 0.5 * cos((across + bend * 0.13) * 25.0), 6.0);
	float trail = wisps * smoothstep(0.05, 0.22, across) * (1.0 - smoothstep(0.69, 0.88, across));
	trail *= 0.45 + 0.55 * pow(abs(sin(angle * 8.0 + across * 3.0)), 2.0);

	ALBEDO = mix(slash_color.rgb, vec3(1.0), leading_edge * 0.65);
	ALPHA = clamp(body + leading_edge * edge_intensity + trail * trail_intensity, 0.0, 1.0)
		* tip * base_opacity * slash_color.a * opacity;
}
