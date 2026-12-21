shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform vec4 energy_color : source_color = vec4(0.38, 0.90, 1.0, 1.0);
instance uniform float gain = 1.0;
instance uniform bool is_trail = false;
instance uniform float trail_span = 1.0;

varying vec2 sword_plane;

void vertex() {
	sword_plane = VERTEX.xz + vec2(0.5);
}

void fragment() {
	if (is_trail) {
		if (UV.y >= trail_span) {
			discard;
		}
		float ribbon = 1.0 - smoothstep(0.12, 0.28, abs(UV.x - 0.69));
		float wisp = 1.0 - smoothstep(0.06, 0.18, abs(UV.x - 0.31));
		float tail = 1.0 - smoothstep(0.02, trail_span, UV.y);
		ALBEDO = energy_color.rgb;
		ALPHA = (0.26 * ribbon + 0.10 * wisp) * tail * gain;
	} else {
		float along = sword_plane.y;
		float envelope = smoothstep(0.09, 0.42, along) * (1.0 - smoothstep(0.53, 1.0, along));
		float curve = 0.35 * sin(along * 3.14159) - 0.18;
		float across = sword_plane.x * 2.0 - 1.0 - curve;
		float width = max(0.73 * envelope, 0.001);
		float taper = smoothstep(0.09, 0.27, along) * (1.0 - smoothstep(0.92, 1.0, along));
		float body = 1.0 - smoothstep(width * 0.60, width, abs(across));
		float edge = (1.0 - smoothstep(width * 0.05, width * 0.29, abs(across - width * 0.73))) * body;
		float aura = 1.0 - smoothstep(width, width + 0.18 * envelope + 0.001, abs(across));
		ALBEDO = mix(energy_color.rgb, vec3(0.94, 0.99, 1.0), edge * 0.92);
		ALPHA = clamp((body * 0.37 + edge * 0.46 + aura * 0.12) * taper * gain, 0.0, 0.96);
	}
}
