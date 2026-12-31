extends Node2D
## Evin sağındaki tarla: 6 karo. Tohum ek → her gün sula (yağmur da sular) → büyüyünce topla.
## Bu düğüm toprağı çizer (zeminde); ekinler derinlik sıralı ayrı düğümlerdir.

const DU = preload("res://du.gd")
const PLOTS := [Vector2i(5, 6), Vector2i(6, 6), Vector2i(5, 7), Vector2i(6, 7), Vector2i(5, 8), Vector2i(6, 8)]
## n ad, days büyüme günü, yield hasat, price satış, seed tohum fiyatı (3'lü paket fiyatı = seed * 3)
const CROPS := {
	"havuc": {"n": "Havuç", "days": 2, "yield": 2, "price": 8, "seed": 5},
	"misir": {"n": "Mısır", "days": 3, "yield": 2, "price": 14, "seed": 8},
	"kabak": {"n": "Balkabağı", "days": 4, "yield": 1, "price": 30, "seed": 12},
}
const CORDER := ["havuc", "misir", "kabak"]

var main
var plots: Array = []        # {"c": "" / ekin, "g": büyüme günü, "w": bugün sulandı mı}
var crops: Array = []


func setup() -> void:
	z_index = -4
	for i in PLOTS.size():
		plots.append({"c": "", "g": 0, "w": false})
		var cn := Crop.new()
		cn.farm = self
		cn.i = i
		var t: Vector2i = PLOTS[i]
		cn.position = Vector2(t.x * 32 + 16, t.y * 32 + 26)
		main.ysort.add_child(cn)
		crops.append(cn)


func center(i: int) -> Vector2:
	var t: Vector2i = PLOTS[i]
	return Vector2(t.x * 32 + 16, t.y * 32 + 18)


func ready_at(i: int) -> bool:
	var p: Dictionary = plots[i]
	if p["c"] == "":
		return false
	return int(p["g"]) >= int(CROPS[p["c"]]["days"])


func nearest(pp: Vector2, rng: float) -> int:
	var best := -1
	var bd := rng
	for i in PLOTS.size():
		var d := center(i).distance_to(pp)
		if d < bd:
			bd = d
			best = i
	return best


func label(i: int) -> String:
	var p: Dictionary = plots[i]
	if p["c"] == "":
		return "Ek"
	if ready_at(i):
		return "Topla"
	if not p["w"]:
		return "Sula"
	return "Büyüyor"


func plant(i: int, c: String) -> void:
	plots[i] = {"c": c, "g": 0, "w": false}
	main.inv["seed_" + c] -= 1
	var q := center(i)
	main.fx.dust(q + Vector2(0, 6), Color(0.55, 0.4, 0.25, 0.8), 5)
	main.snd.play("ekim", q, 0.0, 0.1)
	main.haptic(12)
	refresh(i)


func water(i: int) -> void:
	var p: Dictionary = plots[i]
	p["w"] = true
	var q := center(i)
	main.ground_fx.ring(q + Vector2(0, 4), 18.0, Color(0.6, 0.85, 1.0), 0.5, 2.0)
	main.fx.burst(q + Vector2(0, -6), Color(0.6, 0.85, 1.0, 0.9), 8, 70.0)
	main.snd.play("sulama", q, 0.0, 0.1)
	main.haptic(10)
	refresh(i)


func harvest(i: int) -> int:
	var p: Dictionary = plots[i]
	var c: String = p["c"]
	var C: Dictionary = CROPS[c]
	var n: int = C["yield"]
	main.bag_add(c, n)
	plots[i] = {"c": "", "g": 0, "w": false}
	var q := center(i)
	main.fx.burst(q + Vector2(0, -10), Color("7fe07a"), 10, 110.0)
	main.fx.text(q + Vector2(0, -30), "+%d %s" % [n, str(C["n"])], Color("ffd34d"))
	main.hud.fly(c, main.to_screen(q + Vector2(0, -10)))
	main.snd.play("hasat", q, 0.0, 0.1)
	main.haptic(20)
	refresh(i)
	return n


## Yağmur bütün ekili karoları sular
func rain_water() -> void:
	for i in plots.size():
		var p: Dictionary = plots[i]
		if p["c"] != "" and not p["w"]:
			p["w"] = true
			refresh(i)


## Gün döndü: dün sulananlar bir gün büyür
func new_day() -> void:
	for i in plots.size():
		var p: Dictionary = plots[i]
		if p["c"] == "":
			continue
		if p["w"] and not ready_at(i):
			p["g"] = int(p["g"]) + 1
		p["w"] = false
		refresh(i)


func refresh(i: int) -> void:
	queue_redraw()
	if i >= 0 and i < crops.size() and is_instance_valid(crops[i]):
		crops[i].queue_redraw()


func save_data() -> Array:
	var out: Array = []
	for p in plots:
		out.append([p["c"], p["g"], p["w"]])
	return out


func load_data(a: Array) -> void:
	for i in mini(a.size(), plots.size()):
		var r = a[i]
		if typeof(r) != TYPE_ARRAY or r.size() < 3:
			continue
		var c := str(r[0])
		if c != "" and not CROPS.has(c):
			c = ""
		plots[i] = {"c": c, "g": int(r[1]), "w": bool(r[2])}
		refresh(i)


func _draw() -> void:
	# çit ve tabela
	var x0 := 5 * 32.0 - 4.0
	var y0 := 6 * 32.0 - 4.0
	var w := 64.0 + 8.0
	var h := 96.0 + 8.0
	DU.frr(self, x0 - 2, y0 - 2, w + 4, h + 4, 6, Color(0.36, 0.25, 0.14, 0.35))
	for i in plots.size():
		var t: Vector2i = PLOTS[i]
		var x := t.x * 32.0 + 2.0
		var y := t.y * 32.0 + 2.0
		var p: Dictionary = plots[i]
		var wet: bool = p["w"]
		var soil := Color("6b4a2e") if not wet else Color("4e3420")
		DU.frr(self, x, y, 28, 28, 5, soil)
		for k in 3:
			var fy := y + 6.0 + k * 8.0
			draw_line(Vector2(x + 3, fy), Vector2(x + 25, fy), Color(0, 0, 0, 0.18), 2.0)
			draw_line(Vector2(x + 3, fy + 2), Vector2(x + 25, fy + 2), Color(1, 1, 1, 0.07), 1.0)
		if wet:
			DU.fe(self, x + 9, y + 20, 4, 1.5, Color(0.6, 0.8, 1.0, 0.25))
	for k in 4:
		var fx := x0 + k * (w / 3.0)
		DU.frr(self, fx - 2, y0 + h - 8, 4, 10, 1, Color("b08a58"))


## Tek tarla karosundaki ekin (derinlik sıralı)
class Crop:
	extends Node2D
	var farm
	var i := 0

	func _draw() -> void:
		var p: Dictionary = farm.plots[i]
		var c: String = p["c"]
		if c == "":
			return
		var C: Dictionary = CROPS[c]
		var k := clampf(float(p["g"]) / float(C["days"]), 0.0, 1.0)
		var leaf := Color("4f9a3e")
		var leaf2 := Color("6fc152")
		if k <= 0.01:
			DU.fe(self, 0, -4, 6, 2.5, Color("5a3c22"))
			DU.fc(self, -2, -6, 1.4, Color("8acb62"))
			DU.fc(self, 2, -5, 1.4, Color("8acb62"))
			return
		match c:
			"havuc":
				for s in [-6.0, 0.0, 6.0]:
					var x: float = s
					var hh := 6.0 + k * 8.0
					draw_line(Vector2(x, -4), Vector2(x - 3, -4 - hh), leaf, 2.0, true)
					draw_line(Vector2(x, -4), Vector2(x + 3, -4 - hh * 0.9), leaf2, 2.0, true)
					if k >= 1.0:
						DU.shapes(self, [["e", x, -3, 3.2, 2.4, 0.0, Color("f08a2a")]], 1.4)
			"misir":
				var hh := 8.0 + k * 26.0
				for s in [-7.0, 7.0]:
					var x: float = s
					draw_line(Vector2(x, -2), Vector2(x, -2 - hh), Color("6aa246"), 3.0, true)
					DU.fe(self, x - 4, -2 - hh * 0.45, 5, 1.6, leaf2, -0.6)
					DU.fe(self, x + 4, -2 - hh * 0.7, 5, 1.6, leaf, 0.6)
					if k >= 1.0:
						DU.shapes(self, [["e", x + 3, -2 - hh * 0.55, 2.8, 6.0, 0.2, Color("f2cf4a")]], 1.4)
						draw_line(Vector2(x, -2 - hh), Vector2(x - 2, -6 - hh), Color("d8b86a"), 1.4, true)
			"kabak":
				var r := 4.0 + k * 6.0
				DU.fe(self, -6, -4, r, r * 0.5, leaf, -0.3)
				DU.fe(self, 6, -5, r, r * 0.5, leaf2, 0.3)
				if k >= 0.5:
					var pr := 3.0 + (k - 0.5) * 2.0 * 6.0
					var pc := Color("f08a2a") if k >= 1.0 else Color("9cbf4a")
					DU.shapes(self, [["e", 0, -2 - pr * 0.8, pr * 1.2, pr * 0.85, 0.0, pc]], 1.6)
					draw_line(Vector2(0, -2 - pr * 1.6), Vector2(1.5, -5 - pr * 1.6), Color("5a7a2a"), 2.0, true)
		if k >= 1.0:
			DU.fp(self, [0, -36, 1.6, -31.6, 6, -30, 1.6, -28.4, 0, -24, -1.6, -28.4, -6, -30, -1.6, -31.6], Color(1, 0.92, 0.45, 0.95))
