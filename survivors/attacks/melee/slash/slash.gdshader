
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 slash_color : source_color = vec4(1.0, 0.75, 0.2, 1.0);
uniform float arc_degrees : hint_range(0.0, 360.0) = 140.0;
uniform float edge_softness : hint_range(0.01, 1.0) = 0.4;
uniform float emission_strength : hint_range(0.0, 5.0) = 0.5;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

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

    float edge = 1.0 - smoothstep(
        1.0 - edge_softness,
        1.0,
        normalized_angle
    );

    ALBEDO = slash_color.rgb;
    EMISSION = slash_color.rgb * emission_strength;
    ALPHA = edge * slash_color.a * opacity;
}
