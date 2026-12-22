extends Node2D
## Tepelerdeki Kadim Mağara'nın girişi. Konum: mağara ağzının alt ortası (derinlik sıralaması için).
## Kaya yığını, ahşap çerçeve, içeri inen basamaklar ve iki meşale.

const DU = preload("res://du.gd")


func _ready() -> void:
	var f := Flames.new()
	add_child(f)


func _draw() -> void:
	DU.fe(self, 0, -4, 96, 20, Color(0.02, 0.04, 0.08, 0.24))
	# kaya yığını
	var pts := PackedVector2Array()
	for k in 25:
		var a := PI + PI * k / 24.0
		var rr := 1.0 + (DU.hs(k, 3, 91) - 0.5) * 0.16
		pts.append(Vector2(cos(a) * 94.0 * rr, -6.0 + sin(a) * 100.0 * rr))
	pts.append(Vector2(86, 2))
	pts.append(Vector2(-86, 2))
	DU.shapes(self, [["p", pts, Color("857f74")]], 2.8, Color("26221e"))
	var hi := PackedVector2Array()
	for k in 19:
		var a := PI * 1.12 + PI * 0.76 * k / 18.0
		var rr := 1.0 + (DU.hs(k, 5, 92) - 0.5) * 0.14
		hi.append(Vector2(cos(a) * 76.0 * rr, -16.0 + sin(a) * 82.0 * rr))
	draw_colored_polygon(hi, Color("9d978a"))
	for k in 4:
		var y := -24.0 - k * 18.0
		var w := 74.0 - k * 12.0
		draw_polyline(PackedVector2Array([Vector2(-w, y + 3), Vector2(-w * 0.3, y - 2), Vector2(w * 0.4, y + 1), Vector2(w, y - 3)]), Color(0.25, 0.22, 0.2, 0.35), 1.5, true)
	DU.fe(self, -30, -96, 24, 8, Color(0.36, 0.55, 0.28, 0.9), -0.15)
	DU.fe(self, 30, -90, 20, 7, Color(0.4, 0.6, 0.3, 0.9), 0.25)
	DU.fe(self, -66, -52, 12, 6, Color(0.36, 0.55, 0.28, 0.8), -0.6)
	DU.fe(self, 64, -46, 10, 5, Color(0.4, 0.6, 0.3, 0.8), 0.6)
	# kenar kayaları
	DU.shapes(self, [["e", -80, -8, 16, 11, 0.2, Color("77716a")], ["e", 82, -6, 14, 10, -0.2, Color("7d776e")], ["e", -96, 0, 9, 7, 0.0, Color("6d675f")]], 2.4, Color("26221e"))
	DU.fe(self, -84, -12, 7, 4, Color(1, 1, 1, 0.15))
	DU.fe(self, 78, -10, 6, 3.5, Color(1, 1, 1, 0.15))
	# ağız
	var m := PackedVector2Array([Vector2(-27, 0), Vector2(-27, -34)])
	for k in range(1, 12):
		var a := PI + PI * k / 12.0
		m.append(Vector2(cos(a) * 27.0, -34.0 + sin(a) * 18.0))
	m.append(Vector2(27, -34))
	m.append(Vector2(27, 0))
	draw_colored_polygon(m, Color("0a080c"))
	for k in 3:
		var w := 44.0 - k * 9.0
		DU.frr(self, -w / 2.0, -6.0 - k * 6.0, w, 4.0, 1.5, Color(0.55, 0.52, 0.5, 0.55 - k * 0.17))
	# ahşap çerçeve
	DU.shapes(self, [["r", -36, -54, 9, 54, 2, Color("6b4423")], ["r", 27, -54, 9, 54, 2, Color("6b4423")], ["r", -43, -62, 86, 11, 3, Color("7a4f2a")]], 2.4, Color("2b1a0e"))
	draw_line(Vector2(-33, -50), Vector2(-33, -4), Color(1, 1, 1, 0.12), 1.5)
	draw_line(Vector2(30, -50), Vector2(30, -4), Color(1, 1, 1, 0.12), 1.5)
	draw_line(Vector2(-40, -58), Vector2(40, -58), Color(1, 1, 1, 0.12), 1.5)
	for x in [-36.0, 34.0]:
		var xx: float = x
		DU.fc(self, xx, -56.5, 1.6, Color("c9c2b0"))
	# taş levha ve Muhafız'ın kristali
	DU.shapes(self, [["r", -14, -84, 28, 18, 3, Color("8d877c")]], 2.2, Color("26221e"))
	DU.shapes(self, [["p", DU.v2([0, -81, 6, -75, 0, -69, -6, -75]), Color("5ff2ff")]], 1.6, Color("1c3a44"))
	DU.fp(self, [0, -79, 3, -75, 0, -76], Color(1, 1, 1, 0.6))
	# meşale sapları
	for sx in [-52.0, 52.0]:
		var x: float = sx
		draw_line(Vector2(x, -10), Vector2(x, -36), Color("5a3a1e"), 3.2)
		DU.frr(self, x - 4, -38, 8, 5, 1.5, Color("2a2a30"))


class Flames:
	extends Node2D

	func _process(_dt: float) -> void:
		if DU.on_screen(self):
			queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		for sx in [-52.0, 52.0]:
			var x: float = sx
			var fl := 1.0 + sin(t * 13.0 + x) * 0.12 + sin(t * 7.3 + x * 0.3) * 0.08
			DU.fe(self, x, -44, 5.5 * fl, 9.5 * fl, Color(1, 0.45, 0.12, 0.85))
			DU.fe(self, x, -43, 3.5, 6.5 * fl, Color(1, 0.75, 0.3))
			DU.fe(self, x, -41.5, 1.8, 3.5, Color(1, 0.97, 0.8))
