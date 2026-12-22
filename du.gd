extends RefCounted
## Çizim yardımcıları. Şekiller önce koyu konturla, sonra dolguyla çizilir;
## böylece sadece siluetin dışı çizgili kalır.

const OUT := Color(0.11, 0.086, 0.149)


## Bu nesne ekranda (ya da hemen kenarında) mı? Uzaktakiler boşuna yeniden çizilmesin.
static func on_screen(ci: CanvasItem) -> bool:
	return ci.get_viewport_rect().grow(260.0).has_point(ci.get_global_transform_with_canvas().origin)


static func shade(col: Color, f: float) -> Color:
	if f < 0.0:
		return Color(col.r * (1.0 + f), col.g * (1.0 + f), col.b * (1.0 + f), col.a)
	return Color(col.r + (1.0 - col.r) * f, col.g + (1.0 - col.g) * f, col.b + (1.0 - col.b) * f, col.a)


## Tohumdan bağımsız, süs amaçlı sabit rastgele sayı (0..1)
static func hs(x: int, y: int, s: int) -> float:
	var v: int = (x * 374761393 + y * 668265263 + s * 1442695041) & 0xFFFFFFFF
	v = ((v ^ (v >> 13)) * 1274126177) & 0xFFFFFFFF
	v = v ^ (v >> 16)
	return float(v) / 4294967296.0


static func v2(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	var i := 0
	while i < a.size() - 1:
		p.append(Vector2(a[i], a[i + 1]))
		i += 2
	return p


static func ell(cx: float, cy: float, rx: float, ry: float, rot: float = 0.0, n: int = 18) -> PackedVector2Array:
	var p := PackedVector2Array()
	var cr := cos(rot)
	var sr := sin(rot)
	for i in n:
		var a := TAU * i / n
		var x := cos(a) * rx
		var y := sin(a) * ry
		p.append(Vector2(cx + x * cr - y * sr, cy + x * sr + y * cr))
	return p


static func rrect(x: float, y: float, w: float, hh: float, r: float) -> PackedVector2Array:
	r = minf(r, minf(w, hh) * 0.5)
	if r < 0.6:
		return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + hh), Vector2(x, y + hh)])
	var p := PackedVector2Array()
	var cs := [Vector2(x + w - r, y + r), Vector2(x + w - r, y + hh - r), Vector2(x + r, y + hh - r), Vector2(x + r, y + r)]
	var st := [-PI / 2.0, 0.0, PI / 2.0, PI]
	for k in 4:
		var c: Vector2 = cs[k]
		var s0: float = st[k]
		for j in 4:
			var a := s0 + (PI / 2.0) * j / 3.0
			p.append(c + Vector2(cos(a), sin(a)) * r)
	return p


static func quad(p0: Vector2, p1: Vector2, p2: Vector2, n: int = 6) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		p.append(p0 * (1.0 - t) * (1.0 - t) + p1 * 2.0 * (1.0 - t) * t + p2 * t * t)
	return p


static func pts(s: Array) -> PackedVector2Array:
	var k: String = s[0]
	if k == "r":
		return rrect(s[1], s[2], s[3], s[4], s[5])
	if k == "e":
		return ell(s[1], s[2], s[3], s[4], s[5])
	return s[1]


## Şekil listesi: ["r",x,y,w,h,r,renk] ["c",x,y,r,renk] ["e",x,y,rx,ry,dönüş,renk] ["p",noktalar,renk]
static func shapes(ci: CanvasItem, list: Array, ow: float = 2.4, oc: Color = OUT) -> void:
	for s in list:
		if s[0] == "c":
			ci.draw_circle(Vector2(s[1], s[2]), s[3] + ow * 0.5, oc)
		else:
			var p := pts(s)
			var q := p.duplicate()
			q.append(p[0])
			ci.draw_polyline(q, oc, ow, true)
	for s in list:
		if s[0] == "c":
			ci.draw_circle(Vector2(s[1], s[2]), s[3], s[4])
		else:
			ci.draw_colored_polygon(pts(s), s[s.size() - 1])


static func fc(ci: CanvasItem, x: float, y: float, r: float, col: Color) -> void:
	ci.draw_circle(Vector2(x, y), maxf(r, 0.1), col)


static func fe(ci: CanvasItem, x: float, y: float, rx: float, ry: float, col: Color, rot: float = 0.0) -> void:
	ci.draw_colored_polygon(ell(x, y, maxf(rx, 0.15), maxf(ry, 0.15), rot), col)


static func frr(ci: CanvasItem, x: float, y: float, w: float, hh: float, r: float, col: Color) -> void:
	if w <= 0.2 or hh <= 0.2:
		return
	ci.draw_colored_polygon(rrect(x, y, w, hh, r), col)


static func fp(ci: CanvasItem, a: Array, col: Color) -> void:
	ci.draw_colored_polygon(v2(a), col)


static func vgrad(ci: CanvasItem, x: float, y: float, w: float, hh: float, top: Color, bot: Color) -> void:
	ci.draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + hh), Vector2(x, y + hh)]),
		PackedColorArray([top, top, bot, bot]))


static func heart(cx: float, cy: float, s: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 30:
		var t := TAU * i / 30.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		p.append(Vector2(cx + x * s / 34.0, cy - y * s / 34.0))
	return p


static func tuft(ci: CanvasItem, x: float, y: float, s: float, dark: Color, light: Color) -> void:
	var b := Vector2(x, y)
	ci.draw_polyline(quad(b, Vector2(x - 1.5 * s, y - 3 * s), Vector2(x - 3.4 * s, y - 5.5 * s), 4), dark, 1.3, true)
	ci.draw_polyline(quad(b, Vector2(x + 0.4 * s, y - 4 * s), Vector2(x + 0.2 * s, y - 7 * s), 4), dark, 1.3, true)
	ci.draw_polyline(quad(b, Vector2(x + 1.8 * s, y - 3 * s), Vector2(x + 3.6 * s, y - 5 * s), 4), dark, 1.3, true)
	ci.draw_polyline(quad(Vector2(x + 0.2, y - 1), Vector2(x + 0.5 * s, y - 4 * s), Vector2(x + 0.3 * s, y - 6.2 * s), 4), light, 0.9, true)
