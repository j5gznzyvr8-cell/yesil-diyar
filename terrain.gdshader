// Arazi gölgelendiricisi. Her parça için 8 pikselde bir hesaplanan yükseklik (R),
// nem (G) ve köy toprağı (B) verisinden; güneşe göre rölyef ışığı, çukurlarda gölge,
// sığ suda dip ve ışık dalgaları, kıyı köpüğü, rüzgârda dalgalanan çimen ve
// bulut gölgeleri üretir.
shader_type canvas_item;

#define DAT(p) texture(TEXTURE, ((p) / 8.0 + 2.5) / 37.0)

uniform int quality = 1;
uniform vec2 sun_dir = vec2(0.0, 1.0);
uniform float sun_h = 1.0;
uniform float day = 1.0;
uniform vec2 cloud_off = vec2(0.0, 0.0);
uniform float cloud_amt = 0.3;
uniform float wet = 0.0;
uniform vec3 sky = vec3(0.55, 0.75, 0.95);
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

vec3 grass_col(float v) {
	vec3 c = mix(vec3(0.76, 0.72, 0.42), vec3(0.64, 0.72, 0.36), smoothstep(0.22, 0.36, v));
	c = mix(c, vec3(0.45, 0.70, 0.31), smoothstep(0.36, 0.44, v));
	c = mix(c, vec3(0.33, 0.62, 0.25), smoothstep(0.44, 0.56, v));
	c = mix(c, vec3(0.23, 0.50, 0.21), smoothstep(0.56, 0.63, v));
	c = mix(c, vec3(0.15, 0.38, 0.17), smoothstep(0.63, 0.80, v));
	return c;
}

void fragment() {
	vec2 lp = UV * 256.0;
	vec3 d = DAT(lp).rgb;
	float e = d.r;
	float m = d.g;
	float dirt = d.b;
	vec2 wp = wpos;
	float t = TIME;
	float eR = DAT(lp + vec2(6.0, 0.0)).r;
	float eL = DAT(lp - vec2(6.0, 0.0)).r;
	float eD = DAT(lp + vec2(0.0, 6.0)).r;
	float eU = DAT(lp - vec2(0.0, 6.0)).r;
	float ex = eR - eL;
	float ey = eD - eU;
	float n1 = vn(wp / 5.0);
	float n2 = vn(wp / 21.0);
	float n3 = h12(floor(wp / 2.0));
	float macro = vn(wp / 95.0);
	float land = step(0.38, e);

	// ---- güneş ışığı (yükseklik eğiminden yüzey normali)
	float K = e < 0.38 ? 5.0 : (e > 0.78 ? 40.0 : (e > 0.66 ? 34.0 : 28.0));
	vec3 nrm = normalize(vec3(-ex * K, -ey * K, 1.0));
	vec3 L = normalize(vec3(-sun_dir * (1.2 - sun_h * 0.7), 0.45 + sun_h * 0.75));
	float sh = clamp(dot(nrm, L) / L.z, 0.5, 1.45);
	float lap = (eR + eL + eD + eU) * 0.25 - e;
	float ao = 1.0 - clamp(lap * K * 0.9, 0.0, 0.2) * land;

	// ---- su
	float depth = 1.0 - smoothstep(0.22, 0.38, e);
	vec3 bottom = vec3(0.70, 0.66, 0.46) * (0.88 + n1 * 0.12);
	vec3 wc = mix(bottom * vec3(0.62, 0.9, 0.88), vec3(0.08, 0.36, 0.56), smoothstep(0.0, 0.45, depth));
	wc = mix(wc, vec3(0.035, 0.16, 0.34), smoothstep(0.45, 1.0, depth));
	float wv = 1.0;
	if (quality > 0 && depth > 0.001) {
		float w1 = vn(wp / 18.0 + vec2(t * 0.22, t * 0.1));
		float w2 = w1;
		if (quality == 2) {
			vec2 q = wp / 11.0;
			float c1 = vn(q + vec2(t * 0.35, t * 0.2));
			float c2 = vn(q * 1.3 - vec2(t * 0.25, -t * 0.3) + 3.7);
			float caus = pow(1.0 - abs(c1 - c2), 8.0);
			wc += vec3(0.85, 1.0, 0.95) * caus * 0.3 * (1.0 - smoothstep(0.08, 0.55, depth)) * (0.4 + day * 0.6);
			w2 = vn(wp / 13.0 - vec2(t * 0.12, t * 0.25) + 9.0);
		}
		wv = w1 + w2;
		wc *= 0.93 + wv * 0.07;
		wc = mix(wc, sky, 0.2 * smoothstep(0.1, 0.8, depth));
		wc += vec3(1.0, 0.95, 0.82) * smoothstep(1.5, 1.85, wv) * 0.3 * day;
		if (quality == 2) {
			wc += vec3(step(0.986, h12(floor(wp / 3.0) + floor(t * 2.0))) * 0.45 * day * (1.0 - step(0.36, e)));
		}
	}
	float band = smoothstep(0.33, 0.376, e) * (1.0 - smoothstep(0.376, 0.381, e));
	float lines = quality == 0 ? 0.6 : smoothstep(0.5, 0.95, sin(e * 240.0 - t * 2.2 + n2 * 4.0));
	wc = mix(wc, vec3(0.86, 0.95, 0.97), band * (0.25 + 0.6 * lines));
	wc = mix(wc, vec3(0.97, 0.99, 1.0), smoothstep(0.372, 0.379, e) * 0.85);

	// ---- kum (suya yakın kısım ıslak ve koyu)
	vec3 sc = mix(vec3(0.70, 0.61, 0.42), vec3(0.93, 0.85, 0.64), smoothstep(0.381, 0.394, e));
	sc *= 0.95 + n1 * 0.07 + n3 * 0.03;
	if (quality == 2) {
		sc *= 1.0 + sin(wp.y * 0.32 + wp.x * 0.05 + vn(wp / 26.0) * 7.0) * 0.025;
	}

	// ---- kara: çimen, tepe, kaya, dağ, kar
	vec3 lc = grass_col(m + (macro - 0.5) * 0.09);
	float blades = h12(floor(vec2(wp.x / 1.5, wp.y / 3.5)));
	lc *= 0.9 + n1 * 0.1 + n2 * 0.07 + (blades - 0.5) * 0.08;
	lc = mix(lc, lc * vec3(1.09, 1.05, 0.84), smoothstep(0.55, 0.8, macro) * 0.55);
	if (quality > 0) {
		float ws = sin(dot(wp, vec2(0.012, 0.008)) - t * 1.4 + (quality == 2 ? vn(wp / 60.0) * 3.0 : macro * 3.0));
		lc *= 1.0 + smoothstep(0.55, 1.0, ws) * 0.06 * day * (1.0 - smoothstep(0.62, 0.68, e));
	}
	lc = mix(lc, vec3(0.60, 0.61, 0.43) * (0.92 + n1 * 0.12), smoothstep(0.64, 0.70, e));
	vec3 rock = vec3(0.56, 0.54, 0.50) * (0.86 + n1 * 0.12 + n2 * 0.08);
	rock *= 1.0 + sin(e * 240.0 + n2 * 3.0) * 0.045;
	lc = mix(lc, rock, smoothstep(0.71, 0.78, e));
	vec3 mt = vec3(0.47, 0.46, 0.52) * (0.86 + n1 * 0.14 + n3 * 0.05);
	mt *= 1.0 + sin(e * 320.0 + n1 * 2.0) * 0.04;
	lc = mix(lc, mt, smoothstep(0.778, 0.786, e));
	float snowk = smoothstep(0.86, 0.885, e);
	lc = mix(lc, vec3(0.95, 0.97, 1.0) * (0.97 + n1 * 0.04), snowk);

	lc = mix(vec3(dot(lc, vec3(0.299, 0.587, 0.114))), lc, 0.82) * 0.97;
	vec3 ground = mix(sc, lc, smoothstep(0.42, 0.448, e));
	vec3 c = mix(wc, ground, smoothstep(0.377, 0.383, e));

	// ---- köy toprağı ve yollar
	vec3 dc = mix(vec3(0.74, 0.65, 0.50), vec3(0.64, 0.56, 0.43), n2) * (0.93 + n3 * 0.08 + n1 * 0.04);
	float dk = smoothstep(0.3, 0.7, dirt);
	c = mix(c, dc, dk);
	c *= 1.0 - smoothstep(0.12, 0.32, dirt) * (1.0 - smoothstep(0.32, 0.6, dirt)) * 0.14;

	// ---- dağın güney yüzündeki uçurum
	float up1 = eU;
	float up2 = e > 0.5 ? DAT(lp - vec2(0.0, 13.0)).r : 0.0;
	float cliff = (1.0 - step(0.78, e)) * step(0.3, e) * max(step(0.78, up1), step(0.78, up2));
	vec3 cc = vec3(0.40, 0.38, 0.44) * (0.86 + 0.18 * h12(vec2(floor(wp.x / 3.0), 7.0)));
	cc *= mix(1.0, 0.78, step(0.78, up2) * (1.0 - step(0.78, up1)));
	c = mix(c, cc, cliff);
	sh = mix(sh, 1.0, cliff);
	float rim = step(0.78, e) * (1.0 - step(0.78, eD));
	sh *= 1.0 + rim * 0.18;

	// ---- ışığı uygula (su daha az etkilenir), karın gölgesi mavimsi
	float lit = mix(mix(1.0, sh, 0.35), sh, land) * ao;
	c *= lit;
	c += vec3(-0.02, 0.0, 0.05) * snowk * (1.0 - clamp(sh, 0.0, 1.0)) * 2.0;

	// ---- bulut gölgeleri ve ıslaklık
	if (quality > 0) {
		vec2 cq = wp / 380.0 + cloud_off;
		float cl = quality == 2 ? vn(cq) * 0.65 + vn(cq * 2.03 + 7.1) * 0.35 : vn(cq);
		float cs = smoothstep(0.66 - cloud_amt * 0.3, 0.84 - cloud_amt * 0.25, cl);
		c *= 1.0 - cs * 0.24 * day;
	}
	c *= 1.0 - wet * 0.16 * land;
	COLOR = vec4(c, 1.0);
}
