// 1st person gar: Mage-iin texture-iig hevend ni ashiglaad ARSNII ongiig tsaivar tsenher beelii bolgono
// source_color -> texture linear ongoor irne (f5bb95 arisnii ongo ~ 0.91,0.50,0.30), busgaa ter utgaar tohiruulsan
shader_type spatial;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec4 glove : source_color = vec4(0.80, 0.90, 1.0, 1.0);

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float s = (mx - mn) / max(mx, 0.001);
	bool skin = c.r > c.g && c.g > c.b && s > 0.2 && s < 0.8 && mx > 0.6 && (c.r - c.b) < 0.75;
	ALBEDO = skin ? glove.rgb * (0.8 + 0.2 * mx) : c;
	ROUGHNESS = skin ? 0.55 : 0.85;
}
