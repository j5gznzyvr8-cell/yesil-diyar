extends RefCounted
## Karakter ve silah çizimi (oyuncu, köylüler). Ayaklar (0,0) noktasında.

const DU = preload("res://du.gd")

const WEAPONS := [
	{"name": "Tahta Kılıç", "type": "sword", "dmg": 1, "cd": 0.36, "range": 24.0, "price": 0, "blade": "d9b48a", "hilt": "8a5a30"},
	{"name": "Demir Kılıç", "type": "sword", "dmg": 2, "cd": 0.36, "range": 26.0, "price": 50, "blade": "e9eef4", "hilt": "5a3a1e"},
	{"name": "Savaş Baltası", "type": "axe", "dmg": 3, "cd": 0.52, "range": 26.0, "price": 110, "blade": "cfd5dc", "hilt": "7a4a26"},
	{"name": "Gümüş Mızrak", "type": "spear", "dmg": 2, "cd": 0.30, "range": 40.0, "price": 150, "blade": "e6f0ff", "hilt": "6b4426"},
	{"name": "Kristal Kılıç", "type": "sword", "dmg": 4, "cd": 0.32, "range": 28.0, "price": 280, "blade": "9fe9ff", "hilt": "3a5a9a", "glow": "78e6ff"},
	{"name": "Ejder Kılıcı", "type": "sword", "dmg": 6, "cd": 0.30, "range": 30.0, "price": 550, "blade": "ffb347", "hilt": "7a1f1f", "glow": "ff7828"},
]


static func make_pal(d: Dictionary) -> Dictionary:
	var p := {}
	p["skin"] = Color(d.get("skin", "f2c8a0"))
	p["hair"] = Color(d.get("hair", "5a3a1e"))
	p["hairD"] = DU.shade(p["hair"], -0.3)
	p["shirt"] = Color(d.get("shirt", "2f6fd1"))
	p["shirtD"] = DU.shade(p["shirt"], -0.22)
	p["pants"] = Color(d.get("pants", "3b3446"))
	p["pantsD"] = DU.shade(p["pants"], -0.25)
	p["boots"] = Color(d.get("boots", "4a3222"))
	p["cape"] = Color(d["cape"]) if d.has("cape") else null
	p["capeD"] = DU.shade(Color(d["cape"]), -0.25) if d.has("cape") else null
	p["hat"] = Color(d["hat"]) if d.has("hat") else null
	p["stache"] = d.get("stache", false)
	p["beard"] = d.get("beard", false)
	p["crazy"] = d.get("crazy", false)   # Ömrüye: dik örgüler, etek, şaşkın gözler
	return p


static func arm(L: Array, sx: float, sy: float, ang: float, col: Color, skin: Color, ln: float = 9.5) -> Vector2:
	var e := Vector2(sx + cos(ang) * ln, sy + sin(ang) * ln)
	var nx := -sin(ang) * 2.1
	var ny := cos(ang) * 2.1
	L.append(["c", sx, sy, 2.2, col])
	L.append(["p", PackedVector2Array([Vector2(sx + nx, sy + ny), Vector2(e.x + nx, e.y + ny), Vector2(e.x - nx, e.y - ny), Vector2(sx - nx, sy - ny)]), col])
	L.append(["c", e.x, e.y, 2.3, skin])
	return e


## Silahı (hx,hy) noktasından ang yönünde çizer
static func weapon(ci: CanvasItem, base: Transform2D, hx: float, hy: float, ang: float, wp: Dictionary, s: float = 1.0) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(ang, Vector2(s, s), 0.0, Vector2(hx, hy)))
	var blade := Color(wp["blade"])
	var hilt := Color(wp["hilt"])
	if wp.has("glow"):
		var g := Color(wp["glow"])
		g.a = 0.35
		ci.draw_line(Vector2(3, 0), Vector2(32 if wp["type"] == "spear" else 21, 0), g, 7.0, true)
	match wp["type"]:
		"axe":
			DU.shapes(ci, [["r", -6, -1.5, 27, 3, 1.4, hilt], ["p", DU.v2([14, -2, 18, -9, 24, -7.5, 22.5, 0, 24, 7.5, 18, 9, 14, 2]), blade]], 2.2)
			DU.fp(ci, [20, -6.8, 23, -6, 21.6, 0, 23, 6, 20, 6.8, 20.2, 0], Color(1, 1, 1, 0.55))
		"spear":
			DU.shapes(ci, [["r", -12, -1.3, 38, 2.6, 1.2, hilt], ["p", DU.v2([24, -3.2, 34, 0, 24, 3.2, 22, 0]), blade]], 2.2)
			DU.fp(ci, [24.5, -1.8, 32, 0, 24.5, 0.2], Color(1, 1, 1, 0.65))
			DU.frr(ci, 20.5, -2.4, 2.4, 4.8, 1, Color("c23b3b"))
		_:
			DU.shapes(ci, [["r", -6, -1.4, 7, 2.8, 1.2, hilt], ["r", -0.8, -5, 2.4, 10, 1.2, Color("e8c15a")], ["p", DU.v2([1.4, -1.9, 18.5, -1.7, 22, 0, 18.5, 1.7, 1.4, 1.9]), blade]], 2.2)
			DU.fp(ci, [2, -0.6, 18.5, -0.5, 21, 0, 2, 0.2], Color(1, 1, 1, 0.65))
			DU.fc(ci, -6.5, 0, 1.9, Color("e8c15a"))
	ci.draw_set_transform_matrix(base)


## o: pal, dir, walk, moving, tilt, s, alpha(çizen düğümün modulate'i ile), weapon, no_arm, wave, arm_a, sub, time
static func draw(ci: CanvasItem, base: Transform2D, o: Dictionary) -> void:
	var C: Dictionary = o["pal"]
	var dir: float = o["dir"]
	var rt: float = o.get("time", 0.0)
	var fx := cos(dir)
	var fy := sin(dir)
	var view := 0 if fy > 0.5 else (2 if fy < -0.5 else 1)
	var flip := -1.0 if (view == 1 and fx < 0.0) else 1.0
	var mv := 1.0 if o.get("moving", false) else 0.0
	var walk: float = o.get("walk", 0.0)
	var sw := sin(walk) * mv
	var breath := sin(rt * 2.2 + base.origin.x * 0.1)
	var by := -(absf(cos(walk)) * 1.6 if mv > 0.0 else (breath + 1.0) * 0.45)
	var sc: float = o.get("s", 1.0)
	var tr := base * Transform2D(float(o.get("tilt", 0.0)), Vector2(flip * sc, sc), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(tr)
	var L: Array = []
	var cs := sin(rt * 5.0 + base.origin.x) * 0.8 + mv * 2.0
	var cape = C["cape"]
	if cape != null and view == 0:
		L.append(["p", DU.v2([-7, -19 + by, 7, -19 + by, 9.5, -6, -9.5, -6]), C["capeD"]])
	if cape != null and view == 1:
		L.append(["p", DU.v2([-4, -20 + by, 3, -20 + by, -7 - cs, -5, -13 - cs, -7]), cape])
	if view == 1:
		var a := sw * 3.4
		L.append(["r", -2.2 - a, -10, 4.6, 10, 2, C["pantsD"]])
		L.append(["r", -2.4 - a, -3.6, 6, 3.8, 1.6, C["boots"]])
		L.append(["r", -2.2 + a, -10, 4.6, 10, 2, C["pants"]])
		L.append(["r", -2.4 + a, -3.6, 6, 3.8, 1.6, C["boots"]])
	else:
		var l1 := minf(0.0, -sw * 2.0)
		var l2 := minf(0.0, sw * 2.0)
		L.append(["r", -5.2, -10 + l1, 4.5, 10, 2, C["pants"]])
		L.append(["r", 0.7, -10 + l2, 4.5, 10, 2, C["pants"]])
		L.append(["r", -5.6, -3.8 + l1, 5.2, 3.8, 1.6, C["boots"]])
		L.append(["r", 0.4, -3.8 + l2, 5.2, 3.8, 1.6, C["boots"]])
	var crazy: bool = C["crazy"]
	if crazy:
		var pg := sin(rt * 6.0) * 0.12 + mv * sin(walk) * 0.25
		if view == 1:
			L.append(["e", -11.5, -31 + by, 6.4, 3.3, 0.45 + pg, C["hair"]])
			L.append(["c", -7.6, -32 + by, 2.0, Color("ffd34d")])
		else:
			for s in [-1.0, 1.0]:
				L.append(["e", s * 12.2, -33 + by, 6.2, 3.3, -s * (0.5 + pg), C["hair"]])
				L.append(["c", s * 8.2, -31.5 + by, 2.0, Color("ffd34d")])
		L.append(["p", DU.v2([-6.5, -11 + by, 6.5, -11 + by, 9.5, -4.5, -9.5, -4.5]), C["shirtD"]])
	var hand := Vector2.INF
	var w_ang := 0.0
	var wp = o.get("weapon", null)
	var no_arm: bool = o.get("no_arm", false)
	var idle := 0.0 if mv > 0.0 else breath * 0.06
	if view == 1:
		arm(L, 0, -18 + by, PI / 2.0 - sw * 0.7, C["shirtD"], C["skin"])
	else:
		arm(L, -8.2, -18 + by, PI / 2.0 + 0.16 - sw * 0.35 + idle, C["shirtD"], C["skin"])
		if not no_arm:
			var ra := PI / 2.0 - 0.16 + sw * 0.35 - idle - (0.2 if wp != null else 0.0)
			if o.has("arm_a"):
				ra = o["arm_a"]
			if o.get("wave", false):
				ra = -PI / 2.0 + 0.55 + sin(rt * 11.0) * 0.4
			hand = arm(L, 8.2, -18 + by, ra, C["shirtD"], C["skin"])
			w_ang = PI / 2.0 - 0.8 + sw * 0.25
	L.append(["r", -7, -21 + by, 14, 13.5, 4.5, C["shirt"]])
	if view == 1 and not no_arm:
		hand = arm(L, 0.5, -18 + by, PI / 2.0 + sw * 0.7 - (0.4 if wp != null else 0.0), C["shirt"], C["skin"])
		w_ang = 0.75 + sw * 0.4
	if cape != null and view == 2:
		L.append(["p", DU.v2([-7.5, -20 + by, 7.5, -20 + by, 9.5 + cs * 0.4, -5, -9.5 + cs * 0.4, -5]), cape])
	var hx := 0.6 if view == 1 else 0.0
	L.append(["c", hx, -27.5 + by, 8.6, C["skin"]])
	if view == 0:
		L.append(["e", 0, -31.5 + by, 9.3, 6, 0.0, C["hair"]])
	elif view == 2:
		L.append(["c", 0, -28 + by, 8.9, C["hair"]])
	else:
		L.append(["e", -1.5, -31.5 + by, 8.8, 6.2, 0.0, C["hair"]])
		L.append(["r", -9.2, -31.5 + by, 6, 9.5, 3, C["hair"]])
	if C["beard"] and view == 0:
		L.append(["e", 0, -21.6 + by, 5.6, 3.9, 0.0, C["hair"]])
	if C["beard"] and view == 1:
		L.append(["e", hx + 3.4, -21.8 + by, 3.8, 3.6, 0.0, C["hair"]])
	var hat = C["hat"]
	if hat != null:
		L.append(["e", hx, -33.5 + by, 12.5, 3.8, 0.0, hat])
		L.append(["r", hx - 6.8, -42.5 + by, 13.6, 10, 3, hat])
	if wp != null and hand != Vector2.INF and view == 2:
		weapon(ci, tr, hand.x, hand.y, w_ang, wp, 0.85)
	DU.shapes(ci, L, 2.4)
	if wp != null and hand != Vector2.INF and view != 2:
		weapon(ci, tr, hand.x, hand.y, w_ang, wp, 0.85)
		DU.shapes(ci, [["c", hand.x, hand.y, 2.3, C["skin"]]], 2.0)
	# ayrıntılar
	if view != 2:
		DU.frr(ci, -7, -11.2 + by, 14, 2.4, 1, Color("5a3a1e"))
		DU.frr(ci, 2.0 if view == 1 else -1.5, -11.6 + by, 3, 3, 0.8, Color("e8c15a"))
		DU.frr(ci, 1.8, -20.5 + by, 5, 12.5, 3, Color(0, 0, 0, 0.12))
	if hat != null:
		DU.frr(ci, hx - 6.8, -36 + by, 13.6, 2.4, 1, Color("c23b3b"))
	var ey := -26.6 + by
	var blink := fmod(rt + base.origin.x * 0.37, 3.7) < 0.13
	var eye := Color("2a2230")
	if view == 0:
		for s in [-1.0, 1.0]:
			if crazy and not blink:
				# biri büyük biri küçük, fıldır fıldır gözler
				var big := 3.0 if s > 0.0 else 2.4
				DU.fc(ci, s * 3.3, ey, big + 0.5, eye)
				DU.fc(ci, s * 3.3, ey, big, Color.WHITE)
				DU.fc(ci, s * 3.3 + cos(rt * 3.1 * s) * 0.9, ey + sin(rt * 2.3) * 0.8, 1.15, eye)
			elif blink:
				DU.frr(ci, s * 3 - 1.4, ey - 0.3, 2.8, 1, 0.5, eye)
			else:
				DU.fe(ci, s * 3, ey, 1.3, 1.9, eye)
				DU.fc(ci, s * 3 + 0.4, ey - 0.8, 0.5, Color.WHITE)
			if not C["beard"]:
				DU.fc(ci, s * 5.3, ey + 2.8, 1.6, Color(1, 0.43, 0.43, 0.32))
		if hat == null:
			for s in [-4.5, -1.5, 1.5, 4.5]:
				DU.fc(ci, s, -33 + by, 2.4, C["hair"])
		if C["stache"] or C["beard"]:
			DU.fe(ci, 0, ey + 3.6, 3.4, 1.2, C["hairD"])
	elif view == 1:
		if blink:
			DU.frr(ci, hx + 3.2, ey - 0.3, 2.4, 1, 0.5, eye)
		else:
			DU.fe(ci, hx + 4.4, ey, 1.2, 1.8, eye)
			DU.fc(ci, hx + 4.8, ey - 0.8, 0.45, Color.WHITE)
		if not C["beard"]:
			DU.fc(ci, hx + 3.6, ey + 2.8, 1.5, Color(1, 0.43, 0.43, 0.32))
		if C["stache"] or C["beard"]:
			DU.fe(ci, hx + 5.5, ey + 3.6, 2.4, 1, C["hairD"])
	ci.draw_set_transform_matrix(base)
	if o.get("sub", false):
		DU.fe(ci, 0, -3, 12, 4.5, Color(0.27, 0.66, 0.8, 0.85))
		ci.draw_polyline(DU.ell(0, -4, 11 + sin(rt * 6.0) * 0.8, 3.9), Color(1, 1, 1, 0.55), 1.3, true)
