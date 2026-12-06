shader_type spatial;

void fragment() {
	vec2 grid = UV * 20.0;
	grid.x += 0.5 * mod(floor(grid.y), 2.0);
	vec2 tile = floor(grid);
	vec2 within = min(fract(grid), 1.0 - fract(grid));
	float stone = smoothstep(0.012, 0.04, min(within.x, within.y));
	float variation = fract(sin(dot(tile, vec2(127.1, 311.7))) * 43758.5453);
	ALBEDO = mix(vec3(0.092, 0.105, 0.13), vec3(0.145, 0.168, 0.19) + variation * 0.025, stone);
	ROUGHNESS = 0.95;
}
