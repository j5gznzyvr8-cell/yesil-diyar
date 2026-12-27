extends Node2D
## Parçacıklar, yüzen yazılar ve su halkaları.

const DU = preload("res://du.gd")
const I18N = preload("res://i18n.gd")

var parts: Array = []    # k: 0 kare, 1 kıvılcım, 2 toz, 3 duman, 4 yaprak, 5 kor
var floats: Array = []
var rings: Array = []
var mul := 1.0
static var ring_tex: ImageTexture


## Yağmur damlası gibi küçük halkalar için bir kez hazırlanan doku
static func _make_ring() -> void:
	var im := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var d := Vector2(x - 23.5, y - 23.5).length()
			im.set_pixel(x, y, Color(1, 1, 1, clampf(2.6 - absf(d - 20.5), 0.0, 1.0)))
	ring_tex = ImageTexture.create_from_image(im)


func _ready() -> void:
	if ring_tex == null:
		_make_ring()



func burst(p: Vector2, col: Color, n: int, spd: float = 90.0) -> void:
	for i in maxi(1, roundi(n * mul)):
		var a := randf() * TAU
		var s := randf_range(spd * 0.3, spd)
		parts.append({"k": 0, "p": p, "v": Vector2(cos(a) * s, sin(a) * s - 40.0), "life": randf_range(0.35, 0.7), "max": 0.7, "col": col, "size": randf_range(2.0, 4.0), "rot": randf() * 6.0})


func sparks(p: Vector2, n: int, col: Color = Color("fff6c8")) -> void:
	for i in maxi(1, roundi(n * mul)):
		var a := randf() * TAU
		var s := randf_range(120.0, 260.0)
		parts.append({"k": 1, "p": p, "v": Vector2(cos(a), sin(a)) * s, "life": randf_range(0.15, 0.3), "max": 0.3, "col": col, "size": 1.6, "rot": 0.0})


func dust(p: Vector2, col: Color, n: int = 1) -> void:
	for i in n:
		parts.append({"k": 2, "p": p + Vector2(randf_range(-4, 4), randf_range(-2, 1)), "v": Vector2(randf_range(-12, 12), randf_range(-10, -3)), "life": 0.55, "max": 0.55, "col": col, "size": randf_range(2.5, 4.0), "rot": 0.0})


func smoke(p: Vector2, size: float = 4.0) -> void:
	parts.append({"k": 3, "p": p, "v": Vector2(randf_range(4, 12), randf_range(-22, -14)), "life": 2.4, "max": 2.4, "col": Color(0.87, 0.87, 0.87), "size": size, "rot": 0.0})


func leaf(p: Vector2, col: Color = Color("4aa53a")) -> void:
	parts.append({"k": 4, "p": p, "v": Vector2(randf_range(-30, 30), randf_range(-40, 10)), "life": 1.3, "max": 1.3, "col": col, "size": 3.0, "rot": randf() * 6.0})


func ember(p: Vector2) -> void:
	parts.append({"k": 5, "p": p, "v": Vector2(randf_range(-15, 15), randf_range(-95, -50)), "life": 0.9, "max": 0.9, "col": Color("ffb547"), "size": 1.8, "rot": 0.0})


func ring(p: Vector2, max_r: float, col: Color, life: float = 0.5, w: float = 2.0) -> void:
	rings.append({"p": p, "r": 2.0, "max": max_r, "life": life, "L": life, "col": col, "w": w})


func text(p: Vector2, s: String, col: Color, big: bool = false) -> void:
	floats.append({"p": p, "s": I18N.t(s), "col": col, "life": 1.15, "big": big})


func update(dt: float) -> void:
	for q in parts:
		var v: Vector2 = q["v"]
		var k: int = q["k"]
		if k == 0:
			v.y += 240.0 * dt
			v.x *= 0.96
			q["rot"] += dt * 8.0
		elif k == 1:
			v *= 0.88
		elif k == 2:
			v *= 0.9
		elif k == 3:
			v.x += 6.0 * dt
		elif k == 4:
			v.y += 40.0 * dt
			v.x = sin(q["life"] * 5.0) * 30.0
			q["rot"] += dt * 4.0
		q["v"] = v
		q["p"] = q["p"] + v * dt
		q["life"] -= dt
	parts = parts.filter(func(q): return q["life"] > 0.0)
	if parts.size() > 500:
		parts = parts.slice(parts.size() - 500)
	for f in floats:
		f["p"] = f["p"] + Vector2(0, -30.0 * dt)
		f["life"] -= dt
	floats = floats.filter(func(f): return f["life"] > 0.0)
	for r in rings:
		r["life"] -= dt
		r["r"] += (r["max"] - r["r"]) * minf(1.0, dt * 6.0)
	rings = rings.filter(func(r): return r["life"] > 0.0)
	queue_redraw()


func _draw() -> void:
	for r in rings:
		var c: Color = r["col"]
		c.a = clampf(r["life"] / r["L"], 0.0, 1.0) * 0.7
		if r["max"] <= 10.0:
			var k: float = r["r"] * 1.15
			draw_texture_rect(ring_tex, Rect2(r["p"] - Vector2(k, k * 0.4), Vector2(k * 2.0, k * 0.8)), false, c)
			continue
		draw_polyline(DU.ell(r["p"].x, r["p"].y, r["r"], r["r"] * 0.4, 0.0, 20) + PackedVector2Array([r["p"] + Vector2(r["r"], 0)]), c, r["w"], true)
	for q in parts:
		var a := clampf(q["life"] / q["max"], 0.0, 1.0)
		var c: Color = q["col"]
		var p: Vector2 = q["p"]
		match q["k"]:
			0:
				c.a = a
				draw_set_transform(p, q["rot"])
				draw_rect(Rect2(-q["size"] / 2.0, -q["size"] / 2.0, q["size"], q["size"]), c)
				draw_set_transform(Vector2.ZERO)
			1:
				c.a = a
				draw_line(p, p - q["v"] * 0.04, c, 1.6, true)
			2:
				c.a = c.a * a * 0.8
				draw_circle(p, q["size"] * (1.6 - a * 0.6), c)
			3:
				c.a = a * 0.45
				draw_circle(p, q["size"] + (q["max"] - q["life"]) * 4.0, c)
			4:
				c.a = a
				DU.fe(self, p.x, p.y, 3.2, 1.6, c, q["rot"])
			5:
				draw_circle(p, 3.5, Color(1, 0.6, 0.2, a * 0.35))
				draw_circle(p, 1.4, Color(1, 0.85, 0.5, a))
	var font := ThemeDB.fallback_font
	for f in floats:
		var age: float = 1.15 - f["life"]
		var pop := 1.0 + maxf(0.0, 0.18 - age) * 3.0
		var size := int((15.0 if f["big"] else 12.0) * pop)
		var col: Color = f["col"]
		col.a = clampf(f["life"] * 2.0, 0.0, 1.0)
		var pos: Vector2 = f["p"] + Vector2(-170, size * 0.35)
		draw_string_outline(font, pos, f["s"], HORIZONTAL_ALIGNMENT_CENTER, 340, size, 4, Color(0.08, 0.06, 0.12, col.a * 0.85))
		draw_string(font, pos, f["s"], HORIZONTAL_ALIGNMENT_CENTER, 340, size, col)
