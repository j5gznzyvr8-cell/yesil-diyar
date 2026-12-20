// Büyük harita: eski bir parşömen gibi. Keşfedilmemiş yerler kâğıtla örtülü;
// sınır düzensiz, yanık mürekkep çizgili. Kâğıt dokusu ekrana sabit.
shader_type canvas_item;

uniform sampler2D fog_tex : filter_linear;
uniform float use_fog = 1.0;
uniform float size = 512.0;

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
	vec2 sp = FRAGCOORD.xy;
	float fib = vn(sp * 0.08) * 0.45 + vn(sp * 0.021) * 0.4 + vn(vec2(sp.x * 0.6, sp.y * 0.05)) * 0.15;
	vec3 parch = mix(vec3(0.78, 0.69, 0.53), vec3(0.91, 0.85, 0.71), fib);
	parch *= 0.97 + 0.03 * h12(floor(sp * 0.5));
	vec2 mp = UV * size;
	float f = texture(fog_tex, UV).r;
	float en = vn(mp * 0.25) * 0.55 + vn(mp * 0.9) * 0.3 + vn(mp * 2.7) * 0.15;
	float thr = 0.45 + (en - 0.5) * 0.5;
	float vis = smoothstep(thr - 0.03, thr + 0.03, f);
	vis = mix(1.0, vis, use_fog);
	vec3 c = texture(TEXTURE, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(l) * vec3(1.06, 0.98, 0.84), 0.2);
	c = mix(c, c * parch * 1.12, 0.3);
	float ink = smoothstep(0.0, 0.05, vis) * (1.0 - smoothstep(0.05, 0.45, vis));
	vec3 col = mix(parch, c, vis);
	col = mix(col, vec3(0.36, 0.25, 0.14), ink * 0.6 * use_fog);
	col *= mix(1.0, 0.9, (1.0 - vis) * smoothstep(0.3, 0.7, f) * use_fog);
	COLOR = vec4(col, 1.0);
}
