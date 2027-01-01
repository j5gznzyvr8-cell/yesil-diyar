extends Node
## Büyüyen köy: yeni gelenler arsalarına kendi evlerini yapar, taşınır, aile kurar.
## İnşaat oyun saatine bağlıdır (uyurken ve mağaradayken de sürer); yürüyüş yalnızca
## oyuncu köyün yakınındayken canlandırılır.

const DU = preload("res://du.gd")
const CD = preload("res://chars.gd")
const WorldS = preload("res://world.gd")
const I18N = preload("res://i18n.gd")
const OmrS = preload("res://omruye.gd")

## Arsalar: sol üst köşe (karo), genişlik, ev görünümü. Geliş sırasıyla.
const SITES := [
	{"x": -12, "y": -6, "w": 3, "a": 2}, {"x": 9, "y": -5, "w": 3, "a": 3},
	{"x": -9, "y": 8, "w": 4, "a": 0}, {"x": 9, "y": 6, "w": 3, "a": 2},
	{"x": 4, "y": -12, "w": 4, "a": 1}, {"x": -5, "y": -12, "w": 4, "a": 0},
	{"x": -14, "y": 1, "w": 3, "a": 3}, {"x": 11, "y": 0, "w": 3, "a": 2},
]
const BUILD := 330.0        # bir evin yapım süresi (oyun saniyesi; bir gün 300)
const GAP := 100.0          # ev bittikten sonra yeni gelene kadar
const NAMES := ["Tarık", "Tahir", "Zeynep", "Hasan", "Elif", "Kemal", "Fatma", "Osman", "Derya", "Yusuf", "Meryem", "Cem", "Selin", "İbrahim", "Nazlı", "Emre", "Can", "Defne", "Ali", "Ece", "Deniz", "Mert", "Su", "Efe", "Hatice", "Veli"]
const SKIN := ["f2c8a0", "e0a878", "c98d62", "f5d3b3"]
const HAIR := ["3b2a1a", "5a3a1e", "8a4a22", "1f1a1c", "c79a4b"]
const SHIRT := ["b8503f", "4a7fb0", "6a9a45", "c08a35", "8a5a9a", "3f8f7c", "b0607a", "6b7280"]
const LINES := [
	"Bu köy her gün biraz daha güzelleşiyor.",
	"Gece dışarıda dolaşma, gölgeler artık daha tehlikeli.",
	"Muhtar Sabri beni sıcacık karşıladı. İyi ki gelmişim.",
	"Latif'in dükkânına uğradın mı? Güzel şeyleri var.",
	"Tarlaları her gün sulamayı unutma!",
	"Deniz kenarı çok güzel ama kayıksız açılamazsın.",
	"Mağaradan sesler geliyor. Sen oraya giriyor musun gerçekten?",
	"Evimizi kendi ellerimizle yaptık, taş taş üstüne.",
	"Akşamları ateşin başında toplanıyoruz.",
	"Yanında hep böğürtlen taşı, canın azalınca yersin.",
]

var main
var sites: Array = []       # {"p": ilerleme, "t": bittiği an, "kid": bool, "r": çarpışma kutusu, "node"}
var folk: Array = []
var omr                     # Ömrüye: oyuncuyu uzaktan gözleyen çılgın kız (omruye.gd)
var next_t := -1.0
var last_pt := -1.0


# ------------------------------------------------------------ kurulum ve kayıt
func setup(d: Dictionary) -> void:
	_add_folk(-1, "old", main.world.houses[0])
	_add_folk(-1, "old", main.world.houses[2])
	_add_folk(-1, "old", main.world.houses[1])
	folk[2].nm = "Tevfik"
	omr = OmrS.new()
	omr.main = main
	omr.koy = self
	omr.setup(main.world.houses[3])
	next_t = float(d.get("next", -1.0))
	var ps = d.get("s", [])
	if typeof(ps) != TYPE_ARRAY:
		return
	for i in mini(ps.size(), SITES.size()):
		var e: Array = ps[i]
		_add_site(clampf(float(e[0]), 0.0, 1.0), float(e[1]))


func save_data() -> Dictionary:
	var L: Array = []
	for s in sites:
		L.append([snappedf(float(s["p"]), 0.001), s["t"]])
	return {"s": L, "next": next_t}


func population() -> int:
	return folk.size() + 3


func _site_rect(i: int) -> Dictionary:
	var S: Dictionary = SITES[i]
	return {"X": float(S["x"]) * 32.0, "Y": float(S["y"]) * 32.0, "Wp": float(S["w"]) * 32.0, "Hp": 96.0, "done": false}


func _add_site(p: float, done_t: float) -> void:
	var i := sites.size()
	var r := _site_rect(i)
	var s := {"p": p, "t": done_t, "kid": false, "r": r, "node": null}
	sites.append(s)
	main.world.extra.append(r)
	_add_folk(i, "a", r)
	if p >= 1.0:
		_place_house(i)
		_add_folk(i, "b", r)
	else:
		var n := Site.new()
		n.w = r["Wp"]
		n.p = p
		n.art = int(SITES[i]["a"])
		n.position = Vector2(r["X"], r["Y"] + r["Hp"])
		main.ysort.add_child(n)
		s["node"] = n


func _place_house(i: int) -> void:
	var r: Dictionary = sites[i]["r"]
	r["done"] = true
	var v = main._vprop("house", Vector2(r["X"], r["Y"] + r["Hp"]))
	v.set_level(int(SITES[i]["a"]))
	main.map.add_house(r)


func _add_folk(site: int, role: String, home: Dictionary) -> void:
	# isim ve görünüş arsaya bağlı: oyun yeniden açılınca değişmez
	var n := folk.size() if site < 0 else 2 + site * 3 + ["a", "b", "kid"].find(role)
	var f := Villager.new()
	f.site = site
	f.role = role
	f.nm = NAMES[n % NAMES.size()]
	var d := {"skin": SKIN[n % SKIN.size()], "hair": HAIR[(n * 3 + 1) % HAIR.size()], "shirt": SHIRT[(n * 5 + 2) % SHIRT.size()], "pants": "4a3f3a"}
	if n % 4 == 1 and role != "kid":
		d["hat"] = "b98a4a"
	f.pal = CD.make_pal(d)
	f.home = Vector2(float(home["X"]) + float(home["Wp"]) / 2.0, float(home["Y"]) + float(home["Hp"]) + 14.0)
	f.position = f.home + Vector2(randf_range(-14, 14), 6)
	f.target = f.position
	f.wait_t = randf_range(0.2, 2.0)
	main.ysort.add_child(f)
	folk.append(f)


# ------------------------------------------------------------ zaman
func update(dt: float) -> void:
	var pt: float = main.play_time
	if last_pt < 0.0:
		last_pt = pt
	var d := maxf(0.0, pt - last_pt)
	last_pt = pt
	if main.state == "play":
		_progress(pt, d)
	omr.update(dt)
	var pp: Vector2 = main.cam.position
	if main.in_dungeon or pp.length() > 1500.0:
		return
	var night: bool = main.darkness() > 0.42
	for f in folk:
		_step(f, dt, night)


func _progress(pt: float, d: float) -> void:
	if next_t < 0.0:
		next_t = pt + 60.0
	var busy := false
	for i in sites.size():
		var s: Dictionary = sites[i]
		if s["p"] < 1.0:
			busy = true
			s["p"] = minf(1.0, s["p"] + d / BUILD)
			s["node"].set_p(s["p"])
			if s["p"] >= 1.0:
				_finish(i)
		elif not s["kid"] and pt > float(s["t"]) + 300.0:
			s["kid"] = true
			_add_folk(i, "kid", s["r"])
	if not busy and sites.size() < SITES.size() and pt >= next_t:
		_arrive()


func _arrive() -> void:
	var r := _site_rect(sites.size())
	var box := Rect2(r["X"], r["Y"], r["Wp"], r["Hp"]).grow(40.0)
	if box.has_point(main.player.position):
		return      # oyuncu arsanın üstünde: çekilmesini bekle
	_add_site(0.0, 0.0)
	main.toast(I18N.t("Köye yeni biri taşındı:") + " " + folk[folk.size() - 1].nm)


func _finish(i: int) -> void:
	var s: Dictionary = sites[i]
	s["t"] = main.play_time
	next_t = main.play_time + GAP
	if s["node"] != null:
		s["node"].queue_free()
		s["node"] = null
	_place_house(i)
	_add_folk(i, "b", s["r"])
	var r: Dictionary = s["r"]
	main.fx.burst(Vector2(r["X"] + r["Wp"] / 2.0, r["Y"] + 40.0), Color("ffd25e"), 16)
	main.toast("Yeni ev bitti! Köy nüfusu: %d" % population())


# ------------------------------------------------------------ köylülerin günü
func solid(p: Vector2, r: float) -> bool:
	var W = main.world
	for L in [W.houses, W.extra, [W.phouse]]:
		for h in L:
			if p.x > h["X"] - r and p.x < h["X"] + h["Wp"] + r and p.y > h["Y"] + 6.0 - r and p.y < h["Y"] + h["Hp"] + r * 0.6:
				return true
	for q in W.props:
		var k: float = q["r"] + r
		if absf(p.x - q["x"]) < k and absf(p.y - q["y"]) < k:
			return true
	return p.distance_squared_to(WorldS.FIRE) < 676.0


func _step(f, dt: float, night: bool) -> void:
	f.time += dt
	if f.inside:
		f.wait_t -= dt
		if not night and f.wait_t <= 0.0:
			f.inside = false
			f.visible = true
			_next(f, night)
		return
	var to_p: Vector2 = main.player.position - f.position
	var building: bool = f.site >= 0 and sites[f.site]["p"] < 1.0
	f.wave = false
	if main.state == "play" and to_p.length() < 50.0 and not building:
		f.moving = false
		f.act = ""
		f.dir = to_p.angle()
		f.wave = f.role != "old"
	elif f.wait_t > 0.0:
		f.moving = false
		f.wait_t -= dt
		if f.wait_t <= 0.0:
			_next(f, night)
	else:
		_walk(f, dt)
	f.acc += dt
	if f.acc > 0.045 and DU.on_screen(f):
		f.acc = 0.0
		f.queue_redraw()


## Sıradaki hedef: inşaatta odun kes / çivi çak; gündüz köyde dolaş ve çalış; gece eve dön
func _next(f, night: bool) -> void:
	f.act = ""
	f.carry = false
	f.ghost = false
	f.stuck = 0.0
	f.best_d = 1e9
	f.goal = ""
	var building: bool = f.site >= 0 and sites[f.site]["p"] < 1.0
	if building:
		if night:
			var a := randf() * TAU
			f.target = WorldS.FIRE + Vector2(cos(a), sin(a) * 0.7) * 48.0
			f.goal = "fire"
			return
		var r: Dictionary = sites[f.site]["r"]
		f.turn += 1
		if f.turn % 2 == 1:
			f.target = Vector2(r["X"] - 26.0, r["Y"] + r["Hp"] + 12.0)
			f.goal = "chop"
		else:
			f.target = Vector2(r["X"] + randf_range(16.0, r["Wp"] - 16.0), r["Y"] + r["Hp"] + 12.0)
			f.goal = "hammer"
			f.carry = true
		return
	if night:
		f.target = f.home
		f.goal = "home"
		return
	var P: Array = [
		[Vector2(-150, 226), ""], [Vector2(150, 96), ""], [Vector2(240, 236), "work"], [Vector2(16, -196), ""],
		[f.home + Vector2(randf_range(-30, 30), 14), "work"], [WorldS.FIRE + Vector2(randf_range(-60, 60), 52), "fire"],
		[Vector2(randf_range(-130, 130), randf_range(70, 170)), ""], [Vector2(randf_range(-150, 150), randf_range(-70, -20)), ""],
	]
	if folk.size() > 4:
		P.append([folk[randi() % folk.size()].home + Vector2(18, 10), ""])
	var c: Array = P[randi() % P.size()]
	f.target = c[0]
	if solid(f.target, 8.0):
		f.target = Vector2(randf_range(-60, 60), 110)
	f.goal = c[1] if f.role != "kid" else ""


func _walk(f, dt: float) -> void:
	var dv: Vector2 = f.target - f.position
	var d := dv.length()
	if d < 5.0:
		_arrived(f)
		return
	f.moving = true
	var sp: float = 62.0 if f.role == "kid" else 46.0
	var base := dv.angle()
	var ang := base
	if not f.ghost:
		f.side_t -= dt
		var ok := false
		for o in [0.0, 0.5, 1.0, 1.5, 2.0, 2.5]:
			for sgn in ([1.0] if o == 0.0 else [f.side, -f.side]):
				# bir engelin etrafından dolanırken yönünü bozma
				if o == 0.0 and f.side_t > 0.0 and solid(f.position + dv / d * 26.0, 9.0):
					continue
				var a: float = base + o * sgn
				if not solid(f.position + Vector2(cos(a), sin(a)) * 12.0, 9.0):
					ang = a
					ok = true
					if o > 0.0:
						if sgn != f.side and f.side_t <= 0.0:
							f.side = sgn
						f.side_t = 1.0
					break
			if ok:
				break
		if not ok:
			f.ghost = true
		if d < f.best_d - 4.0:
			f.best_d = d
			f.stuck = 0.0
		else:
			f.stuck += dt
			if f.stuck > 6.0:
				f.ghost = true       # çözemedi: düz yürü, orada kalma
	f.dir = lerp_angle(f.dir, ang, minf(1.0, dt * 10.0))
	f.position += Vector2(cos(ang), sin(ang)) * minf(sp * dt, d)
	f.walk += dt * 9.0


func _arrived(f) -> void:
	f.moving = false
	f.carry = false
	match f.goal:
		"home":
			f.inside = true
			f.visible = false
			f.wait_t = randf_range(0.0, 9.0)
		"chop":
			f.act = "chop"
			f.dir = PI / 2.0
			f.wait_t = 4.0
		"hammer":
			f.act = "hammer"
			f.dir = -PI / 2.0
			f.wait_t = 5.0
		"work":
			f.act = "work"
			f.dir = PI / 2.0
			f.wait_t = randf_range(4.0, 9.0)
		"fire":
			f.dir = (WorldS.FIRE - f.position).angle()
			f.wait_t = randf_range(5.0, 11.0)
		_:
			f.wait_t = randf_range(2.0, 7.0)


# ------------------------------------------------------------ konuşma
func nearest(p: Vector2, rng: float):
	var best = null
	var bd := rng
	for f in folk:
		if f.inside:
			continue
		var d: float = f.position.distance_to(p)
		if d < bd:
			bd = d
			best = f
	if omr.can_talk() and omr.position.distance_to(p) < bd:
		best = omr
	return best


func talk(f) -> void:
	if f == omr:
		omr.talk()
		return
	if f.site >= 0 and sites[f.site]["p"] < 1.0:
		var pc := int(sites[f.site]["p"] * 100.0)
		var txt := I18N.t("Bu köye yeni taşındım, evimi kendim yapıyorum.") + "\n" + I18N.t("Evin %d/100 kadarı bitti." % pc)
		main.open_dialog(f.nm, txt, [{"l": "Yardım et: 10 odun ver", "disabled": int(main.inv["wood"]) < 10, "f": help.bind(f)}, {"l": "Kolay gelsin"}], f.pal)
		return
	main.open_dialog(f.nm, LINES[randi() % LINES.size()], [{"l": "Görüşürüz"}], f.pal)


func help(f) -> void:
	var s: Dictionary = sites[f.site]
	if s["p"] >= 1.0 or int(main.inv["wood"]) < 10:
		return
	main.inv["wood"] -= 10
	s["p"] = minf(0.999, s["p"] + 0.15)
	main.add_xp(15)
	main.toast("Teşekkürler! Ev daha çabuk bitecek.")


# ------------------------------------------------------------ köylü
class Villager:
	extends Node2D
	var nm := ""
	var role := "a"          # old, a (evi yapan), b (eşi), kid
	var site := -1
	var pal: Dictionary
	var home := Vector2.ZERO
	var target := Vector2.ZERO
	var goal := ""
	var act := ""
	var wait_t := 0.0
	var dir := PI / 2.0
	var walk := 0.0
	var moving := false
	var carry := false
	var inside := false
	var wave := false
	var ghost := false
	var side := 1.0
	var side_t := 0.0
	var stuck := 0.0
	var best_d := 1e9
	var turn := 0
	var time := 0.0
	var acc := 0.0

	func _draw() -> void:
		var k := 0.68 if role == "kid" else 0.96
		DU.fe(self, 1, 1, 9 * k, 3.3 * k, Color(0.055, 0.1, 0.16, 0.22))
		var o := {"pal": pal, "dir": dir, "walk": walk, "moving": moving, "time": time, "wave": wave, "s": k}
		var sw := 0.0
		if act != "":
			var c := fmod(time * (1.5 if act == "work" else 2.1), 1.0)
			sw = -1.5 + (c / 0.6) * 0.5 if c < 0.6 else -1.0 + (c - 0.6) / 0.4 * 1.9
			o["arm_a"] = sw
		CD.draw(self, Transform2D.IDENTITY, o)
		draw_set_transform(Vector2.ZERO)
		if act != "":
			var h := Vector2(8.2, -18.0) * k + Vector2(cos(sw), sin(sw)) * 9.0 * k
			var ta := sw - 0.7
			var e := h + Vector2(cos(ta), sin(ta)) * 12.0
			draw_line(h, e, Color("6b4426"), 2.4, true)
			var n := Vector2(-sin(ta), cos(ta))
			draw_line(e - n * 3.5, e + n * 3.5, Color("c9d0d8") if act != "work" else Color("8d949c"), 4.0, true)
		if carry:
			DU.shapes(self, [["r", -15, -46, 30, 4, 1, Color("b98550")], ["r", -14, -50, 29, 4, 1, Color("cf9c63")]], 1.6)


## Yapım aşamasındaki ev: arsa → temel → direkler → duvar → çatı
class Site:
	extends Node2D
	var w := 96.0
	var p := 0.0
	var art := 0
	var shown := -1.0

	func set_p(v: float) -> void:
		p = v
		if absf(p - shown) > 0.012:
			queue_redraw()

	func _part(a: float, b: float) -> float:
		return clampf((p - a) / (b - a), 0.0, 1.0)

	func _draw() -> void:
		shown = p
		var wood := Color("b98550")
		var dark := Color("7a4f2a")
		DU.frr(self, -4, -64, w + 8, 68, 10, Color(0.55, 0.42, 0.27, 0.55))
		# köşe kazıkları ve ip
		if p < 0.3:
			var c := [Vector2(0, 0), Vector2(w, 0), Vector2(w, -58), Vector2(0, -58)]
			for i in 4:
				draw_line(c[i] + Vector2(0, -7), c[(i + 1) % 4] + Vector2(0, -7), Color(0.95, 0.9, 0.75, 0.8), 1.2, true)
			for q in c:
				draw_line(q, q + Vector2(0, -11), dark, 3.0)
		# taş temel
		var n := int(w / 12.0)
		var fd := int(ceilf(n * _part(0.04, 0.22)))
		for i in fd:
			DU.frr(self, 1 + i * 12.0, -9, 11, 9, 3, Color("8f959e") if i % 2 else Color("a3a9b1"))
		# duvar tahtaları, alttan yukarı
		var rows := int(ceilf(7.0 * _part(0.42, 0.72)))
		var wall := Color("f1e1c2")
		for i in rows:
			draw_rect(Rect2(4, -16.0 - i * 7.0, w - 8, 6.4), wall.darkened(0.06 * float(i % 2)))
		if rows >= 7:
			draw_rect(Rect2(w / 2.0 - 10, -42, 20, 33), Color("4a3322"))
			for x in [14.0, w - 38.0]:
				draw_rect(Rect2(x, -50, 24, 20), Color("3b2f2a"))
		# direkler
		var ph := 52.0 * _part(0.22, 0.42)
		if ph > 1.0:
			for x in [2.0, w / 3.0, w * 2.0 / 3.0, w - 6.0]:
				draw_rect(Rect2(x, -9.0 - ph, 4, ph), dark)
			if p > 0.42:
				draw_rect(Rect2(0, -64, w, 4), dark)
		# çatı iskeleti ve kiremit
		var rf := _part(0.7, 0.8)
		if rf > 0.0:
			var top := -64.0 - 62.0 * rf
			for x in [0.0, 0.33, 0.66, 1.0]:
				draw_line(Vector2(lerpf(-6, w + 6, x), -62), Vector2(lerpf(10, w - 10, x), top), wood, 3.0, true)
			draw_line(Vector2(10, top), Vector2(w - 10, top), wood, 3.0, true)
		var tl := int(ceilf(8.0 * _part(0.8, 0.99)))
		var roof: Color = [Color("c4513f"), Color("3f7ac4"), Color("5c9c3e"), Color("8e5aba")][art]
		for i in tl:
			var t := i / 8.0
			draw_rect(Rect2(lerpf(-6, 8, t), -70.0 - i * 7.6, w - 2.0 * lerpf(-6, 8, t), 8.0), roof.darkened(0.1 * float(i % 2)))
		# merdiven ve odun yığını
		if p > 0.3:
			for s in [0.0, 8.0]:
				draw_line(Vector2(w - 24 + s, 3), Vector2(w - 16 + s, -58), wood, 2.2, true)
			for i in 7:
				draw_line(Vector2(w - 23 + i, -4 - i * 8), Vector2(w - 15 + i, -4 - i * 8), wood, 1.8)
		for i in 3 - int(p * 2.9):
			DU.shapes(self, [["r", -40, -6 - i * 6.0, 24, 6, 2.5, Color("9a6636")]], 1.6)
			DU.fc(self, -18, -3 - i * 6.0, 2.2, Color("dfb27a"))
		DU.shapes(self, [["r", -34, 4, 14, 8, 2, Color("7a4f2a")]], 1.6)
		# ilerleme çubuğu
		DU.frr(self, w / 2.0 - 26, 8, 52, 7, 3.5, Color(0.08, 0.06, 0.12, 0.75))
		DU.frr(self, w / 2.0 - 25, 9, maxf(4.0, 50.0 * p), 5, 2.5, Color("7fe07a"))
