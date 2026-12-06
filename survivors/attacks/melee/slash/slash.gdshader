
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 slash_color : source_color = vec4(1.0, 0.75, 0.2, 1.0);
uniform float arc_degrees : hint_range(0.0, 360.0) = 140.0;
uniform float edge_softness : hint_range(0.01, 1.0) = 0.4;
uniform float emission_strength : hint_range(0.0, 5.0) = 0.5;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float inner_radius = 0.65;
uniform float outer_radius = 1.55;

varying vec3 local_position;

void vertex() {
    local_position = VERTEX;
}

void fragment() {
    float angle = atan(local_position.x, local_position.z);
    float half_arc = max(radians(arc_degrees) * 0.5, 0.001);

    float normalized_angle = abs(angle) / half_arc;

    if (normalized_angle > 1.0) {
        discard;
    }

    float arc_fade = 1.0 - smoothstep(
        1.0 - edge_softness,
        1.0,
        normalized_angle
    );

    float across = (length(local_position.xz) - inner_radius)
        / max(outer_radius - inner_radius, 0.001);
    float leading_edge = smoothstep(0.35, 0.9, across);
    vec3 tint = mix(slash_color.rgb * 0.65, vec3(0.88, 1.0, 0.97), leading_edge);
    ALBEDO = tint;
    EMISSION = tint * emission_strength * (0.35 + 0.65 * leading_edge);
    ALPHA = arc_fade * smoothstep(0.0, 0.38, across) * slash_color.a * opacity;
}
