extends RefCounted
## Statik çizimler. Oyun açılırken hepsi bir kez büyük bir dokuya (atlas) basılır;
## oyun sırasında her nesne tek bir doku parçası olarak çizilir. Işık sol üstten gelir.
## Her çizimde (0,0) nesnenin yere bastığı noktadır.

const DU = preload("res://scripts/du.gd")
const LIGHT := Vector2(-0.55, -0.83)

const TREE_PAL := [
	["173d1c", "2a6a2c", "4c983b", "a6d873"],
	["24511a", "3f7f28", "68ab3c", "c2e67e"],
	["163f2f", "275f45", "468c62", "9dd4a8"],
	["6b2510", "a84a1c", "dc8530", "ffd27c"],
	["7f325c", "bb5d8e", "e89bc0", "fff0f7"],
]


## [tür, varyant, sınırlar (1x)]
static func list() -> Array:
	var L: Array = []
	for v in 5:
		L.append(["tree", v, Rect2(-38, -100, 76, 108)])
	for v in 2:
		L.append(["pine", v, Rect2(-28, -104, 56, 112)])
	for v in 3:
		L.append(["rock", v, Rect2(-23, -30, 46, 36)])
	for v in 2:
		L.append(["bush", v, Rect2(-24, -33, 48, 38)])
	for v in 2:
		L.append(["cactus", v, Rect2(-20, -48, 40, 53)])
	L.append(["palm", 0, Rect2(-40, -80, 92, 88)])
	L.append(["stump", 0, Rect2(-15, -18, 30, 23)])
	L.append(["chest", 0, Rect2(-18, -30, 36, 34)])
	for i in 4:
		L.append(["house", i, Rect2(-20, -168, 180, 176)])
	for v in 3:
		L.append(["phouse", v + 1, Rect2(-24, -192, 144, 200)])
	L.append(["mill", 0, Rect2(-32, -120, 64, 126)])
	L.append(["blades", 0, Rect2(-66, -66, 132, 132)])
	L.append(["well", 0, Rect2(-32, -72, 64, 78)])
	L.append(["lamp", 0, Rect2(-11, -64, 22, 69)])
	L.append(["barrel", 0, Rect2(-12, -26, 24, 30)])
	L.append(["crate", 0, Rect2(-13, -23, 26, 27)])
	L.append(["stall", 0, Rect2(-44, -72, 88, 77)])
	for v in 4:
		L.append(["tuft", v, Rect2(-15, -15, 30, 18)])
	for v in 2:
		L.append(["tall", v, Rect2(-20, -26, 40, 29)])
	L.append(["mush", 0, Rect2(-7, -11, 14, 14)])
	for v in 2:
		L.append(["pebble", v, Rect2(-6, -6, 12, 10)])
	L.append(["ripple", 0, Rect2(-10, -4, 20, 8)])
	L.append(["shell", 0, Rect2(-5, -5, 10, 9)])
	for v in 2:
		L.append(["mrock", v, Rect2(-11, -11, 22, 16)])
	L.append(["drift", 0, Rect2(-10, -5, 20, 10)])
	for v in 2:
		L.append(["lily", v, Rect2(-9, -8, 18, 15)])
	L.append(["reeds", 0, Rect2(-8, -24, 20, 27)])
	for v in 5:
		L.append(["flower", v, Rect2(-4, -9, 8, 12)])
	L.append(["dirtspot", 0, Rect2(-4, -3, 8, 6)])
	return L


static func draw_named(ci: CanvasItem, base: Transform2D, kind: String, v: int) -> void:
	match kind:
		"tree": tree(ci, v)
		"pine": pine(ci, v)
		"rock": rock(ci, v)
		"bush": bush(ci, v)
		"cactus": cactus(ci, v)
		"palm": palm(ci)
		"stump": stump(ci)
		"chest": chest(ci)
		"house": house(ci, base, v)
		"phouse": phouse(ci, base, v)
		"mill": mill(ci)
		"blades": blades(ci, base)
		"well": well(ci)
		"lamp": lamp(ci)
		"barrel": barrel(ci)
		"crate": crate(ci)
		"stall": stall(ci)
		"tuft": tuft(ci, v)
		"tall": tall(ci, v)
		"mush": mush(ci)
		"pebble": pebble(ci, v)
		"ripple": ripple(ci)
		"shell": shell(ci)
		"mrock": mrock(ci, v)
		"drift": drift(ci)
		"lily": lily(ci, v)
		"reeds": reeds(ci)
		"flower": flower(ci, v)
		"dirtspot": DU.fe(ci, 0, 0, 3.2, 2.0, Color(0.36, 0.25, 0.15, 0.32))


# ------------------------------------------------------------ yardımcılar
## Yaprak kümesi: elipsin içinde dağılmış, ışığa göre gölgelenmiş yuvarlaklar
static func foliage(ci: CanvasItem, c: Vector2, R: Vector2, n: int, sd: int, rmin: float, rmax: float, pal: Array) -> void:
	var dk := Color(pal[0])
	var md := Color(pal[1])
	var lt := Color(pal[2])
	var hl := Color(pal[3])
	var cl: Array = []
	for i in n:
		var a := DU.hs(i, sd, 1) * TAU
		var rr := sqrt(DU.hs(i, sd, 2)) * 0.84
		var o := Vector2(cos(a) * rr, sin(a) * rr)
		var r := lerpf(rmax, rmin, rr) * (0.85 + DU.hs(i, sd, 3) * 0.3)
		cl.append([c + Vector2(o.x * R.x, o.y * R.y), r, o])
	cl.sort_custom(func(p, q): return p[0].y < q[0].y)
	# yumuşak koyu siluet (kenar çizgisi yerine)
	for k in cl:
		ci.draw_circle(k[0], k[1] + 1.6, dk.darkened(0.45))
	for k in cl:
		var p: Vector2 = k[0]
		var r: float = k[1]
		var o: Vector2 = k[2]
		var s := clampf(0.5 + 0.62 * o.dot(LIGHT) - maxf(0.0, o.y - 0.3) * 0.35, 0.0, 1.0)
		var col := dk.lerp(md, minf(1.0, s * 1.6)) if s < 0.62 else md.lerp(lt, (s - 0.62) / 0.38)
		ci.draw_circle(p, r, col)
		ci.draw_circle(p + Vector2(-0.26, -0.3) * r, r * 0.62, col.lerp(lt, 0.35 + s * 0.3))
		if s > 0.55:
			ci.draw_circle(p + Vector2(-0.38, -0.44) * r, r * 0.3, col.lerp(hl, 0.55))
	# yaprak benekleri
	for i in n:
		var a := DU.hs(i, sd, 7) * TAU
		var rr := sqrt(DU.hs(i, sd, 8))
		var o := Vector2(cos(a), sin(a)) * rr
		var p := c + Vector2(o.x * R.x, o.y * R.y) * 0.9
		var lit := o.dot(LIGHT) > 0.05
		var col := hl if lit else dk.darkened(0.2)
		col.a = 0.55 if lit else 0.4
		DU.fe(ci, p.x, p.y, 1.6, 1.0, col, DU.hs(i, sd, 9) * PI)


static func outline_poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	var q := pts.duplicate()
	q.append(pts[0])
	ci.draw_polyline(q, col, w, true)


static func gpoly(ci: CanvasItem, pts: PackedVector2Array, c0: Color, c1: Color, y0: float, y1: float) -> void:
	var cols := PackedColorArray()
	for p in pts:
		cols.append(c0.lerp(c1, clampf((p.y - y0) / (y1 - y0), 0.0, 1.0)))
	ci.draw_polygon(pts, cols)


static func hpoly(ci: CanvasItem, pts: PackedVector2Array, c0: Color, c1: Color, x0: float, x1: float) -> void:
	var cols := PackedColorArray()
	for p in pts:
		cols.append(c0.lerp(c1, clampf((p.x - x0) / (x1 - x0), 0.0, 1.0)))
	ci.draw_polygon(pts, cols)


# ------------------------------------------------------------ doğa
static func tree(ci: CanvasItem, v: int) -> void:
	var p: Array = TREE_PAL[v]
	var bark := Color("6a4529")
	var barkL := Color("9a6c44")
	var barkD := Color("3b2414")
	var trunk := DU.v2([-9, 2, -5, -3, -3.8, -42, 3.8, -42, 5, -3, 10, 2, 4, 1, 0, 3, -4, 1])
	outline_poly(ci, trunk, barkD, 2.0)
	hpoly(ci, trunk, barkL, barkD, -6.0, 6.0)
	for i in 6:
		var x := -3.0 + i * 1.25
		ci.draw_line(Vector2(x, -4 - DU.hs(i, v, 30) * 6), Vector2(x * 0.92, -22 - DU.hs(i, v, 31) * 16), Color(barkD, 0.45), 0.8, true)
	# dallar
	ci.draw_line(Vector2(-1, -30), Vector2(-16, -52), barkD, 3.6, true)
	ci.draw_line(Vector2(-1, -30), Vector2(-16, -52), bark, 2.2, true)
	ci.draw_line(Vector2(1, -33), Vector2(15, -56), barkD, 3.2, true)
	ci.draw_line(Vector2(1, -33), Vector2(15, -56), bark, 1.9, true)
	ci.draw_line(Vector2(0, -38), Vector2(2, -66), barkD, 3.0, true)
	ci.draw_line(Vector2(0, -38), Vector2(2, -66), bark, 1.8, true)
	foliage(ci, Vector2(0, -62), Vector2(31, 28), 58, 40 + v, 5.5, 11.0, p)
	if v == 1:
		for q in [[-12, -52], [9, -58], [2, -70], [-5, -44], [15, -46], [-17, -64], [6, -48]]:
			DU.fc(ci, q[0], q[1] + 1, 3.2, Color("6a1414"))
			DU.fc(ci, q[0], q[1], 3.0, Color("d42a2a"))
			DU.fc(ci, q[0] - 0.9, q[1] - 1.0, 1.0, Color("ffc0b0"))
	if v == 4:
		for i in 34:
			var a := DU.hs(i, 9, 52) * TAU
			var r := sqrt(DU.hs(i, 9, 53))
			var bp := Vector2(cos(a) * r * 28.0, -62.0 + sin(a) * r * 24.0)
			DU.fc(ci, bp.x, bp.y, 1.7, Color("fff4fa"))
			DU.fc(ci, bp.x, bp.y, 0.7, Color("ffd36b"))
	if v == 3:
		for i in 7:
			DU.fe(ci, -18 + DU.hs(i, 3, 60) * 36, -2 + DU.hs(i, 3, 61) * 5, 2.6, 1.2, Color("e0862e"), DU.hs(i, 3, 62) * PI)


static func pine(ci: CanvasItem, v: int) -> void:
	var barkD := Color("3b2414")
	var tr := DU.v2([-4, 2, -3, -18, 3, -18, 4, 2])
	outline_poly(ci, tr, barkD, 2.0)
	hpoly(ci, tr, Color("8a5c36"), Color("4a2e1a"), -3.0, 3.0)
	var D := Color("0f2c1d")
	var M := Color("2a6844")
	var Lc := Color("4f9a62")
	var H := Color("9ccf98")
	for i in 5:
		var yb := -12.0 - i * 16.0
		var w := 25.0 - i * 4.6
		var ht := 30.0 - i * 2.2
		var top := Vector2(0, yb - ht)
		var pts := PackedVector2Array([top])
		var n := 9
		for k in n + 1:
			var f := float(k) / n
			var x := lerpf(w, -w, f)
			var droop := (1.0 - absf(f - 0.5) * 2.0) * -2.0
			var y := yb + droop + (3.5 if k % 2 == 0 else 0.0)
			pts.append(Vector2(x, y))
		outline_poly(ci, pts, D, 2.4)
		hpoly(ci, pts, Lc, D, -w, w)
		# ışık alan sol yamaç
		var lp := PackedVector2Array([top, Vector2(-w * 0.82, yb + 1), Vector2(-w * 0.35, yb + 2), Vector2(-1, yb - ht * 0.35)])
		ci.draw_colored_polygon(lp, Color(H, 0.22))
		ci.draw_colored_polygon(PackedVector2Array([top, Vector2(w * 0.95, yb + 2), Vector2(w * 0.3, yb + 2)]), Color(0, 0, 0, 0.16))
		# iğne dokusu
		for k in 10:
			var f := DU.hs(k, i, 80 + v)
			var g := DU.hs(k, i, 81)
			var px := lerpf(-w * 0.8, w * 0.8, f) * (0.4 + g * 0.6)
			var py := lerpf(yb - ht * 0.6, yb, g)
			var c := H if px < 0.0 else M
			c.a = 0.5
			ci.draw_line(Vector2(px, py), Vector2(px + (2.2 if px < 0 else -2.2), py + 2.8), c, 1.0, true)
		if v == 1:
			var sn := PackedVector2Array([top, Vector2(w * 0.5, yb - ht * 0.45), Vector2(w * 0.2, yb - ht * 0.38), Vector2(0, yb - ht * 0.5), Vector2(-w * 0.25, yb - ht * 0.36), Vector2(-w * 0.55, yb - ht * 0.42)])
			ci.draw_colored_polygon(sn, Color("f6f9fd"))
			ci.draw_colored_polygon(PackedVector2Array([top, Vector2(w * 0.5, yb - ht * 0.45), Vector2(w * 0.2, yb - ht * 0.38)]), Color(0.6, 0.7, 0.85, 0.5))


static func rock(ci: CanvasItem, v: int) -> void:
	var pts := PackedVector2Array()
	for i in 11:
		var a := TAU * i / 11.0
		var rr := 0.8 + DU.hs(i, v, 70) * 0.32
		pts.append(Vector2(cos(a) * 17.0 * rr, minf(3.0, -10.0 + sin(a) * 12.5 * rr)))
	outline_poly(ci, pts, Color("2e2c34"), 2.0)
	gpoly(ci, pts, Color("b4b6bb"), Color("5f6168"), -24.0, 3.0)
	# yüzeyler
	ci.draw_colored_polygon(PackedVector2Array([Vector2(3, -20), Vector2(15, -12), Vector2(15, 0), Vector2(5, 3), Vector2(1, -6)]), Color(0.08, 0.08, 0.12, 0.26))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-14, -12), Vector2(-6, -21), Vector2(3, -20), Vector2(1, -8), Vector2(-9, -6)]), Color(1, 1, 1, 0.18))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-8, -19), Vector2(-3, -21), Vector2(-2, -15), Vector2(-7, -13)]), Color(1, 1, 1, 0.22))
	ci.draw_polyline(PackedVector2Array([Vector2(1, -19), Vector2(3, -12), Vector2(1, -5), Vector2(3, 0)]), Color(0.12, 0.11, 0.15, 0.5), 1.1, true)
	ci.draw_polyline(PackedVector2Array([Vector2(-10, -8), Vector2(-5, -6), Vector2(-3, -2)]), Color(0.12, 0.11, 0.15, 0.35), 0.9, true)
	for i in 14:
		var px := -12.0 + DU.hs(i, v, 75) * 24.0
		var py := -18.0 + DU.hs(i, v, 76) * 16.0
		DU.fc(ci, px, py, 0.7, Color(1, 1, 1, 0.18) if i % 2 else Color(0, 0, 0, 0.15))
	if v == 2:
		DU.fe(ci, -5, -18.5, 10, 4.2, Color("4f8a3c"))
		DU.fe(ci, -4, -19.5, 7, 2.6, Color("76b24f"))
		for i in 6:
			DU.fc(ci, -11 + i * 3.4, -16 + DU.hs(i, 2, 77) * 2.0, 1.4, Color("5f9a44"))
	if v == 1:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(8, -2), Vector2(14, -8), Vector2(20, -3), Vector2(18, 3), Vector2(9, 3)]), Color("7a7c83"))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(10, -2), Vector2(14, -7), Vector2(17, -4), Vector2(12, -1)]), Color(1, 1, 1, 0.2))


static func bush(ci: CanvasItem, v: int) -> void:
	foliage(ci, Vector2(0, -13), Vector2(17, 12), 26, 90, 4.0, 8.0, ["14361b", "2c6e30", "4f9a43", "a3d87a"])
	if v == 1:
		for q in [[-8, -12], [5, -8], [1, -20], [10, -15], [-3, -5], [-12, -6], [7, -21]]:
			DU.fc(ci, q[0], q[1] + 0.8, 2.9, Color("5e0f20"))
			DU.fc(ci, q[0], q[1], 2.6, Color("c8203f"))
			DU.fc(ci, q[0] - 0.8, q[1] - 0.9, 0.9, Color("ffb0bd"))


static func cactus(ci: CanvasItem, v: int) -> void:
	var D := Color("1d4a22")
	var parts: Array = [[-6, -40, 12, 42, 6]]
	parts.append([-17, -29, 7, 15, 3.5])
	parts.append([-17, -18, 12, 6, 3])
	if v == 0:
		parts.append([10, -34, 7, 15, 3.5])
		parts.append([5, -23, 12, 6, 3])
	for q in parts:
		outline_poly(ci, DU.rrect(q[0], q[1], q[2], q[3], q[4]), D, 2.0)
	for q in parts:
		var rp := DU.rrect(q[0], q[1], q[2], q[3], q[4])
		hpoly(ci, rp, Color("7cc26a"), Color("2f7434"), float(q[0]), float(q[0]) + float(q[2]))
	for x in [-3.0, 0.0, 3.0]:
		ci.draw_line(Vector2(x, -37), Vector2(x, -2), Color(0, 0, 0, 0.14), 1.0, true)
	ci.draw_line(Vector2(-3.8, -36), Vector2(-3.8, -3), Color(1, 1, 1, 0.3), 1.0, true)
	for i in 16:
		var px := -5.0 + DU.hs(i, v, 3) * 10.0
		var py := -36.0 + DU.hs(i, v, 4) * 32.0
		DU.fc(ci, px, py, 0.6, Color(1, 1, 0.85, 0.8))
	for k in 5:
		var a := TAU * k / 5.0
		DU.fe(ci, cos(a) * 2.4, -41 + sin(a) * 1.6, 2.2, 1.4, Color("ff6fa3"), a)
	DU.fc(ci, 0, -41, 1.2, Color("ffe066"))


static func palm(ci: CanvasItem) -> void:
	var top := Vector2(12, -54)
	var trunk := DU.quad(Vector2(0, 0), Vector2(-5, -30), top, 12)
	ci.draw_polyline(trunk, Color("3a2512"), 10.0, true)
	ci.draw_polyline(trunk, Color("8a643c"), 7.2, true)
	for i in trunk.size() - 1:
		var p := trunk[i]
		var q := trunk[i + 1]
		ci.draw_line(p + Vector2(-1.5, 0), q + Vector2(-1.5, 0), Color("b8915c"), 2.0, true)
		ci.draw_line(p + Vector2(-3.4, 0), p + Vector2(3.4, -1.2), Color(0.2, 0.12, 0.05, 0.55), 1.0, true)
	var L := [[-2.9, 30], [-2.3, 28], [-1.5, 25], [-0.6, 27], [0.3, 29], [1.1, 26], [2.0, 24], [2.8, 23], [3.5, 20]]
	for pass_i in 2:
		for l in L:
			var a: float = l[0]
			var ln: float = l[1]
			var e := top + Vector2(cos(a) * ln, sin(a) * ln * 0.55 + 10)
			var m := top + Vector2(cos(a) * ln * 0.5, sin(a) * ln * 0.3 - 8)
			var rib := DU.quad(top, m, e, 10)
			if pass_i == 0:
				ci.draw_polyline(rib, Color("123018"), 3.0, true)
				continue
			var lit := sin(a) < 0.2 and cos(a) < 0.6
			var c1 := Color("5bb45a") if lit else Color("3c8a40")
			var c2 := Color("2e6e30")
			for k in range(1, rib.size()):
				var p := rib[k]
				var dirv := (rib[k] - rib[k - 1]).normalized()
				var nrm := Vector2(-dirv.y, dirv.x)
				var ll := 7.0 * (1.0 - float(k) / rib.size() * 0.6)
				ci.draw_line(p, p + nrm * ll + dirv * 2.0, c1, 1.8, true)
				ci.draw_line(p, p - nrm * ll + dirv * 2.0, c2, 1.8, true)
			ci.draw_polyline(rib, Color("7a9a4a"), 1.2, true)
	DU.fc(ci, top.x - 3, top.y + 4, 3.4, Color("5a3d1e"))
	DU.fc(ci, top.x + 3, top.y + 5, 3.4, Color("4b3218"))
	DU.fc(ci, top.x, top.y + 7, 3.2, Color("5a3d1e"))
	DU.fc(ci, top.x - 4, top.y + 3, 1.0, Color(1, 1, 1, 0.25))


static func stump(ci: CanvasItem) -> void:
	var b := DU.v2([-12, 2, -7, -3, -7, -11, 7, -11, 7, -3, 12, 2, 0, 3])
	outline_poly(ci, b, Color("2b1a0e"), 2.0)
	hpoly(ci, b, Color("8f633c"), Color("4a2e18"), -8.0, 8.0)
	DU.fe(ci, 0, -11, 7.2, 3.1, Color("2b1a0e"))
	DU.fe(ci, 0, -11, 6.5, 2.6, Color("d8b07a"))
	ci.draw_polyline(DU.ell(0, -11, 4.2, 1.7), Color(0.55, 0.36, 0.17, 0.6), 0.8, true)
	ci.draw_polyline(DU.ell(0, -11, 2.0, 0.8), Color(0.55, 0.36, 0.17, 0.6), 0.8, true)
	ci.draw_line(Vector2(-4, -4), Vector2(-4, -9), Color(0, 0, 0, 0.25), 0.8)


static func chest(ci: CanvasItem) -> void:
	var O := Color("2b1a0e")
	var box := DU.rrect(-14, -17, 28, 17, 3)
	var lid := DU.rrect(-15, -26, 30, 11, 5)
	outline_poly(ci, box, O, 2.2)
	outline_poly(ci, lid, O, 2.2)
	gpoly(ci, box, Color("9a6230"), Color("5e3818"), -17.0, 0.0)
	gpoly(ci, lid, Color("c58442"), Color("8a5228"), -26.0, -15.0)
	for y in [-13.0, -8.0, -3.0]:
		ci.draw_line(Vector2(-13, y), Vector2(13, y), Color(0, 0, 0, 0.18), 0.8)
	ci.draw_rect(Rect2(-11, -26, 3.2, 26), Color("d9a63a"))
	ci.draw_rect(Rect2(7.8, -26, 3.2, 26), Color("d9a63a"))
	ci.draw_rect(Rect2(-11, -26, 1.2, 26), Color(1, 1, 1, 0.35))
	ci.draw_rect(Rect2(7.8, -26, 1.2, 26), Color(1, 1, 1, 0.35))
	DU.frr(ci, -4, -20, 8, 9, 1.5, Color("f3cf62"))
	DU.fc(ci, 0, -16.5, 1.4, Color("3b2a12"))
	DU.frr(ci, -13, -25, 26, 2.2, 1, Color(1, 1, 1, 0.25))


# ------------------------------------------------------------ köy
static func _wall_tex(ci: CanvasItem, x: float, y: float, w: float, h: float, sd: int) -> void:
	for i in int(w * h / 60.0):
		var px := x + DU.hs(i, sd, 1) * w
		var py := y + DU.hs(i, sd, 2) * h
		DU.fe(ci, px, py, 1.6 + DU.hs(i, sd, 3) * 1.8, 0.9, Color(0, 0, 0, 0.05) if i % 2 else Color(1, 1, 1, 0.08))


static func _window(ci: CanvasItem, wx: float, wy: float, ww: float, wh: float, frame: Color, shutter, flowers: bool, sd: int) -> void:
	var O := Color("2b1a0e")
	if shutter != null:
		DU.shapes(ci, [["r", wx - 8, wy - 1, 7, wh + 2, 1.5, shutter], ["r", wx + ww + 1, wy - 1, 7, wh + 2, 1.5, shutter]], 1.6, O)
		ci.draw_line(Vector2(wx - 4.5, wy + 2), Vector2(wx - 4.5, wy + wh - 1), Color(0, 0, 0, 0.2), 1.0)
		ci.draw_line(Vector2(wx + ww + 4.5, wy + 2), Vector2(wx + ww + 4.5, wy + wh - 1), Color(0, 0, 0, 0.2), 1.0)
	DU.shapes(ci, [["r", wx - 2, wy - 2, ww + 4, wh + 4, 2, frame]], 1.8, O)
	DU.vgrad(ci, wx, wy, ww, wh, Color("cdeaf8"), Color("5f93bb"))
	DU.fp(ci, [wx + 3, wy + wh, wx + ww * 0.55, wy, wx + ww * 0.75, wy, wx + 8, wy + wh], Color(1, 1, 1, 0.3))
	ci.draw_rect(Rect2(wx + ww / 2.0 - 1, wy, 2, wh), frame)
	ci.draw_rect(Rect2(wx, wy + wh / 2.0 - 1, ww, 2), frame)
	DU.shapes(ci, [["r", wx - 4, wy + wh + 1, ww + 8, 5, 1.5, Color("7a4a26")]], 1.6, O)
	if flowers:
		var fcs := [Color("ff6b8a"), Color("ffd166"), Color.WHITE, Color("c38bff"), Color("ff8f4d")]
		var k := 0
		var fx := wx - 1.0
		while fx < wx + ww + 2:
			DU.fc(ci, fx, wy + wh - 0.5, 2.4, Color("3f8a37"))
			DU.fc(ci, fx + 0.6, wy + wh - 1.5 - (k % 2), 1.8, fcs[(k + sd) % 5])
			fx += 4.4
			k += 1


static func _roof(ci: CanvasItem, w: float, peak: float, eave: float, roof: Color, over: float) -> void:
	var O := Color("2b1a14")
	var L := -over
	var R := w + over
	var rp := PackedVector2Array([Vector2(L, eave), Vector2(9, peak), Vector2(w - 9, peak), Vector2(R, eave)])
	outline_poly(ci, rp, O, 2.6)
	ci.draw_polygon(rp, PackedColorArray([DU.shade(roof, -0.3), DU.shade(roof, 0.22), DU.shade(roof, 0.12), DU.shade(roof, -0.38)]))
	var row := 0
	var y := peak + 7.0
	while y < eave + 2.0:
		var f := (y - peak) / (eave - peak)
		var lx := lerpf(9.0, L, f) + 4.0
		var rx := lerpf(w - 9.0, R, f) - 4.0
		var sx := lx + (row % 2) * 6.0
		while sx < rx:
			ci.draw_arc(Vector2(sx, y), 6.0, 0.15, PI - 0.15, 7, Color(0, 0, 0, 0.22), 1.3, true)
			ci.draw_arc(Vector2(sx, y - 1.2), 5.0, 0.6, PI - 0.6, 5, Color(1, 1, 1, 0.09), 1.0, true)
			sx += 12.0
		y += 8.0
		row += 1
	DU.shapes(ci, [["r", 5, peak - 5, w - 10, 8, 4, DU.shade(roof, -0.4)]], 2.0, O)
	DU.frr(ci, 8, peak - 4, w - 16, 2, 1, Color(1, 1, 1, 0.25))
	DU.frr(ci, L, eave - 3, R - L, 4, 2, DU.shade(roof, -0.5))


static func _chimney(ci: CanvasItem, x: float, peak: float) -> void:
	var O := Color("2b1a14")
	DU.shapes(ci, [["r", x, peak - 16, 13, 24, 2, Color("a5624a")], ["r", x - 2.5, peak - 20, 18, 5.5, 2, Color("7c4636")]], 2.0, O)
	var yy := peak - 11.0
	var row := 0
	while yy < peak + 6.0:
		ci.draw_line(Vector2(x, yy), Vector2(x + 13, yy), Color(0, 0, 0, 0.22), 1.0)
		ci.draw_line(Vector2(x + 4 + (row % 2) * 4, yy), Vector2(x + 4 + (row % 2) * 4, yy + 5), Color(0, 0, 0, 0.15), 1.0)
		yy += 5.0
		row += 1
	DU.frr(ci, x + 1, peak - 15, 3, 22, 1, Color(1, 1, 1, 0.12))


static func _door(ci: CanvasItem, dx: float, base_y: float, col: Color) -> void:
	var dy := base_y - 31.0
	var door := PackedVector2Array([Vector2(dx, base_y)])
	for i in 11:
		var a := PI + PI * i / 10.0
		door.append(Vector2(dx + 10 + cos(a) * 10, dy + 10 + sin(a) * 10))
	door.append(Vector2(dx + 20, base_y))
	outline_poly(ci, door, Color("3e2412"), 3.0)
	gpoly(ci, door, DU.shade(col, 0.12), DU.shade(col, -0.25), dy, base_y)
	ci.draw_line(Vector2(dx + 7, dy + 3), Vector2(dx + 7, base_y), Color(0, 0, 0, 0.25), 1.0)
	ci.draw_line(Vector2(dx + 13, dy + 3), Vector2(dx + 13, base_y), Color(0, 0, 0, 0.25), 1.0)
	DU.fc(ci, dx + 15.5, base_y - 13, 1.7, Color("f2c14e"))
	DU.frr(ci, dx - 3, base_y, 26, 4, 1.5, Color("a29e98"))


static func _walls(ci: CanvasItem, w: float, hh: float, wt: float, wall: Color, sd: int) -> void:
	DU.shapes(ci, [["r", 0, hh - 9, w, 9, 2, Color("8f8b86")], ["r", 2, wt, w - 4, hh - 8 - wt, 1, wall]], 2.4, Color("2b2220"))
	_wall_tex(ci, 3, wt + 2, w - 6, hh - 12 - wt, sd)
	var n := 0
	var x := 2.0
	while x < w - 8:
		DU.frr(ci, x + (n % 2) * 2, hh - 7.5, 9, 5.5, 1.5, Color("aaa69f") if n % 3 else Color("989389"))
		ci.draw_line(Vector2(x + (n % 2) * 2 + 1, hh - 7), Vector2(x + (n % 2) * 2 + 8, hh - 7), Color(1, 1, 1, 0.2), 1.0)
		x += 11.0
		n += 1
	# köşelerde ve ortada hafif gölge
	DU.vgrad(ci, 2, wt, w - 4, (hh - 9 - wt) * 0.3, Color(0, 0, 0, 0.3), Color(0, 0, 0, 0))
	DU.fp(ci, [w - 2, wt, w - 2, hh - 9, w - 16, hh - 9, w - 16, wt], Color(0, 0, 0, 0.07))


static func house(ci: CanvasItem, base: Transform2D, i: int) -> void:
	var H: Array = [
		{"w": 128.0, "h": 96.0, "wall": Color("f3e5c8"), "roof": Color("c4513f")},
		{"w": 128.0, "h": 96.0, "wall": Color("ecdab6"), "roof": Color("3f7ac4")},
		{"w": 96.0, "h": 96.0, "wall": Color("f1e1c2"), "roof": Color("5c9c3e")},
		{"w": 96.0, "h": 96.0, "wall": Color("eddcba"), "roof": Color("8e5aba")},
	]
	var d: Dictionary = H[i]
	var w: float = d["w"]
	var hh: float = d["h"]
	var wt := roundf(hh * 0.36)
	var roof: Color = d["roof"]
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(0, -hh)))
	_walls(ci, w, hh, wt, d["wall"], i)
	var tb := Color("6b4426")
	var mid := wt + (hh - 9 - wt) * 0.52
	ci.draw_rect(Rect2(2, wt, 4, hh - 9 - wt), tb)
	ci.draw_rect(Rect2(w - 6, wt, 4, hh - 9 - wt), tb)
	ci.draw_rect(Rect2(2, mid - 1.5, w - 4, 3), tb)
	ci.draw_line(Vector2(2, mid - 1), Vector2(w - 2, mid - 1), Color(1, 1, 1, 0.15), 1.0)
	_door(ci, w / 2.0 - 10.0, hh - 9.0, Color("8a5530"))
	for wn in house_wins(i):
		_window(ci, wn.x, wn.y, 24, 20, Color("5a3a20"), roof, true, i)
	DU.vgrad(ci, 2, wt, w - 4, 12, Color(0, 0, 0, 0.32), Color(0, 0, 0, 0))
	_roof(ci, w, -40.0, wt + 5.0, roof, 11.0)
	_chimney(ci, w - 36, -40.0)
	ci.draw_set_transform_matrix(base)


static func house_wins(i: int) -> Array:
	var w := 128.0 if i < 2 else 96.0
	var wt := roundf(96.0 * 0.36)
	return [Vector2(14, wt + 10), Vector2(w - 38, wt + 10)]


## Oyuncu evinin pencereleri (sol üst köşeye göre x, y, w, h)
static func phouse_wins(lv: int) -> Array:
	if lv <= 1:
		return [Rect2(64, 56, 16, 14)]
	if lv == 2:
		return [Rect2(10, 44, 22, 18), Rect2(64, 44, 22, 18)]
	return [Rect2(10, 60, 22, 18), Rect2(64, 60, 22, 18), Rect2(10, 22, 22, 18), Rect2(64, 22, 22, 18)]


static func phouse(ci: CanvasItem, base: Transform2D, lv: int) -> void:
	var w := 96.0
	var hh := 96.0
	var O := Color("2b1a0e")
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(0, -hh)))
	if lv <= 1:
		# kütük kulübe
		var x0 := 10.0
		var x1 := 86.0
		var wt := 40.0
		DU.shapes(ci, [["r", x0, wt, x1 - x0, hh - wt, 2, Color("8a5a32")]], 2.4, O)
		var y := wt + 2.0
		var k := 0
		while y < hh - 2:
			DU.frr(ci, x0 + 1, y, x1 - x0 - 2, 6.5, 3, Color("9c6a3c") if k % 2 else Color("8d5d33"))
			ci.draw_line(Vector2(x0 + 3, y + 1.5), Vector2(x1 - 3, y + 1.5), Color(1, 1, 1, 0.13), 1.0)
			DU.fc(ci, x0 + 2.5, y + 3.2, 3.0, Color("c9a06a"))
			DU.fc(ci, x1 - 2.5, y + 3.2, 3.0, Color("c9a06a"))
			y += 7.0
			k += 1
		_door(ci, 24.0, hh, Color("6e4224"))
		var wr: Rect2 = phouse_wins(1)[0]
		_window(ci, wr.position.x, wr.position.y, wr.size.x, wr.size.y, Color("4a2e18"), null, false, 0)
		DU.vgrad(ci, x0, wt, x1 - x0, 10, Color(0, 0, 0, 0.3), Color(0, 0, 0, 0))
		# saman çatı
		var rp := PackedVector2Array([Vector2(x0 - 10, wt + 4), Vector2(48, -18), Vector2(x1 + 10, wt + 4)])
		outline_poly(ci, rp, O, 2.4)
		ci.draw_polygon(rp, PackedColorArray([Color("a7843f"), Color("e2c070"), Color("8e6c30")]))
		for i in 22:
			var f := DU.hs(i, 7, 1)
			var py := lerpf(-10.0, wt + 2.0, DU.hs(i, 7, 2))
			var half := lerpf(4.0, 48.0, (py + 18.0) / (wt + 22.0))
			var px := 48.0 + lerpf(-half, half, f)
			ci.draw_line(Vector2(px, py), Vector2(px + (px - 48.0) * 0.08, py + 7), Color(0.4, 0.28, 0.1, 0.35), 1.0, true)
		DU.frr(ci, x0 - 10, wt + 1, x1 - x0 + 20, 4, 2, Color("7a5a24"))
		DU.shapes(ci, [["r", 64, -8, 9, 16, 1.5, Color("7c6a5a")]], 1.8, O)
		ci.draw_set_transform_matrix(base)
		return
	var wt := 35.0 if lv == 2 else 14.0
	var wall := Color("f6ecd6") if lv == 2 else Color("fbf3e0")
	var roof := Color("2f9a8a") if lv == 2 else Color("3a4f9a")
	# bahçe (çit ve sebzeler) solda
	for i in 5:
		var fx := -20.0 + i * 5.0
		DU.shapes(ci, [["r", fx, hh - 14, 3, 14, 1, Color("d8c39a")]], 1.2, O)
	ci.draw_line(Vector2(-21, hh - 10), Vector2(0, hh - 10), Color("b89c6a"), 2.0)
	for i in 3:
		DU.fc(ci, -14 + i * 6, hh - 3, 3.2, Color("3f8a37"))
		DU.fc(ci, -14 + i * 6, hh - 5, 1.6, Color("e84a3a") if i != 1 else Color("ffa33a"))
	_walls(ci, w, hh, wt, wall, 10 + lv)
	var tb := Color("5a3a20")
	ci.draw_rect(Rect2(2, wt, 4, hh - 9 - wt), tb)
	ci.draw_rect(Rect2(w - 6, wt, 4, hh - 9 - wt), tb)
	if lv == 3:
		ci.draw_rect(Rect2(2, 47, w - 4, 4), tb)
		DU.frr(ci, 0, 50, w, 3, 1, Color(0, 0, 0, 0.2))
	_door(ci, w / 2.0 - 10.0, hh - 9.0, Color("2f6a7a") if lv == 2 else Color("7a2f3a"))
	for r in phouse_wins(lv):
		_window(ci, r.position.x, r.position.y, r.size.x, r.size.y, tb, roof, lv == 2 or r.position.y > 40, lv)
	DU.vgrad(ci, 2, wt, w - 4, 12, Color(0, 0, 0, 0.32), Color(0, 0, 0, 0))
	var peak := -40.0 if lv == 2 else -52.0
	_roof(ci, w, peak, wt + 5.0, roof, 11.0)
	_chimney(ci, w - 32, peak)
	if lv == 3:
		ci.draw_line(Vector2(20, peak - 4), Vector2(20, peak - 36), Color("4a3a2a"), 2.2, true)
		var fl := PackedVector2Array([Vector2(21, peak - 35), Vector2(38, peak - 31), Vector2(34, peak - 27), Vector2(39, peak - 22), Vector2(21, peak - 24)])
		outline_poly(ci, fl, O, 1.6)
		ci.draw_colored_polygon(fl, Color("d6453d"))
		DU.fc(ci, 20, peak - 37, 2.0, Color("f2c14e"))
		# küçük çatı penceresi
		DU.shapes(ci, [["p", DU.v2([40, peak + 20, 48, peak + 8, 56, peak + 20]), DU.shade(roof, -0.2)], ["r", 43, peak + 18, 10, 10, 1.5, Color("5a3a20")]], 1.6, O)
		DU.frr(ci, 45, peak + 20, 6, 6, 1, Color("bfe0f0"))
	ci.draw_set_transform_matrix(base)


static func mill(ci: CanvasItem) -> void:
	var O := Color("2b2220")
	var body := DU.v2([-25, 0, -16, -80, 16, -80, 25, 0])
	outline_poly(ci, body, O, 2.4)
	hpoly(ci, body, Color("f6efdf"), Color("c9bea6"), -25.0, 25.0)
	for k in 16:
		DU.frr(ci, -14 + DU.hs(k, 2, 90) * 26, -8 - DU.hs(k, 1, 90) * 66, 7, 4, 1.5, Color(0.47, 0.43, 0.39, 0.16))
	_door(ci, -8.0, 0.0, Color("8a5530"))
	DU.shapes(ci, [["r", -5, -56, 10, 13, 4, Color("5a3a20")]], 1.8, Color("2b1a0e"))
	DU.vgrad(ci, -3.5, -54.5, 7, 10, Color("cdeaf8"), Color("5f93bb"))
	DU.shapes(ci, [["r", -20, -84, 40, 7, 2, Color("8a3a30")]], 2.2, Color("2b1a14"))
	var rf := DU.v2([-22, -80, 0, -112, 22, -80])
	outline_poly(ci, rf, Color("2b1a14"), 2.4)
	ci.draw_polygon(rf, PackedColorArray([Color("a8402f"), Color("e0705a"), Color("7a2a20")]))
	for y in [-88.0, -96.0, -104.0]:
		var hw: float = (y + 112.0) / 32.0 * 22.0
		ci.draw_line(Vector2(-hw + 2, y), Vector2(hw - 2, y), Color(0, 0, 0, 0.18), 1.2)


static func blades(ci: CanvasItem, base: Transform2D) -> void:
	for i in 4:
		ci.draw_set_transform_matrix(base * Transform2D(TAU * i / 4.0, Vector2.ZERO))
		DU.shapes(ci, [["r", 2, -2.2, 60, 4.4, 2, Color("6b4426")], ["r", 14, -12, 44, 9.5, 1.5, Color("f4efe2")]], 1.8, Color("2b1a0e"))
		DU.frr(ci, 14, -12, 44, 3, 1, Color(1, 1, 1, 0.4))
		var x := 22.0
		while x < 58.0:
			ci.draw_line(Vector2(x, -12), Vector2(x, -2.5), Color(0.42, 0.27, 0.15, 0.55), 1.0)
			x += 8.0
	ci.draw_set_transform_matrix(base)
	DU.shapes(ci, [["c", 0, 0, 5.5, Color("5a3a20")]], 2.0, Color("2b1a0e"))
	DU.fc(ci, -1.5, -1.5, 1.8, Color(1, 1, 1, 0.3))


static func well(ci: CanvasItem) -> void:
	var O := Color("2a2a30")
	DU.shapes(ci, [["r", -21, -52, 4.5, 42, 1.5, Color("6b4426")], ["r", 16.5, -52, 4.5, 42, 1.5, Color("6b4426")]], 2.0, Color("2b1a0e"))
	var wb := DU.rrect(-19, -21, 38, 21, 5)
	outline_poly(ci, wb, O, 2.4)
	hpoly(ci, wb, Color("b3b4ba"), Color("6c6d74"), -19.0, 19.0)
	for y in [-15, -8]:
		var x := -19.0 + (6.0 if y == -8 else 0.0)
		while x < 19:
			ci.draw_line(Vector2(x, y - 6), Vector2(x, y), Color(0, 0, 0, 0.2), 1.0)
			x += 12.0
		ci.draw_line(Vector2(-19, y), Vector2(19, y), Color(0, 0, 0, 0.22), 1.0)
	DU.fe(ci, 0, -21, 19, 6.5, Color("c8c9ce"))
	DU.fe(ci, 0, -21, 14, 4, Color("1a3552"))
	DU.fe(ci, -4, -22, 5, 1.2, Color(1, 1, 1, 0.3))
	ci.draw_line(Vector2(0, -48), Vector2(0, -32), Color("c9a46b"), 1.2)
	DU.shapes(ci, [["r", -4, -33, 8, 7, 1.5, Color("7a5230")]], 1.6, Color("2b1a0e"))
	DU.shapes(ci, [["r", -23, -51, 46, 4, 2, Color("6b4426")]], 2.0, Color("2b1a14"))
	var rf := DU.v2([-28, -47, 0, -66, 28, -47])
	outline_poly(ci, rf, Color("2b1a14"), 2.2)
	ci.draw_polygon(rf, PackedColorArray([Color("94372d"), Color("d0604f"), Color("7a2a22")]))


static func lamp(ci: CanvasItem) -> void:
	var O := Color("16131b")
	DU.shapes(ci, [["r", -2.5, -42, 5, 42, 2, Color("3a3540")], ["r", -5.5, -3.5, 11, 4.5, 2, Color("3a3540")], ["r", -6.5, -54, 13, 13, 3, Color("4a4450")], ["p", DU.v2([-8.5, -53, 0, -60, 8.5, -53]), Color("3a3540")]], 2.0, O)
	ci.draw_line(Vector2(-1.2, -40), Vector2(-1.2, -4), Color(1, 1, 1, 0.18), 1.0)
	DU.frr(ci, -4.5, -52, 9, 9, 2, Color("d8cfa8"))


static func barrel(ci: CanvasItem) -> void:
	var b := DU.rrect(-9, -20, 18, 20, 5)
	outline_poly(ci, b, Color("2b1a0e"), 2.0)
	hpoly(ci, b, Color("b07a42"), Color("6a4020"), -9.0, 9.0)
	for x in [-4.5, 0.0, 4.5]:
		ci.draw_line(Vector2(x, -19), Vector2(x, -1), Color(0, 0, 0, 0.15), 0.8)
	ci.draw_rect(Rect2(-9, -16, 18, 2), Color("4a4048"))
	ci.draw_rect(Rect2(-9, -6, 18, 2), Color("4a4048"))
	DU.fe(ci, 0, -20, 9, 3.2, Color("2b1a0e"))
	DU.fe(ci, 0, -20, 8.2, 2.6, Color("b98250"))
	ci.draw_rect(Rect2(-6, -17, 2, 15), Color(1, 1, 1, 0.15))


static func crate(ci: CanvasItem) -> void:
	var b := DU.rrect(-10, -19, 20, 19, 2)
	outline_poly(ci, b, Color("2b1a0e"), 2.0)
	gpoly(ci, b, Color("c48e52"), Color("8a5a2e"), -19.0, 0.0)
	ci.draw_rect(Rect2(-8, -17, 16, 15), Color("7a5230"), false, 2.0)
	ci.draw_line(Vector2(-8, -17), Vector2(8, -2), Color("7a5230"), 2.0)
	DU.frr(ci, -10, -19, 20, 3, 1, Color(1, 1, 1, 0.2))


static func stall(ci: CanvasItem) -> void:
	var O := Color("2b1a0e")
	DU.shapes(ci, [["r", -35, -58, 5, 58, 2, Color("7a5230")], ["r", 30, -58, 5, 58, 2, Color("7a5230")], ["r", -37, -21, 74, 11, 3, Color("b07a42")], ["r", -35, -11, 70, 11, 2, Color("8a5a2e")]], 2.2, O)
	var x := -25.0
	while x < 35.0:
		ci.draw_line(Vector2(x, -10), Vector2(x, 0), Color(0, 0, 0, 0.2), 1.0)
		x += 12.0
	var goods := [[-27, "e8405a"], [-21, "e8405a"], [-24, "d8302f"], [-10, "f2a33a"], [-4, "f2a33a"], [-7, "ffb547"], [9, "7fe07a"], [15, "5cc85a"]]
	for k in goods.size():
		var gy := -27.0 if k % 3 == 2 else -23.5
		DU.fc(ci, goods[k][0], gy + 0.6, 3.8, Color(0, 0, 0, 0.3))
		DU.fc(ci, goods[k][0], gy, 3.6, Color(goods[k][1]))
		DU.fc(ci, goods[k][0] - 1, gy - 1.2, 1, Color(1, 1, 1, 0.5))
	DU.shapes(ci, [["r", 22, -32, 8, 11, 2, Color("7ec8e3")]], 1.4, O)
	DU.frr(ci, 21.5, -34, 9, 3, 1, Color("8a5a2e"))
	var S := []
	for k in 6:
		var sx := -40.0 + k * 13.33
		var col := Color("fbf4e6") if k % 2 else Color("d8443a")
		S.append(["r", sx, -66, 13.33, 13, 0, col])
		S.append(["c", sx + 6.66, -53, 6.66, col])
	DU.shapes(ci, S, 2.2, O)
	DU.vgrad(ci, -40, -66, 80, 6, Color(1, 1, 1, 0.25), Color(1, 1, 1, 0))
	DU.vgrad(ci, -40, -56, 80, 9, Color(0, 0, 0, 0), Color(0, 0, 0, 0.18))


# ------------------------------------------------------------ zemin ayrıntıları
static func _blade(ci: CanvasItem, b: Vector2, tip: Vector2, bend: Vector2, c0: Color, c1: Color, w: float) -> void:
	var pts := DU.quad(b, bend, tip, 5)
	for i in pts.size() - 1:
		var f := float(i) / (pts.size() - 1)
		ci.draw_line(pts[i], pts[i + 1], c0.lerp(c1, f), w * (1.0 - f * 0.6), true)


static func tuft(ci: CanvasItem, v: int) -> void:
	var c0: Color
	var c1: Color
	match v:
		0:
			c0 = Color("2f6a24")
			c1 = Color("b2e07a")
		1:
			c0 = Color("143d1a")
			c1 = Color("6fb05a")
		2:
			c0 = Color("6e5a22")
			c1 = Color("f2e39a")
		_:
			c0 = Color("4a5228")
			c1 = Color("cdd6a0")
	for i in 7:
		var x := -4.5 + i * 1.5 + DU.hs(i, v, 1) * 1.2
		var h := 7.0 + DU.hs(i, v, 2) * 6.0
		var lean := (DU.hs(i, v, 3) - 0.5) * 7.0 + (x * 0.5)
		_blade(ci, Vector2(x, 1), Vector2(x + lean, 1 - h), Vector2(x + lean * 0.2, 1 - h * 0.6), c0, c1, 1.5)


static func tall(ci: CanvasItem, v: int) -> void:
	var c0 := Color("2a5e20") if v == 0 else Color("16401c")
	var c1 := Color("c6e68a") if v == 0 else Color("7cba62")
	for i in 11:
		var x := -7.0 + i * 1.4 + DU.hs(i, v, 11) * 1.0
		var h := 12.0 + DU.hs(i, v, 12) * 10.0
		var lean := (DU.hs(i, v, 13) - 0.5) * 9.0 + x * 0.6
		_blade(ci, Vector2(x, 1), Vector2(x + lean, 1 - h), Vector2(x + lean * 0.15, 1 - h * 0.6), c0, c1, 1.6)
	if v == 0:
		for i in 3:
			var x := -5.0 + i * 5.0
			DU.fe(ci, x + 2, -18 - i * 2, 1.2, 2.6, Color("e2d08a"), 0.3)


static func mush(ci: CanvasItem) -> void:
	DU.frr(ci, -1.6, -5, 3.2, 6, 1.2, Color("efe5d2"))
	DU.fe(ci, 0, -5.5, 5.2, 3.4, Color("5a1410"))
	DU.fe(ci, 0, -5.8, 4.8, 3.0, Color("d0382e"))
	DU.fe(ci, -1.2, -7, 2.5, 1.2, Color(1, 1, 1, 0.25))
	DU.fc(ci, -2, -6.4, 0.9, Color.WHITE)
	DU.fc(ci, 1.8, -5.6, 0.8, Color.WHITE)
	DU.fc(ci, 0.2, -7.8, 0.6, Color.WHITE)
	DU.frr(ci, 4, -2.5, 2, 3.5, 0.8, Color("efe5d2"))
	DU.fe(ci, 5, -3, 2.6, 1.6, Color("c03028"))


static func pebble(ci: CanvasItem, v: int) -> void:
	var c := Color("8c8a84") if v == 0 else Color("a09486")
	DU.fe(ci, 0.5, 0.8, 4.2, 2.2, Color(0, 0, 0, 0.25))
	DU.fe(ci, 0, 0, 4, 2.6, c)
	DU.fe(ci, -1, -0.8, 2.2, 1.2, Color(1, 1, 1, 0.3))
	if v == 1:
		DU.fe(ci, 4, 1.5, 2, 1.4, c.darkened(0.1))


static func ripple(ci: CanvasItem) -> void:
	ci.draw_arc(Vector2(0, 5), 8.0, -2.4, -0.75, 9, Color(0.55, 0.42, 0.24, 0.35), 1.3, true)
	ci.draw_arc(Vector2(0, 6), 8.0, -2.3, -0.85, 9, Color(1, 0.97, 0.88, 0.3), 1.0, true)


static func shell(ci: CanvasItem) -> void:
	DU.fe(ci, 0, 0, 3.2, 2.5, Color("fff0e8"))
	for k in 4:
		ci.draw_line(Vector2(0, 2), Vector2(-2.4 + k * 1.6, -1.8), Color(0.85, 0.55, 0.5, 0.6), 0.6, true)
	DU.fe(ci, 0, -0.5, 1.4, 1.0, Color("f7b9b0"))


static func mrock(ci: CanvasItem, v: int) -> void:
	var s := 7.0 + v * 2.0
	var pts := DU.v2([-s, s * 0.4, -s * 0.6, -s * 0.6, s * 0.2, -s * 0.9, s, -s * 0.15, s * 0.8, s * 0.5])
	ci.draw_colored_polygon(pts, Color(0.2, 0.19, 0.24, 0.55))
	ci.draw_colored_polygon(DU.v2([-s * 0.8, s * 0.2, -s * 0.5, -s * 0.5, s * 0.2, -s * 0.75, s * 0.1, 0]), Color(0.8, 0.8, 0.84, 0.5))


static func drift(ci: CanvasItem) -> void:
	DU.fe(ci, 0, 1.5, 8, 2.6, Color(0.55, 0.65, 0.8, 0.5))
	DU.fe(ci, -1, 0, 7, 2.3, Color(1, 1, 1, 0.95))


static func lily(ci: CanvasItem, v: int) -> void:
	var pad := PackedVector2Array([Vector2(0, 0)])
	for k in 15:
		var aa := 0.4 + (TAU - 0.5) * k / 14.0
		pad.append(Vector2(cos(aa) * 7.0, sin(aa) * 5.0))
	ci.draw_colored_polygon(pad, Color("2e7a3c"))
	var inner := PackedVector2Array([Vector2(0, 0)])
	for k in 12:
		var aa := 0.5 + (TAU - 0.7) * k / 11.0
		inner.append(Vector2(cos(aa) * 5.6, sin(aa) * 3.8 - 0.4))
	ci.draw_colored_polygon(inner, Color("47a052"))
	ci.draw_line(Vector2(0, 0), Vector2(-4, -2), Color(0.1, 0.3, 0.12, 0.5), 0.7, true)
	if v == 1:
		for p in 6:
			var pa := TAU * p / 6.0
			DU.fe(ci, cos(pa) * 2.0, -2 + sin(pa) * 1.4, 1.9, 1.2, Color("ffb6d3"), pa)
		DU.fc(ci, 0, -2, 1.1, Color("ffe066"))


static func reeds(ci: CanvasItem) -> void:
	for k in 5:
		var bx := -3.0 + k * 2.6
		_blade(ci, Vector2(bx, 2), Vector2(bx + (k - 2) * 2.2, -14 - (k % 2) * 5), Vector2(bx + (k - 2) * 0.8, -6), Color("3a5f2a"), Color("8fb86a"), 1.5)
	DU.frr(ci, 0.6, -21, 2.6, 7, 1.3, Color("6a4322"))
	DU.frr(ci, 6.4, -19, 2.6, 7, 1.3, Color("7a4f2a"))


static func flower(ci: CanvasItem, v: int) -> void:
	var cols := [Color("ff7aa8"), Color("ffe066"), Color("fbfbff"), Color("a98bff"), Color("ff9f43")]
	var c: Color = cols[v]
	_blade(ci, Vector2(0, 2), Vector2(0, -5), Vector2(0.6, -1.5), Color("2f6a24"), Color("4f9a3e"), 1.0)
	DU.fe(ci, 2.2, -1, 1.8, 0.8, Color("4f9a3e"), 0.5)
	for p in 5:
		var a := TAU * p / 5.0
		DU.fc(ci, cos(a) * 1.9, -5.5 + sin(a) * 1.7, 1.55, c.darkened(0.12) if p > 2 else c)
	DU.fc(ci, 0, -5.5, 1.0, Color("ff9f43") if v == 1 else Color("ffe066"))
