shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform vec4 energy_color : source_color = vec4(0.38, 0.90, 1.0, 1.0);
instance uniform float gain = 1.0;
instance uniform bool is_trail = false;

varying vec2 sword_plane;

void vertex() {
	sword_plane = VERTEX.xz + vec2(0.5);
}

void fragment() {
	if (is_trail) {
		float ribbon = 1.0 - smoothstep(0.12, 0.28, abs(UV.x - 0.69));
		float wisp = 1.0 - smoothstep(0.06, 0.18, abs(UV.x - 0.31));
		float tail = 1.0 - smoothstep(0.02, 1.0, UV.y);
		ALBEDO = energy_color.rgb;
		ALPHA = (0.26 * ribbon + 0.10 * wisp) * tail;
	} else {
		float across = abs(sword_plane.x * 2.0 - 1.0);
		float along = sword_plane.y;
		float width = 0.76 * (1.0 - smoothstep(0.53, 1.0, along));
		float cutting_blade = smoothstep(0.27, 0.37, along) * (1.0 - smoothstep(width * 0.60, max(width, 0.001), across));
		float guard = (1.0 - smoothstep(0.025, 0.09, abs(along - (0.29 + across * 0.045))))
			* (1.0 - smoothstep(0.72, 1.0, across));
		float hilt = smoothstep(0.06, 0.18, along) * (1.0 - smoothstep(0.25, 0.35, along))
			* (1.0 - smoothstep(0.07, 0.22, across));
		float core = cutting_blade * (1.0 - smoothstep(0.0, max(width * 0.60, 0.001), across));
		float aura = smoothstep(0.22, 0.42, along) * (1.0 - smoothstep(width * 0.75, max(width + 0.18, 0.19), across));
		aura *= 1.0 - smoothstep(0.88, 1.0, along);
		ALBEDO = mix(energy_color.rgb, vec3(0.94, 0.98, 1.0), core * 0.88);
		ALPHA = clamp((max(cutting_blade * 0.63, guard * 0.76) + hilt * 0.44 + aura * 0.18 + core * 0.25)
			* gain, 0.0, 0.96);
	}
}
