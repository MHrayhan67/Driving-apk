shader_type spatial;
render_mode unshaded;

// One light shader for the whole town: fake sun, headlights, haze and procedural textures.
uniform vec4 color : source_color = vec4(1.0);
uniform int style = 0; // 0 plain, 1 asphalt, 2 cobbles, 3 facade, 4 roof tiles, 5 azulejo facade, 6 grass, 7 sky
uniform float glow = 0.0;
uniform float night = 0.0;
uniform float lamps = 0.0;
uniform vec4 head = vec4(0.0, 0.0, 0.0, -1.0);

varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 c = color.rgb;
	float lit_window = 0.0;
	float dist_cam = distance(world_pos, CAMERA_POSITION_WORLD);
	if (style == 7) {
		vec3 dir = normalize(world_pos);
		float h = clamp(dir.y, 0.0, 1.0);
		vec3 day = mix(vec3(0.82, 0.89, 0.94), vec3(0.24, 0.52, 0.86), pow(h, 0.6));
		vec2 uv = dir.xz / (dir.y + 0.18) * 2.2;
		float cloud = smoothstep(0.55, 0.85, noise(uv) * 0.65 + noise(uv * 3.1) * 0.35) * smoothstep(0.02, 0.2, dir.y);
		day = mix(day, vec3(0.98), cloud * 0.85);
		vec3 dark = mix(vec3(0.07, 0.1, 0.2), vec3(0.01, 0.02, 0.07), h);
		dark += vec3(step(0.997, hash(floor(dir.xz / (dir.y + 0.3) * 190.0))) * h);
		ALBEDO = mix(day, dark, night);
	} else {
		if (style == 1) {
			c *= 0.88 + 0.18 * noise(world_pos.xz * 5.0) + 0.1 * noise(world_pos.xz * 0.35);
		} else if (style == 2) {
			// Portuguese calçada: small pale limestone cubes
			vec2 cell = world_pos.xz * 3.2;
			vec2 f = fract(cell);
			float joint = step(0.1, f.x) * step(0.1, f.y);
			c *= mix(0.68, 0.9 + 0.2 * hash(floor(cell)), mix(1.0, joint, clamp(1.0 - dist_cam / 45.0, 0.0, 1.0)));
		} else if ((style == 3 || style == 5) && abs(n.y) < 0.5) {
			float u = abs(n.x) > 0.5 ? world_pos.z : world_pos.x;
			vec2 g = vec2(u / 2.4, (world_pos.y - 0.2) / 2.9);
			vec2 f = fract(g);
			if (style == 5) {
				vec2 t = fract(vec2(u, world_pos.y) * 2.5) - 0.5;
				float motif = step(abs(t.x) + abs(t.y), 0.34);
				c = mix(c, vec3(0.93, 0.95, 0.97), motif * clamp(1.0 - dist_cam / 70.0, 0.25, 1.0));
			}
			float ground = step(world_pos.y, 3.0);
			float low = mix(0.28, 0.06, ground * step(0.66, hash(vec2(floor(g.x), 3.0))));
			float frame = step(0.24, f.x) * step(f.x, 0.76) * step(low - 0.06 * (1.0 - ground), f.y) * step(f.y, 0.82);
			float glass = step(0.3, f.x) * step(f.x, 0.7) * step(low + 0.02, f.y) * step(f.y, 0.76);
			c = mix(c, vec3(0.96, 0.95, 0.9), frame);
			vec3 pane = mix(vec3(0.13, 0.22, 0.3), vec3(0.45, 0.62, 0.75), f.y * 0.6);
			if (low < 0.1) pane = vec3(0.35, 0.18, 0.1);
			c = mix(c, pane, glass);
			c = mix(c, c * 0.55, step(abs(f.x - 0.5), 0.008) * glass);
			// stone plinth
			if (world_pos.y < 0.7) c = vec3(0.55, 0.52, 0.47) * (0.9 + 0.2 * noise(vec2(u, world_pos.y) * 3.0));
			lit_window = glass * step(0.62, hash(floor(g) + floor(world_pos.xz / 9.0))) * night;
			c = mix(c, vec3(1.0, 0.82, 0.45), lit_window);
		} else if (style == 4) {
			float u = abs(n.x) > abs(n.z) ? world_pos.z : world_pos.x;
			float row = fract(world_pos.y * 4.0);
			c *= 0.82 + 0.25 * row + 0.12 * step(0.5, fract(u * 3.0));
		} else if (style == 6) {
			c *= 0.82 + 0.25 * noise(world_pos.xz * 0.12) + 0.15 * noise(world_pos.xz * 2.5);
		}
		float sun = 0.62 + 0.45 * max(dot(n, vec3(0.42, 0.85, 0.32)), 0.0);
		float light = sun * mix(1.0, 0.27, night);
		vec2 d = world_pos.xz - head.xy;
		float dist = length(d);
		float cone = smoothstep(0.8, 0.95, dot(d / max(dist, 0.01), head.zw)) * (1.0 - smoothstep(12.0, 38.0, dist));
		light += cone * lamps * night * 0.85;
		vec3 shaded = c * mix(light, 1.0, max(glow, lit_window));
		float haze = clamp((dist_cam - 90.0) / 260.0, 0.0, 0.75);
		ALBEDO = mix(shaded, mix(vec3(0.8, 0.87, 0.93), vec3(0.05, 0.07, 0.15), night), haze);
	}
}
