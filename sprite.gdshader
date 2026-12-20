// Atlas çizimleri (ön-çarpımlı alfa). amp > 0 ise rüzgârda hafifçe sallanır.
shader_type canvas_item;
render_mode blend_premul_alpha;

uniform float amp = 0.0;

void vertex() {
	if (amp > 0.0) {
		vec2 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
		float h = max(-VERTEX.y - 8.0, 0.0);
		VERTEX.x += sin(TIME * 1.3 + wp.x * 0.022 + wp.y * 0.009) * amp * h
			+ sin(TIME * 3.1 + wp.x * 0.05) * amp * 0.18 * h;
	}
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(t.rgb * COLOR.rgb * COLOR.a, t.a * COLOR.a);
}
