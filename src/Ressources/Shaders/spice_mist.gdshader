shader_type canvas_item;

uniform vec4 thick_color : source_color = vec4(0.96, 0.46, 0.13, 1.0);
uniform vec4 thin_color : source_color = vec4(1.0, 0.74, 0.4, 1.0);
uniform vec4 mote_color : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float density : hint_range(0.0, 1.5) = 0.8;
uniform float world_scale = 0.0028;
uniform vec2 wind = vec2(22.0, -3.0);
uniform float ground_y = 608.0;
uniform float fog_height = 360.0;
uniform float edge_fade : hint_range(0.0, 0.5) = 0.08;
uniform float mote_amount : hint_range(0.0, 1.0) = 0.35;

varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	vec2 smooth_local = local * local * (3.0 - 2.0 * local);
	float bottom = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), smooth_local.x);
	float upper = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), smooth_local.x);
	return mix(bottom, upper, smooth_local.y);
}

float fbm(vec2 point) {
	float total = 0.0;
	float amplitude = 0.5;
	for (int octave = 0; octave < 6; octave++) {
		total += value_noise(point) * amplitude;
		point = point * 2.02 + vec2(3.1, 7.7);
		amplitude *= 0.5;
	}
	return total;
}

float fog_layer(vec2 point, float speed, float seed) {
	vec2 drifting_point = point * world_scale + TIME * wind * world_scale * speed + seed;
	vec2 warp = vec2(fbm(drifting_point + TIME * 0.02), fbm(drifting_point + vec2(5.2, 1.3) - TIME * 0.015));
	vec2 second_warp = vec2(fbm(drifting_point + warp * 1.8 + vec2(1.7, 9.2)), fbm(drifting_point + warp * 1.8 + vec2(8.3, 2.8)));
	return fbm(drifting_point + second_warp * 1.6);
}

void fragment() {
	float near_layer = fog_layer(world_position, 1.0, 0.0);
	float far_layer = fog_layer(world_position * 0.6, 0.45, 17.3);
	float cloud = mix(far_layer, near_layer, 0.6);

	float height_above_ground = (ground_y - world_position.y) / fog_height;
	float height_factor = 1.0 - smoothstep(0.0, 1.0, height_above_ground);
	height_factor = mix(height_factor, 1.0, smoothstep(0.0, -0.4, height_above_ground));

	float fog = smoothstep(0.25, 0.8, cloud) * height_factor * density;

	vec2 edge_distance = min(UV, 1.0 - UV);
	float border = smoothstep(0.0, edge_fade, edge_distance.x) * smoothstep(0.0, edge_fade, edge_distance.y);
	fog *= border;

	vec3 fog_color = mix(thin_color.rgb, thick_color.rgb, smoothstep(0.45, 0.9, cloud));
	fog_color += (hash(world_position + TIME) - 0.5) * 0.025;

	vec2 mote_point = world_position / 9.0 + vec2(TIME * 1.4, TIME * -0.35);
	vec2 mote_cell = floor(mote_point);
	float mote_seed = hash(mote_cell);
	float twinkle = 0.5 + 0.5 * sin(TIME * (1.5 + mote_seed * 3.0) + mote_seed * 50.0);
	float mote = step(1.0 - mote_amount * 0.025, mote_seed) * smoothstep(0.32, 0.0, length(fract(mote_point) - 0.5)) * twinkle * height_factor * border;

	vec3 color = mix(fog_color, mote_color.rgb, mote);
	COLOR = vec4(color, clamp(fog + mote * 0.7, 0.0, 0.92));
}
