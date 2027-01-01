extends RefCounted
## Dünya üretimi: yükseklik, nem, biyomlar, nesne yerleşimi, köy ve çarpışma.

const TILE := 32
const CH := 16
const E_DEEP := 0.30
const E_SHAL := 0.38
const E_SAND := 0.42
const E_HILL := 0.68
const E_MOUNT := 0.78
const E_SNOW := 0.88
const VILLAGE_R := 16.0
const WORLD_T := 384.0       # dünyanın yarı genişliği (karo); kenarlar okyanus
const EDGE_T := 320.0
# nesneler: 1 ağaç, 2 çam, 3 kaya, 4 çalı, 5 çiçek, 6 sandık, 7 kaktüs, 8 palmiye
const SOLID := [false, true, true, true, false, false, true, true, true]
const OBJR := [0.0, 9.0, 9.0, 12.0, 0.0, 0.0, 11.0, 8.0, 7.0]
const OBJHP := [0, 3, 3, 4, 0, 0, 0, 2, 2]
const BNAME := ["Derin Su", "Sığ Su", "Kumsal", "Çayır", "Orman", "Kuru Ova", "Tepeler", "Dağlar", "Karlı Zirve"]
## Yürüme hızı karonun ortasındaki biyoma göredir, geçilmezlik ise tam noktaya göre (terrain_blocked).
## Bu yüzden hiçbir biyomun hızı 0 olamaz: dağ karosunun yürünebilir kenarında oyuncu kilitlenir.
const BSPEED := [0.55, 0.55, 0.9, 1.0, 0.92, 1.0, 0.85, 0.8, 0.8]
const FIRE := Vector2(16, 16)
const SPAWN := Vector2(16, 120)

var seed_val := 7
var n_e := FastNoiseLite.new()
var n_d := FastNoiseLite.new()
var n_m := FastNoiseLite.new()
var n_v := FastNoiseLite.new()
var chunks := {}
var removed := {}     # Vector2i -> yeniden büyüme zamanı (sandık için çok büyük)
var picked := {}      # Vector2i -> böğürtlenin yeniden çıkacağı zaman
var obj_hp := {}
var play_time := 0.0
var player_pos := Vector2.ZERO
var ring: Array = []
## Kadim Mağara girişi: cave (piksel, ağzın alt ortası), cave_t (karo, düzleştirme merkezi)
var cave := Vector2(16, -2400)
var cave_t := Vector2(1e9, 1e9)

var houses: Array = [
	{"x": -7, "y": -6, "w": 4, "h": 3, "wall": Color("f3e5c8"), "roof": Color("c4513f")},
	{"x": 3, "y": -6, "w": 4, "h": 3, "wall": Color("ecdab6"), "roof": Color("3f7ac4")},
	{"x": -9, "y": 1, "w": 3, "h": 3, "wall": Color("f1e1c2"), "roof": Color("5c9c3e")},
	{"x": 6, "y": 2, "w": 3, "h": 3, "wall": Color("eddcba"), "roof": Color("8e5aba")},
]
var props: Array = [
	{"k": "mill", "x": 16.0, "y": -236.0, "r": 22.0},
	{"k": "well", "x": -150.0, "y": 196.0, "r": 17.0},
	{"k": "lamp", "x": -104.0, "y": -28.0, "r": 5.0},
	{"k": "lamp", "x": 146.0, "y": -34.0, "r": 5.0},
	{"k": "lamp", "x": -96.0, "y": 140.0, "r": 5.0},
	{"k": "lamp", "x": 196.0, "y": 188.0, "r": 5.0},
	{"k": "barrel", "x": 162.0, "y": 44.0, "r": 9.0},
	{"k": "barrel", "x": 175.0, "y": 60.0, "r": 9.0},
	{"k": "crate", "x": 66.0, "y": 40.0, "r": 9.0},
]
## Yeni gelenlerin arsaları ve evleri (koy.gd ekler)
var extra: Array = []
var npc_pos: Array = [Vector2(-56, 72), Vector2(112, 58)]
## Oyuncunun evi (sol üst köşe X,Y; kapı önü door)
var phouse := {"X": 64.0, "Y": 192.0, "Wp": 96.0, "Hp": 96.0}
const DOOR := Vector2(112, 300)
var paths: Array = []


func _init() -> void:
	for h in houses:
		h["X"] = float(h["x"] * TILE)
		h["Y"] = float(h["y"] * TILE)
		h["Wp"] = float(h["w"] * TILE)
		h["Hp"] = float(h["h"] * TILE)
		h["wt"] = roundf(h["Hp"] * 0.36)
		h["win"] = [Vector2(14, h["wt"] + 10), Vector2(h["Wp"] - 38, h["wt"] + 10)]
		paths.append([16.0, 16.0, h["X"] + h["Wp"] / 2.0, h["Y"] + h["Hp"] + 6.0])
	paths.append([16.0, 16.0, 16.0, -226.0])
	paths.append([16.0, 16.0, -150.0, 210.0])
	paths.append([16.0, 16.0, 16.0, 380.0])
	paths.append([16.0, 16.0, 112.0, 300.0])
	for i in 8:
		var a := TAU * i / 8.0
		ring.append(Vector2(cos(a), sin(a) * 0.6))


func setup(s: int) -> void:
	seed_val = s
	_cfg(n_e, s, 1.0 / 48.0, 4)
	_cfg(n_d, s + 101, 1.0 / 11.0, 3)
	_cfg(n_m, s + 202, 1.0 / 34.0, 4)
	_cfg(n_v, 13, 1.0 / 18.0, 1)
	cave_t = Vector2(1e9, 1e9)
	_find_cave()
	chunks.clear()
	removed.clear()
	picked.clear()
	obj_hp.clear()


func _cfg(n: FastNoiseLite, s: int, f: float, oct: int) -> void:
	n.seed = s
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = f
	n.fractal_type = FastNoiseLite.FRACTAL_FBM if oct > 1 else FastNoiseLite.FRACTAL_NONE
	n.fractal_octaves = oct


func hash3(x: int, y: int, s: int) -> float:
	var v: int = (x * 374761393 + y * 668265263 + (seed_val + s) * 1442695041) & 0xFFFFFFFF
	v = ((v ^ (v >> 13)) * 1274126177) & 0xFFFFFFFF
	v = v ^ (v >> 16)
	return float(v) / 4294967296.0


## Mağara yeri: köyden 55–100 karo uzakta, yürünerek varılabilen, tepelerin eteğinde bir düzlük.
## Tohuma bağlıdır; her dünyada aynı tohum aynı yeri verir.
func _find_cave() -> void:
	# köyden kaba (3 karoluk) adımlarla yürünebilir alan taraması
	var S := 3
	var R := 36
	var reach := {}
	var q: Array = [Vector2i(0, 0)]
	reach[Vector2i(0, 0)] = true
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if absi(n.x) > R or absi(n.y) > R or reach.has(n):
				continue
			var e := elev(n.x * S + 0.5, n.y * S + 0.5)
			if e < E_DEEP + 0.01 or e > E_MOUNT - 0.01:
				continue
			reach[n] = true
			q.append(n)
	var best := Vector2.INF
	var best_s := -1
	var tried := 0
	for i in 600:
		var a := hash3(i, 0, 900) * TAU
		var rad := 55.0 + hash3(i, 1, 901) * 45.0
		var tx := roundi(cos(a) * rad)
		var ty := roundi(sin(a) * rad)
		if not reach.has(Vector2i(roundi(tx / float(S)), roundi(ty / float(S)))):
			continue
		var ok := true
		for dy in range(-2, 5):
			for dx in range(-3, 4):
				var e := elev(tx + dx + 0.5, ty + dy + 0.5)
				if e < E_SAND + 0.02 or e > E_MOUNT - 0.03:
					ok = false
					break
			if not ok:
				break
		if not ok:
			continue
		var sc := 0
		for dy in range(-8, 1, 2):
			for dx in range(-8, 9, 2):
				if elev(tx + dx + 0.5, ty + dy + 0.5) > E_HILL:
					sc += 1
		if sc > best_s:
			best_s = sc
			best = Vector2(tx, ty)
		tried += 1
		if tried >= 40 or best_s >= 12:
			break
	if best == Vector2.INF:
		best = Vector2(0, -75)
	cave_t = best + Vector2(0.5, 0.5)
	cave = Vector2(best.x * TILE + 16.0, best.y * TILE + 16.0)


## Yükseklik (karo biriminde koordinat)
func elev(x: float, y: float) -> float:
	var e := 0.52 + n_e.get_noise_2d(x, y) * 0.75 + n_d.get_noise_2d(x, y) * 0.09
	var b := maxf(absf(x), absf(y))
	if b > EDGE_T - 16.0:
		b += n_d.get_noise_2d(x * 0.3, y * 0.3) * 14.0
	if b > EDGE_T:
		var k := clampf((b - EDGE_T) / (WORLD_T - 24.0 - EDGE_T), 0.0, 1.2)
		e -= k * k * 0.7
	var d := sqrt(x * x + y * y)
	if d < 28.0:
		var w := clampf((28.0 - d) / 15.0, 0.0, 1.0)
		e = e * (1.0 - w) + 0.55 * w
	var dcx := x - cave_t.x
	var dcy := y - cave_t.y
	if absf(dcx) < 7.0 and absf(dcy) < 7.0:
		var dc := sqrt(dcx * dcx + dcy * dcy)
		if dc < 6.5:
			var wc := clampf((6.5 - dc) / 3.0, 0.0, 1.0)
			e = e * (1.0 - wc) + clampf(e, 0.5, 0.64) * wc
	return e


func moist(x: float, y: float) -> float:
	var m := 0.5 + n_m.get_noise_2d(x, y) * 0.7
	var d := sqrt(x * x + y * y)
	if d < 16.0:
		var w := clampf((16.0 - d) / 6.0, 0.0, 1.0)
		m = m * (1.0 - w) + 0.5 * w
	return m


func biome_of(e: float, m: float) -> int:
	if e < E_DEEP: return 0
	if e < E_SHAL: return 1
	if e < E_SAND: return 2
	if e > E_SNOW: return 8
	if e > E_MOUNT: return 7
	if e > E_HILL: return 6
	if m > 0.62: return 4
	if m < 0.36: return 5
	return 3


static func seg_dist(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
	var dx := bx - ax
	var dy := by - ay
	var l := dx * dx + dy * dy
	var t := 0.0
	if l > 0.0:
		t = clampf(((px - ax) * dx + (py - ay) * dy) / l, 0.0, 1.0)
	return Vector2(px - ax - dx * t, py - ay - dy * t).length()


## Köy meydanı ve yollar: 0 çimen … 1 toprak
func dirt(wx: float, wy: float) -> float:
	if absf(wx) > 520.0 or absf(wy) > 520.0:
		return 0.0
	var nz := n_v.get_noise_2d(wx, wy) * 8.0
	var v := Vector2(wx - 16.0, wy - 16.0).length() + nz - 150.0
	for s in paths:
		v = minf(v, seg_dist(wx, wy, s[0], s[1], s[2], s[3]) + nz * 0.5 - 13.0)
	return clampf(0.5 - v / 5.0, 0.0, 1.0)


func gen_chunk(c: Vector2i) -> Dictionary:
	var n := CH * CH
	var b := PackedByteArray()
	var o := PackedByteArray()
	var ev := PackedByteArray()
	var dt := PackedByteArray()
	b.resize(n)
	o.resize(n)
	ev.resize(n)
	dt.resize(n)
	for j in CH:
		for i in CH:
			var tx := c.x * CH + i
			var ty := c.y * CH + j
			var k := j * CH + i
			var x := tx + 0.5
			var y := ty + 0.5
			var e := elev(x, y)
			var cl := classify(tx, ty, e, moist(x, y))
			b[k] = cl & 255
			o[k] = cl >> 8
			ev[k] = int(clampf(e * 255.0, 0.0, 255.0))
			dt[k] = 1 if (absf(x) < 18.0 and absf(y) < 18.0 and dirt(x * TILE, y * TILE) > 0.15) else 0
	return {"b": b, "o": o, "ev": ev, "dt": dt}


## Bir karonun biyomu ve nesnesi: biyom | (nesne << 8). Saf fonksiyon (iş parçacığında da çalışır).
func classify(tx: int, ty: int, e: float, m: float) -> int:
	var x := tx + 0.5
	var y := ty + 0.5
	var d := sqrt(x * x + y * y)
	var bi := biome_of(e, m)
	var ob := 0
	if d < VILLAGE_R:
		bi = 3
	var r := hash3(tx, ty, 42)
	if d >= VILLAGE_R:
		if bi == 4:
			if r < 0.42: ob = 2 if e > 0.6 else 1
			elif r < 0.48: ob = 4
			elif r < 0.52: ob = 5
		elif bi == 3:
			if r < 0.035: ob = 1
			elif r < 0.07: ob = 4
			elif r < 0.17: ob = 5
			elif r < 0.18: ob = 3
		elif bi == 5:
			if r < 0.03: ob = 7
			elif r < 0.06: ob = 3
		elif bi == 6:
			if r < 0.2: ob = 3
			elif r < 0.26: ob = 2
		elif bi == 2:
			if r < 0.03: ob = 8
		if bi >= 2 and bi <= 6 and d > 18.0 and hash3(tx, ty, 77) < 0.0022:
			ob = 6
	elif d > 9.0 and r < 0.1 and absf(x) > 2.0:
		ob = 5
	if ob != 0 and absf(x - cave_t.x) < 5.5 and y - cave_t.y > -5.0 and y - cave_t.y < 4.5:
		ob = 0
	return bi | (ob << 8)


func classify_pure(tx: int, ty: int) -> int:
	var x := tx + 0.5
	var y := ty + 0.5
	return classify(tx, ty, elev(x, y), moist(x, y))


## Görev yönlendirmesi için halka araması (iş parçacığında çalışır; önbelleğe dokunmaz).
## q: {"t": Vector2i, "types": Array, "r": int, "removed": Dictionary, "biome": int, "out": Dictionary}
func search(q: Dictionary) -> void:
	var t: Vector2i = q["t"]
	var types: Array = q["types"]
	var maxr: int = q["r"]
	var rem: Dictionary = q["removed"]
	var want_b: int = q.get("biome", -1)
	var chest_only := types.size() == 1 and int(types[0]) == 6
	var best := Vector2.INF
	var bd := 1e18
	for r in maxr + 1:
		var cells: Array = []
		if r == 0:
			cells.append(t)
		else:
			for i in range(-r, r + 1):
				cells.append(Vector2i(t.x + i, t.y - r))
				cells.append(Vector2i(t.x + i, t.y + r))
				if i > -r and i < r:
					cells.append(Vector2i(t.x - r, t.y + i))
					cells.append(Vector2i(t.x + r, t.y + i))
		for c in cells:
			if chest_only and hash3(c.x, c.y, 77) >= 0.0022:
				continue
			var cl := classify_pure(c.x, c.y)
			var ok := false
			if want_b >= 0:
				ok = (cl & 255) == want_b
			else:
				ok = types.has(cl >> 8) and not rem.has(c)
			if ok:
				var p := Vector2(c.x * TILE + 16, c.y * TILE + 22)
				var dd := Vector2(c - t).length_squared()
				if dd < bd:
					bd = dd
					best = p
		if best != Vector2.INF and sqrt(bd) <= r - 1:
			break
	q["out"]["p"] = best
	q["out"]["done"] = true


## İş parçacığında çalışır: bir arazi parçasının 37×37 veri görüntüsü (yükseklik, nem, toprak)
func chunk_data(job: Dictionary) -> void:
	var c: Vector2i = job["c"]
	var img := Image.create(37, 37, false, Image.FORMAT_RGBF)
	var su := false      # parçada su var mı (yoksa su hesabı hiç yapılmaz)
	var px := c.x * 256.0
	var py := c.y * 256.0
	for j in 37:
		for i in 37:
			var wx := px + (i - 2) * 8.0
			var wy := py + (j - 2) * 8.0
			var e := elev(wx / 32.0, wy / 32.0)
			su = su or e < 0.39
			img.set_pixel(i, j, Color(e, moist(wx / 32.0, wy / 32.0), dirt(wx, wy)))
	img.set_meta("su", su)
	job["img"] = img


func _chunk_of(tx: int, ty: int) -> Dictionary:
	var key := Vector2i(floori(tx / 16.0), floori(ty / 16.0))
	if not chunks.has(key):
		if chunks.size() > 900:
			chunks.erase(chunks.keys()[0])
		chunks[key] = gen_chunk(key)
	return chunks[key]


func _idx(tx: int, ty: int) -> int:
	return posmod(ty, CH) * CH + posmod(tx, CH)


func biome(tx: int, ty: int) -> int:
	return _chunk_of(tx, ty)["b"][_idx(tx, ty)]


func tile_e(tx: int, ty: int) -> float:
	return _chunk_of(tx, ty)["ev"][_idx(tx, ty)] / 255.0


func raw_obj(tx: int, ty: int) -> int:
	return _chunk_of(tx, ty)["o"][_idx(tx, ty)]


func is_dirt_tile(tx: int, ty: int) -> bool:
	return _chunk_of(tx, ty)["dt"][_idx(tx, ty)] == 1


## Nesne (kesilmiş/açılmış olanlar 0 döner)
func obj(tx: int, ty: int) -> int:
	var o := raw_obj(tx, ty)
	if o == 0:
		return 0
	if not removed.is_empty() and removed.has(Vector2i(tx, ty)):
		return 0
	return o


func has_berries(tx: int, ty: int) -> bool:
	return float(picked.get(Vector2i(tx, ty), 0.0)) <= play_time


func terrain_blocked(x: float, y: float, boat: bool = false) -> bool:
	var e := elev(x / TILE, y / TILE)
	return (e < E_DEEP and not boat) or e > E_MOUNT


func out_of_world(x: float, y: float) -> bool:
	return absf(x) > (WORLD_T - 8.0) * TILE or absf(y) > (WORLD_T - 8.0) * TILE


## Bir noktanın engelin ne kadar içinde olduğu (takılan karakteri kurtarmak için)
func block_score(x: float, y: float, r: float, boat: bool = false) -> int:
	var n := 0
	var ex := maxf(absf(x), absf(y)) - (WORLD_T - 8.0) * TILE
	if ex > 0.0:
		n += 40 + int(ex)
	if terrain_blocked(x, y, boat):
		n += 1
	for q in ring:
		if terrain_blocked(x + q.x * r, y + q.y * r, boat):
			n += 1
		if terrain_blocked(x + q.x * r * 0.5, y + q.y * r * 0.5, boat):
			n += 1
	return n


func blocked(x: float, y: float, r: float, boat: bool = false) -> bool:
	if out_of_world(x, y):
		return true
	if terrain_blocked(x, y, boat):
		return true
	for q in ring:
		if terrain_blocked(x + q.x * r, y + q.y * r, boat):
			return true
	var t0x := floori((x - r - 16.0) / TILE)
	var t1x := floori((x + r + 16.0) / TILE)
	var t0y := floori((y - r - 16.0) / TILE)
	var t1y := floori((y + r + 16.0) / TILE)
	for ty in range(t0y, t1y + 1):
		for tx in range(t0x, t1x + 1):
			var o := obj(tx, ty)
			if o > 0 and SOLID[o]:
				var ox := tx * TILE + 16.0
				var oy := ty * TILE + 22.0
				var qq: float = OBJR[o] + r
				if (x - ox) * (x - ox) + (y - oy) * (y - oy) < qq * qq:
					return true
	var cdx := (x - cave.x) / (88.0 + r)
	var cdy := (y - cave.y + 28.0) / (30.0 + r)
	if cdx * cdx + cdy * cdy < 1.0:
		return true
	if absf(x) < 560.0 and absf(y) < 560.0:
		for h in extra:
			var ex := clampf(x, h["X"], h["X"] + h["Wp"])
			var ey := clampf(y, h["Y"] + 10.0, h["Y"] + h["Hp"])
			if (x - ex) * (x - ex) + (y - ey) * (y - ey) < r * r:
				return true
		for h in houses:
			var cx := clampf(x, h["X"], h["X"] + h["Wp"])
			var cy := clampf(y, h["Y"] + 10.0, h["Y"] + h["Hp"])
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) < r * r:
				return true
		for p in props:
			var pr: float = p["r"] + r
			if Vector2(x - p["x"], y - p["y"]).length_squared() < pr * pr:
				return true
		var ph := phouse
		var pcx := clampf(x, ph["X"] + 4.0, ph["X"] + ph["Wp"] - 4.0)
		var pcy := clampf(y, ph["Y"] + 14.0, ph["Y"] + ph["Hp"])
		if (x - pcx) * (x - pcx) + (y - pcy) * (y - pcy) < r * r:
			return true
		for np in npc_pos:
			if Vector2(x, y).distance_squared_to(np) < (r + 10.0) * (r + 10.0):
				return true
		if Vector2(x, y).distance_squared_to(FIRE) < (r + 14.0) * (r + 14.0):
			return true
	return false
