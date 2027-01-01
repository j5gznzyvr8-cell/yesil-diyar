// Su olmayan zemin parçaları: hazır doku + çimende hafif rüzgâr. En ucuz zemin.
shader_type canvas_item;

uniform int quality = 1;
uniform float day = 1.0;
varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 b = texture(TEXTURE, UV);
	float k = 1.0;
	if (quality > 0) {
		float ws = sin(dot(wpos, vec2(0.012, 0.008)) - TIME * 1.4 + sin(wpos.y * 0.011 + wpos.x * 0.004) * 1.5);
		k += smoothstep(0.55, 1.0, ws) * 0.06 * day * max(b.a * 2.0 - 1.0, 0.0);
	}
	COLOR = vec4(b.rgb * k, 1.0);
}
