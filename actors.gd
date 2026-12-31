extends RefCounted
## Oyuncu, düşman, köylü ve yerdeki eşya düğümleri.

const DU = preload("res://du.gd")
const CD = preload("res://chars.gd")

class Player:
	extends Node2D
	var pal := CD.make_pal({"skin": "f2c8a0", "hair": "5a3a1e", "shirt": "2f6fd1", "pants": "3b3446", "boots": "5a3a22", "cape": "c23b3b"})
	var dir := PI / 2.0
	var walk := 0.0
	var moving := false
	var sub := false
	var boat := false
	var atk := 0.0
	var atk_dur := 0.25
	var inv_t := 0.0
	var dying := 0.0
	var kx := 0.0
	var wp: Dictionary = CD.WEAPONS[0]
	var time := 0.0
	var lantern := false
	var tired := false

	func _process(dt: float) -> void:
		time += dt
		queue_redraw()

	func _eoc(x: float) -> float:
		x = clampf(x, 0.0, 1.0)
		return 1.0 - pow(1.0 - x, 3.0)

	func _draw() -> void:
		var attacking := atk > 0.0 and dying <= 0.0
		var p := (1.0 - atk / atk_dur) if attacking else 0.0
		var lunge := sin(p * PI) * 3.0 if attacking else 0.0
		var off := Vector2(cos(dir) * lunge, sin(dir) * lunge * 0.6)
		var blink := inv_t > 0.0 and dying <= 0.0 and int(inv_t * 12.0) % 2 == 0
		var tilt := 0.0
		if dying > 0.0:
			tilt = minf(1.0, dying * 3.0) * PI / 2.0 * (-1.0 if cos(dir) >= 0.0 else 1.0)
		elif inv_t > 0.8:
			tilt = (inv_t - 0.8) * 1.6 * (1.0 if kx >= 0.0 else -1.0)
		modulate.a = 0.4 if blink else (maxf(0.35, 1.0 - dying * 0.5) if dying > 0.0 else 1.0)
		var up := sin(dir) < -0.3
		var ang := 0.0
		var reach := 0.0
		if attacking:
			if wp["type"] == "spear":
				ang = dir
				reach = -(p / 0.3) * 5.0 if p < 0.3 else -5.0 + _eoc((p - 0.3) / 0.7) * 17.0
			elif p < 0.22:
				ang = dir - 1.2 - (p / 0.22) * 0.5
			else:
				ang = dir - 1.7 + _eoc((p - 0.22) / 0.78) * 3.3
		if boat and dying <= 0.0:
			_boat(true)
			off += Vector2(0, -3)
		if attacking and up:
			_arm(off, ang, reach, p)
		CD.draw(self, Transform2D(0.0, off), {"pal": pal, "dir": dir, "walk": walk, "moving": moving and not attacking and dying <= 0.0 and not boat,
			"sub": sub, "tilt": tilt, "time": time, "weapon": null if (attacking or dying > 0.0) else wp, "no_arm": attacking})
		if boat and dying <= 0.0:
			_boat(false)
		if attacking and not up:
			_arm(off, ang, reach, p)
		if tired and dying <= 0.0:
			# ter damlaları ve soluk
			for k in 3:
				var q := fposmod(time * 1.6 + k * 0.33, 1.0)
				var sx := (-1.0 if k % 2 == 0 else 1.0) * (9.0 + q * 7.0)
				DU.fe(self, sx, -34.0 - sin(q * PI) * 9.0 + q * 8.0, 1.6, 2.4, Color(0.62, 0.88, 1.0, 0.95 * (1.0 - q)))
		if lantern and dying <= 0.0:
			var lx := -9.0 if cos(dir) >= 0.0 else 9.0
			var sw := sin(time * 3.0 + walk) * 0.2
			draw_set_transform(off + Vector2(lx, -13), sw)
			draw_line(Vector2(0, -6), Vector2(0, -2), Color("2a2230"), 1.2)
			DU.shapes(self, [["r", -3, -2, 6, 8, 1.5, Color("4a4450")]], 1.6)
			DU.frr(self, -2, -0.5, 4, 5, 1, Color("ffd877"))
			draw_set_transform(Vector2.ZERO)

	## Kayık: önce gövde ve iç (karakterin arkası), sonra yakın kenar ve kürek (önü)
	func _boat(back: bool) -> void:
		var bob := sin(time * 2.6) * 1.2
		var T := Transform2D(Vector2(1, 0), Vector2(0, 0.6), Vector2(0, 2.0 + bob)) * Transform2D(dir, Vector2.ZERO)
		var hull := PackedVector2Array([Vector2(30, 0), Vector2(19, -12), Vector2(-17, -13), Vector2(-25, -8), Vector2(-25, 8), Vector2(-17, 13), Vector2(19, 12)])
		var pts := PackedVector2Array()
		for q in hull:
			pts.append(T * q)
		if back:
			DU.fe(self, 0, 4 + bob, 30, 9, Color(0.02, 0.06, 0.14, 0.25))
			draw_polyline(DU.ell(0, 3 + bob, 32 + sin(time * 3.0) * 1.5, 11), Color(1, 1, 1, 0.35), 1.4, true)
			var q := pts.duplicate()
			q.append(pts[0])
			draw_polyline(q, DU.OUT, 5.0, true)
			draw_colored_polygon(pts, Color("8a5a30"))
			var inner := PackedVector2Array()
			for v in hull:
				inner.append(T * (v * Vector2(0.78, 0.68)))
			draw_colored_polygon(inner, Color("5e3a1c"))
			for k in [-6.0, 10.0]:
				var a: Vector2 = T * Vector2(k, -9.0)
				var b: Vector2 = T * Vector2(k, 9.0)
				draw_line(a, b, Color("a87444"), 3.0, true)
		else:
			# yakın kenar: ekranda aşağıda kalan noktalar
			var near := PackedVector2Array()
			for v in pts:
				if v.y >= 2.0 + bob - 0.5:
					near.append(v)
			if near.size() >= 2:
				var sorted: Array = Array(near)
				sorted.sort_custom(func(a, b): return a.x < b.x)
				var line := PackedVector2Array(sorted)
				draw_polyline(line, DU.OUT, 5.0, true)
				draw_polyline(line, Color("a87444"), 2.6, true)
			# kürek
			var sw := sin(walk * 0.5) * 0.5 if moving else 0.15
			var side := 1.0 if cos(dir) >= 0.0 else -1.0
			var c := Vector2(side * 9.0, -12.0)
			var a2 := PI / 2.0 + sw * side + 0.35 * side
			var e1 := c + Vector2(cos(a2), sin(a2)) * 20.0
			var e0 := c - Vector2(cos(a2), sin(a2)) * 10.0
			draw_line(e0, e1, DU.OUT, 4.2, true)
			draw_line(e0, e1, Color("c08a50"), 2.4, true)
			DU.fe(self, e1.x, e1.y, 3.0, 5.0, Color("c08a50"), a2)

	func _arm(off: Vector2, ang: float, reach: float, p: float) -> void:
		var s := off + Vector2(cos(dir) * 1.5, -17.0)
		var h := s + Vector2(cos(ang) * (9.0 + reach), sin(ang) * (7.0 + reach * 0.7) + 3.0)
		var ln := 33.0 if wp["type"] == "spear" else 22.0
		if wp["type"] != "spear" and p >= 0.22:
			var q := (p - 0.22) / 0.78
			var a0 := maxf(dir - 1.7, ang - 1.1)
			var al := 0.55 * (1.0 - q) + 0.12
			var col := Color(wp["glow"]) if wp.has("glow") else Color.WHITE
			col.a = al
			_crescent(s + Vector2(0, 3), 14.0, 12.0 + ln, a0, ang, col)
			_crescent(s + Vector2(0, 3), 6.0 + ln, 12.0 + ln, maxf(a0, ang - 0.35), ang, Color(1, 1, 1, 0.85))
		elif wp["type"] == "spear" and p > 0.3:
			for o in [-5.0, 0.0, 5.0]:
				var ov: Vector2 = Vector2(-sin(dir), cos(dir)) * o
				draw_line(h + ov, h + ov + Vector2(cos(dir), sin(dir)) * (ln + 8.0), Color(1, 1, 1, 0.6 * (1.0 - p)), 2.0, true)
		draw_line(s, h, DU.OUT, 6.6, true)
		draw_line(s, h, pal["shirtD"], 4.2, true)
		CD.weapon(self, Transform2D.IDENTITY, h.x, h.y, ang, wp, 1.0)
		DU.shapes(self, [["c", h.x, h.y, 2.5, pal["skin"]]], 2.0)

	func _crescent(c: Vector2, r1: float, r2: float, a0: float, a1: float, col: Color) -> void:
		if a1 - a0 < 0.02:
			return
		var pts := PackedVector2Array()
		for i in 9:
			var a := lerpf(a0, a1, i / 8.0)
			pts.append(c + Vector2(cos(a), sin(a)) * r2)
		for i in 9:
			var a := lerpf(a1, a0, i / 8.0)
			pts.append(c + Vector2(cos(a), sin(a)) * r1)
		draw_colored_polygon(pts, col)


class Enemy:
	extends Node2D
	var type := "slime"
	var hp := 3
	var max_hp := 3
	var r := 11.0
	var sp := 55.0
	var atk := 1
	var sight := 210.0
	var vel := Vector2.ZERO
	var t := 0.0
	var flash := 0.0
	var wa := 0.0
	var wt := 0.0
	var idle := false
	var fade := 1.0
	var sub := false
	var spawn := 0.0
	var dying := -1.0
	var coin_mul := 1.0
	var last_ph := 0.0
	var target := Vector2.ZERO
	# zindan ve boss
	var dung := false
	var elite := false
	var room := -1
	var mode := ""
	var mt := 0.0
	var phase := 1
	var arm := 0.0
	var wave_n := 0
	# özel saldırı: "" yok, wind işaret, go saldırı, rest dinlenme, stun sersem
	var st := ""
	var st_t := 0.0
	var st_d := 1.0
	var aim := Vector2.RIGHT
	var go := 0.0
	var cd := 1.0
	var side := 1.0
	var kb_n := 0.0

	func _process(_dt: float) -> void:
		if dying >= 0.0:
			if type == "boss":
				var q := clampf(dying / 2.2, 0.0, 1.0)
				position.x += sin(dying * 60.0) * 1.2
				scale = Vector2(1.0 + q * 0.15, maxf(0.05, 1.0 - q * q * 0.6))
				modulate.a = 1.0 - maxf(0.0, (q - 0.65) / 0.35)
			else:
				var p := clampf(dying / 0.4, 0.0, 1.0)
				scale = Vector2(1.0 + p * 0.7, maxf(0.05, 1.0 - p * 0.85))
				modulate.a = 1.0 - p
		elif spawn < 1.0:
			if type == "shadow" or type == "bat":
				modulate.a = spawn
			elif type == "golem":
				scale = Vector2(1, clampf(spawn * 1.2, 0.05, 1.0))
			else:
				var c1 := 1.70158
				var s := maxf(0.02, 1.0 + (c1 + 1.0) * pow(spawn - 1.0, 3.0) + c1 * pow(spawn - 1.0, 2.0))
				scale = Vector2(s, s)
		else:
			scale = Vector2.ONE * (1.25 if elite else 1.0)
			modulate.a = fade
		if DU.on_screen(self):
			queue_redraw()

	func _draw() -> void:
		var fl := flash > 0.0 or dying >= 0.0
		if elite and dying < 0.0:
			var gp := 0.5 + 0.5 * sin(t * 4.0)
			DU.fe(self, 0, 1, r + 9.0, (r + 9.0) * 0.38, Color(1, 0.8, 0.2, 0.22 + 0.12 * gp))
			draw_polyline(DU.ell(0, 1, r + 7.0 + gp * 2.0, (r + 7.0) * 0.38), Color(1, 0.86, 0.3, 0.8), 1.6, true)
			for k in 3:
				var a := t * 2.0 + k * TAU / 3.0
				DU.fc(self, cos(a) * (r + 6.0), -r - 8.0 + sin(a * 1.3) * 6.0, 1.6, Color(1, 0.92, 0.5, 0.9))
		if dying < 0.0 and st == "wind":
			_warn()
		if type == "boar":
			_draw_boar(fl)
		elif type == "slime":
			var hop := 0.0 if sub else maxf(0.0, sin(t * 7.0))
			if st == "wind":
				hop = -0.5   # sıçramadan önce yere yapışır
			elif st == "go":
				hop = sin(clampf(1.0 - st_t / st_d, 0.0, 1.0) * PI) * 2.6
			var y := -maxf(hop, 0.0) * 8.0
			var hs := minf(hop, 1.0)
			var sx := 1.0 + (1.0 - hs) * 0.14 - hs * 0.06
			var sy := 0.8 + hs * 0.2
			var cy := y - r * sy * 0.78
			if not sub:
				DU.fe(self, 1, 1, r * 0.9, r * 0.33, Color(0.055, 0.1, 0.16, 0.22))
			var body := DU.ell(0, cy, r * sx, r * sy, 0.0, 22)
			var q := body.duplicate()
			q.append(body[0])
			draw_polyline(q, Color("123018"), 2.6, true)
			var cols := PackedColorArray()
			for i in body.size():
				var k := clampf((body[i].y - (cy - r * sy)) / (2.0 * r * sy) + (body[i].x + r) / (6.0 * r), 0.0, 1.0)
				cols.append(Color.WHITE if fl else Color("b4f7a2").lerp(Color("2f8c37"), k))
			draw_polygon(body, cols)
			if not fl:
				DU.fe(self, 0, cy, r * sx * 0.7, r * sy * 0.6, Color(0.35, 0.77, 0.33, 0.55))
			DU.fe(self, -r * 0.38, cy - r * 0.42, r * 0.32, r * 0.18, Color(1, 1, 1, 0.75), -0.5)
			var a := (target - position).angle()
			var lx := cos(a) * 1.4
			var ly := sin(a) * 0.8
			for s in [-1.0, 1.0]:
				DU.fe(self, s * 3.6 + lx, cy + 0.5 + ly, 1.9, 2.6, Color("12301a"))
				DU.fc(self, s * 3.6 + lx + 0.6, cy - 0.5 + ly, 0.7, Color.WHITE)
			draw_arc(Vector2(lx, cy + 3.5 + ly), 2.0, 0.3, PI - 0.3, 6, Color("12301a"), 1.1, true)
			if sub:
				DU.fe(self, 0, -2, r + 3, (r + 3) * 0.35, Color(0.27, 0.66, 0.8, 0.8))
				draw_polyline(DU.ell(0, -3, r + 3, (r + 3) * 0.35), Color(1, 1, 1, 0.5), 1.2, true)
		elif type == "bat":
			_draw_bat(fl)
		elif type == "boss":
			_draw_boss(fl)
		elif type == "shadow":
			var y := -14.0 + sin(t * 3.0) * 3.0
			var pts := PackedVector2Array()
			for i in 9:
				var aa := PI + PI * i / 8.0
				pts.append(Vector2(cos(aa) * 12.0, y - 4.0 + sin(aa) * 12.0))
			for i in 5:
				pts.append(Vector2(12.0 - i * 6.0, y + 11.0 + (-4.0 if i % 2 else 0.0) + sin(t * 8.0 + i) * 1.6))
			if st == "go":
				# hızlanırken arkasında iz bırakır
				for k in 3:
					var bq := -aim * (10.0 + k * 11.0)
					DU.fe(self, bq.x, bq.y + y, 11.0 - k * 2.0, 12.0 - k * 2.0, Color(0.42, 0.24, 0.8, 0.3 - k * 0.08))
			DU.fc(self, 0, y - 2, 22, Color(0.55, 0.31, 1.0, 0.12))
			var q := pts.duplicate()
			q.append(pts[0])
			draw_polyline(q, Color("0d0618"), 2.6, true)
			var cols := PackedColorArray()
			for p in pts:
				cols.append(Color.WHITE if fl else Color("6a3cc0").lerp(Color("1e0f3a"), clampf((p.y - (y - 16.0)) / 28.0, 0.0, 1.0)))
			draw_polygon(pts, cols)
			DU.fe(self, -4, y - 10, 3.5, 2, Color(1, 1, 1, 0.25), -0.5)
			DU.fc(self, -4, y - 4, 4.5, Color(1, 0.3, 0.43, 0.35))
			DU.fc(self, 4, y - 4, 4.5, Color(1, 0.3, 0.43, 0.35))
			DU.fe(self, -4, y - 4, 2.4, 3, Color("ff4d6d"))
			DU.fe(self, 4, y - 4, 2.4, 3, Color("ff4d6d"))
		else:
			var sw := sin(t * 4.0) * 1.5
			var up := 0.0
			if st == "wind":
				up = minf(1.0, (1.0 - st_t / st_d) * 1.6) * 16.0
				sw = 0.0
			elif st == "go" or st == "rest":
				sw = 0.0
			var B := Color.WHITE if fl else Color("959aa2")
			var B2 := Color.WHITE if fl else Color("adb1b8")
			DU.fe(self, 1, 2, 17, 5.5, Color(0.055, 0.1, 0.16, 0.25))
			DU.shapes(self, [["r", -10, -4 + sw, 8, 11, 2, B], ["r", 2, -4 - sw, 8, 11, 2, B],
				["r", -21, -27 - sw - up, 8, 18, 3, B], ["r", 13, -27 + sw - up, 8, 18, 3, B],
				["r", -15, -30, 30, 27, 7, B2], ["r", -10, -42, 20, 15, 5, B2]], 2.8, Color("24232b"))
			DU.fe(self, -6, -27, 7, 3, Color("6dbf5a"))
			DU.fe(self, 8, -39, 4.5, 2, Color("6dbf5a"))
			DU.frr(self, -13, -28, 26, 4, 2, Color(1, 1, 1, 0.2))
			draw_polyline(PackedVector2Array([Vector2(-5, -18), Vector2(0, -12), Vector2(5, -18)]), Color("5ff2ff"), 1.6, true)
			DU.fc(self, 0, -15, 7, Color(0.37, 0.95, 1.0, 0.15))
			DU.frr(self, -6, -37, 4, 3, 1, Color("5ff2ff"))
			DU.frr(self, 2, -37, 4, 3, 1, Color("5ff2ff"))
		if st == "stun" and dying < 0.0:
			# sersem: başının çevresinde dönen yıldızlar
			var sy2 := -112.0 if type == "boss" else -34.0
			for k in 3:
				var sa := t * 5.0 + k * TAU / 3.0
				DU.fc(self, cos(sa) * (26.0 if type == "boss" else 13.0), sy2 + sin(sa) * 4.0, 3.2 if type == "boss" else 2.2, Color("ffe27a"))
		if hp < max_hp and dying < 0.0 and type != "boss":
			var w := r * 2.0 + 8.0
			var yy := -52.0 if type == "golem" else (-36.0 if type == "shadow" else (-42.0 if type == "bat" else (-38.0 if type == "boar" else -(r * 2.0 + 12.0))))
			DU.frr(self, -w / 2.0 - 1.5, yy - 1.5, w + 3.0, 7, 3.5, DU.OUT)
			DU.frr(self, -w / 2.0, yy, maxf(2.0, w * hp / max_hp), 4, 2, Color("ffc933") if elite else Color("ff5b6b"))


	## Saldırı işareti: golemde yerde büyüyen çember, ötekilerde saldıracağı yönü gösteren iz
	func _warn() -> void:
		var q := clampf(1.0 - st_t / maxf(st_d, 0.01), 0.0, 1.0)
		var c := Color(1.0, 0.32, 0.25, 0.16 + 0.22 * q)
		if type == "golem":
			DU.fe(self, 0, 0, 74.0, 52.0, Color(1.0, 0.3, 0.22, 0.12))
			DU.fe(self, 0, 0, 74.0 * q, 52.0 * q, c)
			draw_polyline(DU.ell(0, 0, 74.0, 52.0), Color(1.0, 0.45, 0.35, 0.75), 2.0, true)
			return
		var ln: float = {"boar": 230.0, "boss": 300.0, "slime": 95.0, "shadow": 120.0, "bat": 120.0}.get(type, 100.0)
		var w: float = 24.0 if type == "boss" else (12.0 if type == "boar" else 7.0)
		var n := Vector2(-aim.y, aim.x) * w
		var a := aim * (r + 4.0)
		var b := aim * (r + 4.0 + ln * (0.35 + 0.65 * q))
		draw_colored_polygon(PackedVector2Array([a - n * 0.7, a + n * 0.7, b + n, b + aim * w * 1.4, b - n]), c)

	## Yaban domuzu: iri gövde, sivri dişler; toslamadan önce yeri eşeler
	func _draw_boar(fl: bool) -> void:
		var f := -1.0 if (aim.x if st != "" else (target - position).x) < 0.0 else 1.0
		var run := t * (22.0 if st == "go" else 9.0)
		var leg := 0.0 if st == "wind" or st == "stun" else sin(run) * 3.0
		var dip := 0.0
		if st == "wind":
			dip = 3.0 + sin(t * 30.0) * 0.8
		elif st == "go":
			dip = 3.0
		var bob := absf(sin(run)) * 1.6 if st != "wind" and st != "stun" else 0.0
		var B := Color.WHITE if fl else Color("7a5236")
		var B2 := Color.WHITE if fl else Color("6a4429")
		var L := Color.WHITE if fl else Color("4a2f1d")
		var oc := Color("20120a")
		DU.fe(self, 1, 1, 18, 6, Color(0.05, 0.08, 0.1, 0.27))
		draw_set_transform(Vector2(0, -bob), 0.0, Vector2(f, 1))
		var scrape := absf(sin(t * 14.0)) * 5.0 if st == "wind" else 0.0
		DU.shapes(self, [["r", -12 - leg, -8, 5, 9, 2, L], ["r", -4 + leg, -8, 5, 9, 2, L], ["r", 5 - leg, -8, 5, 9, 2, L], ["r", 11 + leg - scrape, -8, 5, 9, 2, L]], 1.8, oc)
		draw_polyline(DU.v2([-17, -17, -21, -20, -19, -23]), oc, 2.4, true)
		DU.shapes(self, [["e", -1, -15, 17, 11, 0.0, B], ["e", 13, -13 + dip, 9.5, 8.5, 0.0, B2]], 2.4, oc)
		# sırt kılları
		for k in 7:
			var hx := -13.0 + k * 4.0
			var hy := -24.5 - sin((k + 0.5) / 7.0 * PI) * 2.0
			DU.fp(self, [hx - 2.4, hy + 3.0, hx - 1.5, hy - 3.5, hx + 2.4, hy + 2.6], Color.WHITE if fl else Color("3a2415"))
		if not fl:
			DU.fe(self, -3, -19, 11, 4, Color(1, 1, 1, 0.1))
			DU.fe(self, -1, -8.5, 13, 3.4, Color(0.95, 0.8, 0.6, 0.16))
		# kulak, burun, diş, göz
		DU.fp(self, [7, -20 + dip, 6, -27 + dip, 12, -21 + dip], Color.WHITE if fl else Color("5a3822"))
		DU.shapes(self, [["e", 22, -11 + dip, 3.6, 4.4, 0.0, Color.WHITE if fl else Color("c98f78")]], 1.8, oc)
		DU.fc(self, 22.6, -12.2 + dip, 0.8, oc)
		DU.fc(self, 22.6, -9.8 + dip, 0.8, oc)
		DU.fp(self, [16, -8 + dip, 20, -7 + dip, 22.5, -14.5 + dip, 18, -9.5 + dip], Color("fff6dc"))
		var ec := Color("ff4a3a") if st == "wind" or st == "go" else Color("1a0e08")
		DU.fc(self, 13.5, -16 + dip, 1.9, ec)
		draw_line(Vector2(10.5, -19.5 + dip), Vector2(16, -17.6 + dip), oc, 1.7, true)
		draw_set_transform(Vector2.ZERO)

	func _draw_bat(fl: bool) -> void:
		var y := -22.0 + sin(t * 6.0) * 3.0
		DU.fe(self, 0, 1, 7, 2.5, Color(0.02, 0.03, 0.06, 0.28))
		var f := sin(t * 22.0)
		var wy := f * 7.0
		var col := Color.WHITE if fl else Color("4a3560")
		var oc := Color("120a1c")
		for s in [-1.0, 1.0]:
			var sx: float = s
			var w := PackedVector2Array([Vector2(sx * 3, y - 2), Vector2(sx * 11, y - 8 - wy), Vector2(sx * 19, y - 4 - wy * 1.2),
				Vector2(sx * 16, y + 1 - wy * 0.6), Vector2(sx * 12, y - 1 - wy * 0.4), Vector2(sx * 8, y + 3), Vector2(sx * 3, y + 3)])
			var q := w.duplicate()
			q.append(w[0])
			draw_polyline(q, oc, 2.0, true)
			draw_colored_polygon(w, col if fl else Color("35264a"))
			draw_line(Vector2(sx * 4, y), Vector2(sx * 11, y - 7 - wy), Color(1, 1, 1, 0.12), 1.0, true)
		DU.shapes(self, [["e", 0, y, 5.5, 6.5, 0.0, col]], 2.0, oc)
		DU.fp(self, [-4.5, y - 4, -3.5, y - 10, -1.5, y - 5], col)
		DU.fp(self, [4.5, y - 4, 3.5, y - 10, 1.5, y - 5], col)
		DU.fc(self, -2.0, y - 1.5, 1.4, Color("ff4d6d"))
		DU.fc(self, 2.0, y - 1.5, 1.4, Color("ff4d6d"))
		DU.fp(self, [-1.2, y + 2, -0.4, y + 4, 0.2, y + 2], Color.WHITE)

	## Kadim Muhafız: kristalli dev golem (2 kat büyük)
	func _draw_boss(fl: bool) -> void:
		var sleep := mode == "sleep"
		var br := sin(t * (1.4 if sleep else 4.0))
		DU.fe(self, 2, 3, 44, 13, Color(0.03, 0.04, 0.08, 0.38))
		var cc: Color = [Color("5ff2ff"), Color("5ff2ff"), Color("ff5a4a"), Color("ffb02e")][clampi(phase, 0, 3)]
		if sleep:
			cc = Color("3a5a66")
		var B := Color.WHITE if fl else Color("7d8490")
		var B2 := Color.WHITE if fl else Color("969ca7")
		var st := 0.0 if (sleep or mode != "walk") else br * 1.6
		var raise := arm * 14.0
		draw_set_transform(Vector2(0, 3.0 if sleep else 0.0), 0.0, Vector2(2.0, 2.0))
		DU.shapes(self, [["r", -11, -5 + st, 9, 12, 2, B], ["r", 2, -5 - st, 9, 12, 2, B],
			["r", -23, -28 - st - raise, 9, 20, 3, B], ["r", 14, -28 + st - raise, 9, 20, 3, B],
			["r", -16, -31, 32, 28, 7, B2], ["r", -10, -44 + br * 0.6, 20, 15, 5, B2]], 2.0, Color("1c1b22"))
		DU.fp(self, [-14, -31, -18, -40, -11, -33], cc)
		DU.fp(self, [-9, -32, -10, -42, -5, -33], cc)
		DU.fp(self, [10, -32, 15, -41, 13, -32], cc)
		DU.fp(self, [-4, -44 + br * 0.6, 0, -52 + br * 0.6, 4, -44 + br * 0.6], cc)
		DU.fe(self, -7, -28, 7, 3, Color("6dbf5a"))
		DU.fe(self, 9, -41, 4.5, 2, Color("6dbf5a"))
		DU.frr(self, -14, -29, 28, 4, 2, Color(1, 1, 1, 0.18))
		DU.fc(self, -19, -10 - raise, 4.5, Color("5f6570") if not fl else Color.WHITE)
		DU.fc(self, 18, -10 - raise, 4.5, Color("5f6570") if not fl else Color.WHITE)
		if sleep:
			draw_line(Vector2(-7, -36), Vector2(-3, -36), Color("1c1b22"), 1.4)
			draw_line(Vector2(3, -36), Vector2(7, -36), Color("1c1b22"), 1.4)
		else:
			DU.frr(self, -7, -38, 4.5, 3.5, 1, cc)
			DU.frr(self, 2.5, -38, 4.5, 3.5, 1, cc)
			draw_polyline(PackedVector2Array([Vector2(-6, -19), Vector2(-2, -14), Vector2(2, -19), Vector2(6, -14)]), cc, 1.4, true)
		DU.fc(self, 0, -16, 6, Color(cc.r, cc.g, cc.b, 0.25))
		draw_set_transform(Vector2.ZERO)


class Npc:
	extends Node2D
	var id := "muhtar"
	var pal: Dictionary
	var face := PI / 2.0
	var wave := false
	var arm_a := -99.0
	var badge := 0   # 0 yok, 1 görev (!), 2 hazır (✓)
	var time := 0.0

	func _process(dt: float) -> void:
		time += dt
		if DU.on_screen(self):
			queue_redraw()

	func _draw() -> void:
		var o := {"pal": pal, "dir": face, "walk": 0.0, "moving": false, "time": time + position.x * 0.01, "wave": wave}
		if arm_a > -90.0:
			o["arm_a"] = arm_a
		DU.fe(self, 1, 1, 9, 3.3, Color(0.055, 0.1, 0.16, 0.22))
		CD.draw(self, Transform2D.IDENTITY, o)
		if badge > 0:
			var by := -54.0 + sin(time * 4.0) * 2.5
			DU.shapes(self, [["c", 0, by, 9.5, Color("3fbf5f") if badge == 2 else Color("ffc933")]], 2.6)
			DU.fc(self, -3, by - 3, 2.5, Color(1, 1, 1, 0.4))
			if badge == 2:
				draw_polyline(PackedVector2Array([Vector2(-4, by), Vector2(-1, by + 3), Vector2(4.5, by - 3.5)]), Color.WHITE, 2.4, true)
			else:
				draw_line(Vector2(0, by - 5), Vector2(0, by + 1), Color.WHITE, 2.6, true)
				DU.fc(self, 0, by + 4.2, 1.4, Color.WHITE)
		if id == "tuccar":
			var cy := -78.0 + sin(time * 3.0) * 2.0
			DU.shapes(self, [["c", 28, cy, 8, Color("e0a82e")]], 2.0)
			DU.fc(self, 28, cy, 5.8, Color("ffd34d"))
			draw_rect(Rect2(27, cy - 3.5, 2, 7), Color("e0a82e"))


class Item:
	extends Node2D
	var kind := "coin"
	var val := 1
	var vel := Vector2.ZERO
	var t := 0.0

	func _process(_dt: float) -> void:
		if DU.on_screen(self):
			queue_redraw()

	func _draw() -> void:
		var y := -5.0 - absf(sin(t * 5.0)) * 3.0
		DU.fe(self, 0, 1, 4.5, 1.8, Color(0, 0, 0, 0.2))
		if kind == "coin":
			var sq := absf(cos(t * 4.0))
			DU.shapes(self, [["e", 0, y, 5.2 * sq + 0.8, 5.2, 0.0, Color("f2b830")]], 2.0)
			DU.fe(self, 0, y, 3.3 * sq + 0.4, 3.4, Color("ffdf6e"))
		elif kind == "heart":
			var hp := DU.heart(0, y - 1, 15)
			var q := hp.duplicate()
			q.append(hp[0])
			draw_polyline(q, Color("4a0d16"), 2.0, true)
			draw_colored_polygon(hp, Color("ff5b6b"))
			DU.fc(self, -2.2, y - 3.2, 1.3, Color(1, 1, 1, 0.7))
		elif kind == "gel":
			DU.shapes(self, [["e", 0, y, 5.5, 4.8, 0.0, Color("7fe07a")]], 2.0)
			DU.fc(self, -1.6, y - 1.6, 1.4, Color("e0ffd9"))
		else:
			DU.shapes(self, [["e", 0, y, 5.5, 4.2, 0.0, Color("9a9ca1")]], 2.0)
			DU.fe(self, -1.5, y - 1.5, 2, 1.2, Color("c8cacf"))
