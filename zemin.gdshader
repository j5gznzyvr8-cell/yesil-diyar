// Ekrandaki zemin: hazır boyanmış parçayı gösterir, üstüne yalnızca hareketli olanları ekler
// (su parıltısı, kıyı köpüğü, çimende rüzgâr). Alfa: 0-0.5 suyun derinliği, 0.5-1 çimen.
shader_type canvas_item;

uniform int quality = 1;
uniform float day = 1.0;
varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float h12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h12(i), h12(i + vec2(1.0, 0.0)), u.x), mix(h12(i + vec2(0.0, 1.0)), h12(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec4 b = texture(TEXTURE, UV);
	vec3 c = b.rgb;
	float t = TIME;
	if (b.a < 0.455) {
		float e = 0.22 + b.a * 0.36;
		float w1 = 0.5;
		if (quality > 0) {
			float depth = 1.0 - smoothstep(0.22, 0.38, e);
			w1 = vn(wpos / 18.0 + vec2(t * 0.22, t * 0.1));
			float w2 = w1;
			if (quality == 2) {
				vec2 q = wpos / 11.0;
				float c1 = vn(q + vec2(t * 0.35, t * 0.2));
				float c2 = vn(q * 1.3 - vec2(t * 0.25, -t * 0.3) + 3.7);
				c += vec3(0.85, 1.0, 0.95) * pow(1.0 - abs(c1 - c2), 8.0) * 0.28 * (1.0 - smoothstep(0.08, 0.55, depth)) * (0.4 + day * 0.6);
				w2 = vn(wpos / 13.0 - vec2(t * 0.12, t * 0.25) + 9.0);
			}
			float wv = w1 + w2;
			c *= 0.93 + wv * 0.07;
			c += vec3(1.0, 0.95, 0.82) * smoothstep(1.5, 1.85, wv) * 0.3 * day * smoothstep(0.0, 0.1, depth);
			if (quality == 2) {
				c += vec3(step(0.986, h12(floor(wpos / 3.0) + floor(t * 2.0))) * 0.45 * day * (1.0 - step(0.36, e)));
			}
		}
		float band = smoothstep(0.33, 0.376, e) * (1.0 - smoothstep(0.376, 0.381, e));
		float lines = quality == 0 ? 0.6 : smoothstep(0.5, 0.95, sin(e * 240.0 - t * 2.2 + w1 * 5.0));
		c = mix(c, vec3(0.86, 0.95, 0.97), band * (0.25 + 0.6 * lines));
	} else if (quality > 0) {
		float ws = sin(dot(wpos, vec2(0.012, 0.008)) - t * 1.4 + sin(wpos.y * 0.011 + wpos.x * 0.004) * 1.5);
		c *= 1.0 + smoothstep(0.55, 1.0, ws) * 0.06 * day * max(b.a * 2.0 - 1.0, 0.0);
	}
	COLOR = vec4(c, 1.0);
}
