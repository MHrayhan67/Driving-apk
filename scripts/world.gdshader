shader_type spatial;
render_mode unshaded;

// Very light shader with fake sunlight and headlights, so it also runs on weak GPUs.
uniform vec4 color : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform float night = 0.0;
uniform float lamps = 0.0;
uniform vec4 head = vec4(0.0, 0.0, 0.0, -1.0);

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	float sun = 0.6 + 0.45 * max(dot(normalize(world_normal), vec3(0.42, 0.85, 0.32)), 0.0);
	float light = sun * mix(1.0, 0.25, night);
	vec2 d = world_pos.xz - head.xy;
	float dist = length(d);
	float cone = smoothstep(0.8, 0.95, dot(d / max(dist, 0.01), head.zw)) * (1.0 - smoothstep(12.0, 36.0, dist));
	light += cone * lamps * night * 0.8;
	ALBEDO = color.rgb * mix(light, 1.0, glow);
}
