// Orta grafik: ekran kopyası gerektirmeyen ucuz kenar karartma.
shader_type canvas_item;
render_mode blend_mul;

uniform float night = 0.0;

void fragment() {
	vec2 q = (UV - 0.5) * vec2(1.0, 0.8);
	float v = clamp(1.0 - dot(q, q) * (0.55 + night * 0.5), 0.0, 1.0);
	COLOR = vec4(v, v, v, 1.0);
}
