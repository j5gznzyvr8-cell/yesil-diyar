// Güneşe göre yere düşen gölge: çizimin silüeti, yüksekliğiyle orantılı biçimde
// sv yönünde uzatılıp yere yatırılır. Tek malzeme tüm gölgeleri birlikte günceller.
shader_type canvas_item;

uniform vec2 sv = vec2(0.0, 0.32);
uniform float strength = 0.3;
uniform float amp = 0.0;

void vertex() {
	float h = max(-VERTEX.y, 0.0);
	float sway = 0.0;
	if (amp > 0.0) {
		vec2 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
		sway = sin(TIME * 1.3 + wp.x * 0.022 + wp.y * 0.009) * amp * max(h - 8.0, 0.0);
	}
	VERTEX = vec2(VERTEX.x + sway + h * sv.x, max(VERTEX.y, 0.0) + h * sv.y);
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	COLOR = vec4(0.02, 0.04, 0.10, smoothstep(0.05, 0.6, a) * strength * COLOR.a);
}
