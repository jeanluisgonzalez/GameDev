shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform vec4 energy_color : source_color = vec4(0.38, 0.90, 1.0, 1.0);
instance uniform float inner_ratio = 0.0;
instance uniform float blade_count = 2.0;
instance uniform float ribbon_count = 2.0;
instance uniform float intensity = 1.0;

void vertex() {
	VERTEX.xz *= inner_ratio / max(length(VERTEX.xz), 0.001) + (1.0 - inner_ratio);
}

void fragment() {
	float ring = floor(UV2.x + 0.5);
	if (ring >= ribbon_count) {
		discard;
	}
	float turn = fract(-UV.y * blade_count + ring * 0.28);
	float arc = smoothstep(0.02, 0.17, turn) * (1.0 - smoothstep(0.35, 0.73, turn));
	float sway = 0.17 * sin((UV.y * 3.0 + ring * 0.29) * 6.28318);
	float thread = 1.0 - smoothstep(0.04, 0.26, abs(UV.x - 0.5 - sway));
	float halo = 1.0 - smoothstep(0.20, 0.48, abs(UV.x - 0.5));
	ALBEDO = mix(energy_color.rgb, vec3(0.82, 0.96, 1.0), thread * 0.3);
	ALPHA = (thread * 0.19 + halo * 0.06) * arc * (1.0 - ring * 0.16) * intensity;
}
