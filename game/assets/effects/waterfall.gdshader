// Hurhreenii shader - stylized, UV-g dooshoo guilgej usnii urs haruulna
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, unshaded;

uniform vec4 deep_color : source_color = vec4(0.30, 0.62, 0.92, 1.0);
uniform vec4 light_color : source_color = vec4(0.62, 0.86, 1.0, 1.0);
uniform vec4 foam_color : source_color = vec4(0.96, 0.99, 1.0, 1.0);
uniform float speed = 1.4;
uniform float length_scale = 6.0; // UV.y-g heden davtah ve

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	float t = TIME * speed;
	vec2 uv = vec2(UV.x, UV.y * length_scale);
	// urt zuraas (streak) - us dooshoo ursaj baigaa meteer
	float streak = noise(vec2(uv.x * 16.0, uv.y * 1.2 - t * 2.2));
	float streak2 = noise(vec2(uv.x * 7.0 + 3.0, uv.y * 0.8 - t * 1.6));
	float foam = smoothstep(0.62, 0.82, streak) * 0.75 + smoothstep(0.7, 0.9, streak2) * 0.5;
	// deed tal ni (urs ehlej baigaa heseg) iluu tsagaan
	foam += smoothstep(0.12, 0.0, UV.y) * 0.8;
	vec3 base = mix(deep_color.rgb, light_color.rgb, streak2);
	vec3 col = mix(base, foam_color.rgb, clamp(foam, 0.0, 1.0));
	// hajuu tal bolon dood hesgiig ariluulah
	float side = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float bottom = 1.0 - smoothstep(0.7, 1.0, UV.y);
	ALBEDO = col;
	ALPHA = clamp(side * bottom * (0.82 + foam * 0.2), 0.0, 1.0);
}
