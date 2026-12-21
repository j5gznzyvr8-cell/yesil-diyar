// Yüksek grafik: hafif parlama (bloom), renk düzenleme, altın saat ışık huzmeleri, kenar karartma.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float night = 0.0;
uniform float warm = 0.0;
uniform float rays = 0.0;
uniform vec2 ray_dir = vec2(0.6, 0.8);
uniform float rain = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen_tex, uv).rgb;
	vec2 px = SCREEN_PIXEL_SIZE;
	// hafif parlama: 4 örnek (telefonda hızlı)
	vec3 b = max(texture(screen_tex, uv + vec2(10.0, 6.0) * px).rgb - vec3(0.62), vec3(0.0));
	b += max(texture(screen_tex, uv + vec2(-10.0, -6.0) * px).rgb - vec3(0.62), vec3(0.0));
	b += max(texture(screen_tex, uv + vec2(-6.0, 12.0) * px).rgb - vec3(0.62), vec3(0.0));
	b += max(texture(screen_tex, uv + vec2(6.0, -12.0) * px).rgb - vec3(0.62), vec3(0.0));
	c += b * (0.16 + night * 0.06);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 0.96 - rain * 0.25);
	c = (c - 0.5) * 0.97 + 0.5;
	c *= mix(vec3(1.0), vec3(1.04, 0.99, 0.92), warm);
	c = mix(c, c * vec3(0.9, 0.97, 1.1), night * 0.6);
	c += vec3(0.0, 0.01, 0.03) * (1.0 - l) - vec3(0.0, 0.004, 0.018) * l;
	if (rays > 0.01) {
		float k = dot(uv, ray_dir);
		float r = (sin(k * 40.0 + TIME * 0.15) * 0.5 + 0.5) * (sin(k * 17.0 - TIME * 0.1 + 1.3) * 0.5 + 0.5);
		r = pow(r, 3.0);
		c += vec3(1.0, 0.85, 0.55) * r * rays * 0.14 * (1.0 - smoothstep(0.0, 1.4, k));
	}
	vec2 q = (uv - 0.5) * vec2(1.0, 0.8);
	c *= clamp(1.0 - dot(q, q) * (0.6 + night * 0.5), 0.0, 1.0);
	COLOR = vec4(c, 1.0);
}
