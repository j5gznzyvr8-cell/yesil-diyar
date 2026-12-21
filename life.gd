extends Node2D
## Canlı dünya: kuş sürüleri (yerde gölgeleriyle), kelebekler, ateş böcekleri,
## sudan zıplayan balıklar, ormanda düşen yapraklar ve gece ışık haleleri.
## Bu düğüm havadaki şeyleri çizer (z 15); "ground" yerdekileri, "glow" ise
## gece karartmasından etkilenmeyen ışıltıları çizer.

const DU = preload("res://du.gd")
const WorldS = preload("res://world.gd")

var main
var ground
var glow
var birds: Array = []
var flies: Array = []
var leaves: Array = []
var fish: Array = []
var bird_t := 8.0
var t := 0.0


func _ready() -> void:
	z_index = 15
	ground = Ground.new()
	ground.life = self
	ground.z_index = -4
	ground.z_as_relative = false
	add_child(ground)


func _rf(a: float, b: float) -> float:
	return randf_range(a, b)


func update(dt: float) -> void:
	t += dt
	var pp: Vector2 = main.player.position
	var dark: float = main.darkness()
	var mul: float = main.fx.mul
	var rain: float = main.rain
	# kuş sürüleri
	bird_t -= dt
	if bird_t <= 0.0 and dark < 0.4:
		bird_t = _rf(16.0, 32.0)
		var a := randf() * TAU
		var start := pp + Vector2(cos(a), sin(a)) * 620.0
		var dir := (pp + Vector2(_rf(-150, 150), _rf(-150, 150)) - start).normalized()
		var n := randi_range(4, 7)
		var off: Array = []
		for i in n:
			off.append(Vector2(-absf(i - n / 2.0) * 14.0, (i - n / 2.0) * 13.0) + Vector2(_rf(-4, 4), _rf(-4, 4)))
		birds.append({"p": start, "v": dir * _rf(95, 130), "off": off, "ph": randf() * 6.0})
	for b in birds:
		b["p"] = b["p"] + b["v"] * dt
	birds = birds.filter(func(b): return b["p"].distance_to(pp) < 900.0)
	# kelebek / ateş böceği
	var night: bool = dark > 0.35
	var want := int((14 if night else 6) * mul) if rain < 0.3 else 0
	var have := 0
	for f in flies:
		if f["k"] == (1 if night else 0):
			have += 1
	if have < want and randf() < dt * 3.0:
		var a := randf() * TAU
		var p := pp + Vector2(cos(a), sin(a)) * _rf(80, 300)
		var b: int = main.world.biome(floori(p.x / 32.0), floori(p.y / 32.0))
		if b == 3 or b == 4 or (night and b == 5):
			var cols := [Color("ffd23a"), Color("ff8fc8"), Color("8fd0ff"), Color("ffffff"), Color("ff9a3c")]
			flies.append({"p": p, "v": Vector2.ZERO, "k": 1 if night else 0, "life": _rf(10, 20), "age": 0.0, "c": cols[randi() % 5], "ph": randf() * 6.0, "h": _rf(10, 26)})
	for f in flies:
		f["age"] += dt
		f["life"] -= dt
		var wa: float = f["ph"] + t * (0.9 if f["k"] == 1 else 1.6)
		var tgt := Vector2(cos(wa * 1.3) + sin(wa * 0.7), sin(wa) + cos(wa * 0.6)) * (22.0 if f["k"] == 1 else 40.0)
		f["v"] = f["v"].lerp(tgt, minf(1.0, dt * 1.5))
		f["p"] = f["p"] + f["v"] * dt
	flies = flies.filter(func(f): return f["life"] > 0.0 and f["p"].distance_to(pp) < 480.0 and (f["k"] == 1) == night)
	# yapraklar (ormanda)
	var pb: int = main.world.biome(floori(pp.x / 32.0), floori(pp.y / 32.0))
	if pb == 4 and randf() < dt * 2.5 * mul:
		var lc := [Color("5aa03e"), Color("8cc152"), Color("c9a23a")]
		leaves.append({"p": pp + Vector2(_rf(-220, 220), _rf(-260, 120)), "life": _rf(2.5, 4.0), "ph": randf() * 6.0, "c": lc[randi() % 3], "h": _rf(30, 60)})
	for l in leaves:
		l["life"] -= dt
		l["h"] = maxf(0.0, l["h"] - dt * 18.0)
		l["p"] = l["p"] + Vector2(sin(t * 2.0 + l["ph"]) * 22.0 + 8.0, 4.0) * dt
	leaves = leaves.filter(func(l): return l["life"] > 0.0)
	# balıklar
	if randf() < dt * 0.5 and fish.size() < 3:
		var a := randf() * TAU
		var p := pp + Vector2(cos(a), sin(a)) * _rf(60, 320)
		var e: float = main.world.elev(p.x / 32.0, p.y / 32.0)
		if e < WorldS.E_SHAL - 0.02:
			var d := Vector2(cos(randf() * TAU), 0.0) * _rf(26, 40)
			fish.append({"p0": p, "p1": p + d, "t": 0.0, "dur": _rf(0.7, 0.95), "s": false})
			main.snd.play("balik", p, -8.0, 0.15)
			main.ground_fx.ring(p, 14.0, Color.WHITE, 0.6, 1.4)
	for f in fish:
		f["t"] += dt
		if not f["s"] and f["t"] >= f["dur"]:
			f["s"] = true
			main.ground_fx.ring(f["p1"], 18.0, Color.WHITE, 0.7, 1.6)
			main.snd.play("balik", f["p1"], -4.0, 0.15)
			main.fx.burst(f["p1"] + Vector2(0, -2), Color(0.85, 0.95, 1.0, 0.8), 4, 50.0)
	fish = fish.filter(func(f): return f["t"] < f["dur"] + 0.1)
	queue_redraw()
	ground.queue_redraw()
	if glow != null:
		glow.queue_redraw()


func _draw() -> void:
	# kuşlar
	for b in birds:
		var v: Vector2 = b["v"]
		var ang := v.angle()
		var i := 0
		for o in b["off"]:
			var q: Vector2 = b["p"] + Vector2(o).rotated(ang)
			var fl := sin(t * 11.0 + b["ph"] + i * 0.9)
			var side := Vector2(-sin(ang), cos(ang))
			var fwd := Vector2(cos(ang), sin(ang))
			var w1 := q - fwd * 3.0 + side * 8.0 + Vector2(0, -fl * 4.0)
			var w2 := q - fwd * 3.0 - side * 8.0 + Vector2(0, -fl * 4.0)
			draw_polyline(PackedVector2Array([w1, q, w2]), Color(0.16, 0.15, 0.2, 0.95), 2.2, true)
			DU.fc(self, q.x, q.y, 1.8, Color(0.16, 0.15, 0.2))
			i += 1
	# kelebekler
	for f in flies:
		if f["k"] != 0:
			continue
		var p: Vector2 = f["p"] + Vector2(0, -float(f["h"]))
		var fl := absf(sin(t * 16.0 + f["ph"]))
		var c: Color = f["c"]
		DU.fe(self, p.x - 2.6 * fl, p.y, 2.8 * fl + 0.4, 2.4, c, -0.3)
		DU.fe(self, p.x + 2.6 * fl, p.y, 2.8 * fl + 0.4, 2.4, c, 0.3)
		DU.fe(self, p.x, p.y, 0.7, 2.2, Color(0.2, 0.15, 0.1))
	# yapraklar
	for l in leaves:
		var p: Vector2 = l["p"] + Vector2(0, -float(l["h"]))
		var c: Color = l["c"]
		c.a = clampf(l["life"], 0.0, 1.0)
		DU.fe(self, p.x, p.y, 3.0, 1.4, c, t * 3.0 + l["ph"])


class Ground:
	extends Node2D
	var life

	func _draw() -> void:
		var L = life
		for b in L.birds:
			var v: Vector2 = b["v"]
			var ang := v.angle()
			for o in b["off"]:
				var q: Vector2 = b["p"] + Vector2(o).rotated(ang) + Vector2(50, 120)
				DU.fe(self, q.x, q.y, 6.0, 2.2, Color(0.02, 0.05, 0.1, 0.16), ang)
		for f in L.flies:
			if f["k"] == 0:
				var p: Vector2 = f["p"]
				DU.fe(self, p.x, p.y, 2.5, 1.0, Color(0, 0, 0, 0.12))
		for f in L.fish:
			var k := clampf(f["t"] / f["dur"], 0.0, 1.0)
			var p0: Vector2 = f["p0"]
			var p1: Vector2 = f["p1"]
			var p := p0.lerp(p1, k) + Vector2(0, -sin(k * PI) * 22.0)
			var dir := signf(p1.x - p0.x)
			var ang := atan2(-cos(k * PI) * 22.0 * PI, (p1.x - p0.x)) if dir != 0.0 else 0.0
			draw_set_transform(p, ang)
			DU.fe(self, 0, 0, 7, 2.8, Color("7a9ab0"))
			DU.fe(self, 1, -0.8, 4.5, 1.2, Color(1, 1, 1, 0.5))
			DU.fp(self, [-6 * dir, 0, -10 * dir, -3.5, -10 * dir, 3.5], Color("6a8aa0"))
			draw_set_transform(Vector2.ZERO)


class Glow:
	extends Node2D
	## Ayrı katmanda (karartmadan etkilenmez); ateş böcekleri ve ışık haleleri
	var life
	var tex: Texture2D

	func _draw() -> void:
		var L = life
		var M = L.main
		if M == null or M.player == null:
			return
		var n: float = clampf(M.darkness() / 0.6, 0.0, 1.0)
		if n <= 0.02:
			return
		for f in L.flies:
			if f["k"] != 1:
				continue
			var p: Vector2 = f["p"] + Vector2(0, -float(f["h"]))
			var bl := 0.5 + 0.5 * sin(L.t * 3.0 + f["ph"] * 3.0)
			var a := n * bl * clampf(f["age"], 0.0, 1.0) * clampf(f["life"], 0.0, 1.0)
			if tex != null:
				draw_texture_rect(tex, Rect2(p - Vector2(12, 12), Vector2(24, 24)), false, Color(0.75, 1.0, 0.35, a * 0.55))
			DU.fc(self, p.x, p.y, 1.4, Color(0.95, 1.0, 0.6, a))
		if tex == null or M.gfx == 0:
			return
		for h in M.halos:
			var hp: Vector2 = h["p"]
			if hp.distance_squared_to(M.cam.position) > 640000.0:
				continue
			var r: float = h["r"]
			var c: Color = h["c"]
			var fl := 1.0
			if h.get("fire", false):
				fl = 0.85 + sin(L.t * 13.0) * 0.08 + sin(L.t * 7.3) * 0.06
			draw_texture_rect(tex, Rect2(hp - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c.r, c.g, c.b, c.a * n * fl))
