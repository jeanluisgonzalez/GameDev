shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform bool striking = false;

void fragment() {
	vec2 edge = min(UV, 1.0 - UV);
	float border = 1.0 - smoothstep(0.025, 0.068, min(edge.x, edge.y));
	float arrow = 1.0 - smoothstep(0.022, 0.055,
		abs(UV.y - (0.76 - 0.62 * abs(UV.x - 0.5))));
	arrow *= 1.0 - smoothstep(0.24, 0.30, abs(UV.x - 0.5));
	float mark = max(border, arrow);
	ALBEDO = striking ? vec3(1.0, 0.24, 0.05) : vec3(1.0, 0.58, 0.10);
	ALPHA = striking ? mix(0.60, 0.95, mark) : mix(0.18, 0.82, mark);
}
