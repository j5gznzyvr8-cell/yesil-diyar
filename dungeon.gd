extends Node2D
## Kadim Mağara: elle tasarlanmış zindan. Bir odaya girince parmaklıklar iner, yaratıklar
## yenilince açılır. Diken tuzakları, kırılan küpler, anahtar sandığı, hazine ve
## Kadim Muhafız boss dövüşü burada. Dünyanın çok uzağında (ORIGIN) durur; içerideyken
## çarpışma, ışıklar ve mini harita buradan gelir. Kalıcı durum main.dg sözlüğündedir.

const DU = preload("res://du.gd")
const I18N = preload("res://i18n.gd")
const TILE := 32
const ORIGIN := Vector2(40000, 40000)
const W := 44
const H := 52
const PIECE := 8
const BOSS_ROOM := 6
const ARENA_C := Vector2(704, 256)
## " " boşluk, # duvar, . zemin, D kapı, B boss kapısı, S merdiven, ^ diken, T meşale,
## p küp, C anahtar sandığı, H hazine sandığı, X boss
const MAP := [
	"            ###T###T####T###T###            ",
	"            #..................#            ",
	"            #..................#            ",
	"            #..................#            ",
	"            #....#........#....#            ",
	"            #..................#            ",
	"            #..................#            ",
	"            #........X.........#            ",
	"            #..................#            ",
	" ###T####T###..................#            ",
	" #..........#..................#            ",
	" #.p........#....#........#....#            ",
	" #..........#..................#            ",
	" #....C.....#..................#            ",
	" #..........#..................#            ",
	" #..........#######T#BB#T#######            ",
	" #........p.#    #........#                 ",
	" #..........#    #.p....p.#                 ",
	" ####DD######    #........#                 ",
	"    #..#         #........#                 ",
	"    #^^#         #......p.#                 ",
	"    #..#         ####..####                 ",
	"    #^^#            #..#                    ",
	"    #..#            #..#                    ",
	"    #..#            #..#         ###T###T###",
	" ###TDD#T###        #..#         #.........#",
	" #.........# ###T####DD####T###  #.p.....p.#",
	" #.......p.# #................#  #.........#",
	" #.........# #..............p.#  #...#.....#",
	" #.........# #...#........#...#T##.........#",
	" #.........#T#................D..D.......p.#",
	" #.........D^D................D..D.........#",
	" #.........D^D................####.....#...#",
	" #.p.......###................#  #.........#",
	" #.........# #...#........#...#  #......H..#",
	" ########### #.p..............#  #.p.......#",
	"             #................#  ###########",
	"             ########DD########             ",
	"                    #..#                    ",
	"                    #..#                    ",
	"                    #..#                    ",
	"                    #..#                    ",
	"                ###T#..#T###                ",
	"                #..........#                ",
	"                #........p.#                ",
	"                #..........#                ",
	"                #..........#                ",
	"                #.p..SS..p.#                ",
	"                #..........#                ",
	"                ############                ",
	"                                            ",
	"                                            ",
]
const CODES := {" ": 0, "#": 1, ".": 2, "D": 3, "B": 4, "S": 5, "^": 6, "T": 7, "p": 8, "C": 9, "H": 10, "X": 11}
const ROOMS := [
	{"r": Rect2i(17, 43, 10, 6), "en": []},
	{"r": Rect2i(14, 27, 16, 10), "en": [["slime", 19, 30], ["slime", 24, 31], ["slime", 21, 34], ["bat", 16, 32], ["bat", 28, 32]]},
	{"r": Rect2i(2, 26, 9, 9), "en": [["golem", 6, 30], ["shadow", 4, 28], ["shadow", 8, 33]]},
	{"r": Rect2i(2, 10, 10, 8), "en": [["bat", 4, 12], ["bat", 9, 12], ["shadow", 7, 15], ["slime", 3, 15]]},
	{"r": Rect2i(34, 25, 9, 11), "en": [["golem", 38, 30], ["slime", 36, 27], ["slime", 40, 28], ["bat", 36, 33], ["bat", 41, 33]]},
	{"r": Rect2i(18, 16, 8, 5), "en": []},
	{"r": Rect2i(13, 1, 18, 14), "en": []},
]

var main
var depth := 1                  # mağara katı: her Muhafız zaferinde bir derinleşir
var hit_dmg := 2
var codes := PackedByteArray()
var closed := PackedByteArray()
var seen_px := PackedByteArray()
var room_state: Array = []      # "idle", "fight", "clear"
var room_en: Array = []
var doors: Array = []
var pots: Array = []
var pot_tiles: Array = []
var chests := {}                # "C" / "H" -> sandık düğümü
var chest_t := {}               # "C" / "H" -> Vector2i
var stairs := Vector2i(-1, -1)
var spikes: Array = []
var spike_up := {}
var spike_t := 0.0
var torches: Array = []
var my_lights: Array = []
var my_halos: Array = []
var hazards: Array = []
var shots: Array = []
var boss = null
var boss_state := "sleep"       # sleep, fight, dying, dead
var boss_last := ARENA_C
var boss_end_t := 0.0
var boss_fx_t := 0.0
var portal := Vector2.INF
var explored: Image
var mini_tex: ImageTexture
var reveal_t := 0.0
var anim
var top
var glow


# ============================================================ kurulum
func build() -> void:
	position = ORIGIN
	z_index = -10
	depth = maxi(1, int(main.dg["depth"]))
	hit_dmg = 2 + (1 if depth >= 3 else 0) + (1 if depth >= 7 else 0)
	codes.resize(W * H)
	closed.resize(W * H)
	seen_px.resize(W * H)
	for j in H:
		var row: String = MAP[j]
		for i in W:
			var c: int = CODES.get(row[i], 0)
			codes[j * W + i] = c
			var t := Vector2i(i, j)
			if c == 5 and stairs.x < 0:
				stairs = t
			elif c == 6:
				spikes.append(t)
			elif c == 7:
				torches.append(t)
			elif c == 8:
				pot_tiles.append(t)
			elif c == 9:
				chest_t["C"] = t
			elif c == 10:
				chest_t["H"] = t
	for r in ROOMS.size():
		room_state.append("idle")
		room_en.append([])
	room_state[0] = "clear"
	room_state[5] = "clear"
	# zemin: arka plan + 8×8 karolu parçalar (görünmeyenler çizilmez)
	var bg := Bg.new()
	bg.z_index = -1
	add_child(bg)
	for pj in ceili(H / float(PIECE)):
		for pi in ceili(W / float(PIECE)):
			var pc := Piece.new()
			pc.dg = self
			pc.i0 = pi * PIECE
			pc.j0 = pj * PIECE
			add_child(pc)
	anim = Anim.new()
	anim.dg = self
	anim.z_index = 1
	add_child(anim)
	top = Top.new()
	top.dg = self
	top.z_index = 28
	add_child(top)
	glow = Glow.new()
	glow.dg = self
	glow.position = ORIGIN
	glow.material = main.glow.material
	main.glow.get_parent().add_child(glow)
	_build_doors()
	for t in pot_tiles:
		_make_pot(t)
	for k in chest_t:
		var done: bool = main.dg["key"] if k == "C" else main.dg["chest"]
		if not done:
			var ct: Vector2i = chest_t[k]
			var p = main._make_prop(6, Vector2i(1250 + ct.x, 1250 + ct.y), 0)
			chests[k] = p
	for t in torches:
		var tt: Vector2i = t
		var l: PointLight2D = main._add_light(ORIGIN + Vector2(tt.x * TILE + 16, tt.y * TILE + 44), 175.0, Color(1, 0.64, 0.32), 0.95, true)
		my_lights.append(l)
		var h := {"p": ORIGIN + Vector2(tt.x * TILE + 16, tt.y * TILE + 9), "r": 30.0, "c": Color(1, 0.6, 0.25, 0.7), "fire": true}
		main.halos.append(h)
		my_halos.append(h)
	var sl: PointLight2D = main._add_light(stairs_pos() + Vector2(0, 8), 150.0, Color(1, 0.93, 0.78), 0.7, true)
	my_lights.append(sl)
	if main.dg["boss"]:
		boss_state = "dead"
		room_state[BOSS_ROOM] = "clear"
		_open_portal()
	else:
		boss = main._make_enemy("boss", ORIGIN + ARENA_C + Vector2(0, -16))
		boss.mode = "sleep"
		boss.dung = true
		boss.room = BOSS_ROOM
		boss.spawn = 1.0
		boss.t = 0.0
		boss.hp = main.enemy_hp("boss", minf(1.6, 1.0 + 0.07 * (depth - 1)))
		boss.max_hp = boss.hp
		boss.sp *= minf(1.5, 1.0 + 0.05 * (depth - 1))
	explored = Image.create(W * 4, H * 4, false, Image.FORMAT_RGBA8)
	explored.fill(Color(0, 0, 0, 0))
	mini_tex = ImageTexture.create_from_image(explored)


func teardown() -> void:
	for d in doors:
		if is_instance_valid(d):
			d.queue_free()
	for p in pots:
		if is_instance_valid(p):
			p.queue_free()
	for k in chests:
		var c = chests[k]
		if is_instance_valid(c):
			c.queue_free()
	for l in my_lights:
		for i in range(main.lights.size() - 1, -1, -1):
			if main.lights[i]["l"] == l:
				main.lights.remove_at(i)
		l.queue_free()
	for h in my_halos:
		main.halos.erase(h)
	if is_instance_valid(glow):
		glow.queue_free()
	queue_free()


func _build_doors() -> void:
	var seen := {}
	for j in H:
		for i in W:
			var c := code(i, j)
			if (c != 3 and c != 4) or seen.has(Vector2i(i, j)):
				continue
			var horiz := code(i + 1, j) == c
			var grp: Array = []
			var k := 0
			while true:
				var nt := Vector2i(i + k, j) if horiz else Vector2i(i, j + k)
				if code(nt.x, nt.y) != c:
					break
				grp.append(nt)
				seen[nt] = true
				k += 1
			var d = Door.new()
			d.tiles = grp
			d.horiz = horiz
			d.boss = c == 4
			d.room = BOSS_ROOM if c == 4 else _room_for_door(grp[0])
			var a: Vector2i = grp[0]
			var b: Vector2i = grp[grp.size() - 1]
			if horiz:
				d.position = ORIGIN + Vector2(a.x * TILE, b.y * TILE + 30)
				d.span = (b.x - a.x + 1) * TILE
			else:
				d.position = ORIGIN + Vector2(a.x * TILE + 16, b.y * TILE + 30)
				d.span = (b.y - a.y + 1) * TILE
			if d.boss:
				d.locked = not main.dg["door"]
				d.lock_a = 1.0 if d.locked else 0.0
			main.ysort.add_child(d)
			doors.append(d)
			_apply_door(d)


func _room_for_door(t: Vector2i) -> int:
	for r in [1, 2, 3, 4]:
		var rr: Rect2i = ROOMS[r]["r"]
		if rr.grow(1).has_point(t):
			return r
	return -1


func _apply_door(d) -> void:
	var v := 1 if (d.target > 0.5 or d.locked) else 0
	for t in d.tiles:
		var tt: Vector2i = t
		closed[tt.y * W + tt.x] = v


func _set_doors(room: int, close: bool) -> void:
	for d in doors:
		if d.room == room:
			d.target = 1.0 if close else 0.0
			_apply_door(d)


func _make_pot(t: Vector2i) -> void:
	var p = Pot.new()
	p.tile = t
	p.position = ORIGIN + Vector2(t.x * TILE + 16, t.y * TILE + 22)
	main.ysort.add_child(p)
	pots.append(p)


func _open_portal() -> void:
	portal = ORIGIN + ARENA_C + Vector2(0, 40)
	var l: PointLight2D = main._add_light(portal + Vector2(0, -20), 190.0, Color(0.5, 0.95, 1.0), 1.0, true)
	my_lights.append(l)


# ============================================================ karolar ve çarpışma
func code(i: int, j: int) -> int:
	if i < 0 or j < 0 or i >= W or j >= H:
		return 0
	return codes[j * W + i]


static func _open(c: int) -> bool:
	return c >= 2 and c != 7


func _solid(i: int, j: int) -> bool:
	var c := code(i, j)
	if c <= 1 or c == 7:
		return true
	if c == 3 or c == 4:
		return closed[j * W + i] == 1
	return false


func lt(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - ORIGIN.x) / TILE), floori((p.y - ORIGIN.y) / TILE))


func wc(t: Vector2i) -> Vector2:
	return ORIGIN + Vector2(t.x * TILE + 16, t.y * TILE + 16)


func start_pos() -> Vector2:
	return stairs_pos() + Vector2(0, -64)


func stairs_pos() -> Vector2:
	return ORIGIN + Vector2(stairs.x * TILE + 32, stairs.y * TILE + 16)


func solid_at(p: Vector2) -> bool:
	var t := lt(p)
	return _solid(t.x, t.y)


func blocked(x: float, y: float, r: float) -> bool:
	var lx := x - ORIGIN.x
	var ly := y - ORIGIN.y
	var i0 := floori((lx - r) / TILE)
	var i1 := floori((lx + r) / TILE)
	var j0 := floori((ly - r) / TILE)
	var j1 := floori((ly + r) / TILE)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			if _solid(i, j):
				var cx := clampf(lx, i * TILE, i * TILE + TILE)
				var cy := clampf(ly, j * TILE, j * TILE + TILE)
				if (lx - cx) * (lx - cx) + (ly - cy) * (ly - cy) < r * r:
					return true
	var q := Vector2(x, y)
	for p in pots:
		if is_instance_valid(p) and not p.broken:
			var pp: Vector2 = p.position
			if q.distance_squared_to(pp) < (r + 9.0) * (r + 9.0):
				return true
	for k in chests:
		var c = chests[k]
		if is_instance_valid(c) and not c.opened:
			var cp: Vector2 = c.position
			if q.distance_squared_to(cp + Vector2(0, -3)) < (r + 11.0) * (r + 11.0):
				return true
	return false


# ============================================================ oyun akışı
func _process(_dt: float) -> void:
	anim.queue_redraw()
	top.queue_redraw()
	if is_instance_valid(glow):
		glow.queue_redraw()
	if main != null and main.glow != null:
		main.glow.queue_redraw()


func update(dt: float) -> void:
	var pp: Vector2 = main.player.position
	var pt := lt(pp)
	reveal_t -= dt
	if reveal_t <= 0.0:
		reveal_t = 0.2
		_reveal(pt, 6)
	# odalar
	for r in ROOMS.size():
		if r == BOSS_ROOM:
			continue
		var st: String = room_state[r]
		var en: Array = ROOMS[r]["en"]
		if st == "idle" and en.size() > 0:
			var rr: Rect2i = ROOMS[r]["r"]
			if rr.grow(-1).has_point(pt):
				_start_fight(r)
		elif st == "fight":
			var alive := 0
			for e in room_en[r]:
				if is_instance_valid(e) and e.dying < 0.0:
					alive += 1
			if alive == 0:
				_clear_room(r)
	# boss
	if boss_state == "sleep" and boss != null and Rect2i(15, 3, 14, 10).has_point(pt):
		wake_boss()
	if boss_state == "dying":
		boss_end_t -= dt
		boss_fx_t -= dt
		if boss_fx_t <= 0.0:
			boss_fx_t = 0.14
			var q := boss_last + Vector2(randf_range(-36, 36), randf_range(-80, -10))
			main.fx.burst(q, Color("9a9ca1") if randf() < 0.6 else Color("5ff2ff"), 10, 140.0)
			main.fx.sparks(q, 6)
			main.snd.play("tas_dusus", boss_last, -9.0, 0.2, 0.1)
			main.shake = maxf(main.shake, 5.0)
		if boss_end_t <= 0.0:
			_boss_finish()
	# dikenler
	spike_t += dt
	for s in spikes:
		var t: Vector2i = s
		var cyc := fposmod(spike_t + (1.2 if t.y == 22 else 0.0), 2.4)
		var up := cyc < 0.9
		var was: bool = spike_up.get(t, false)
		spike_up[t] = up
		if up and not was and wc(t).distance_to(pp) < 360.0:
			main.snd.play("diken", wc(t), -3.0, 0.1, 0.15)
		if up and t == pt and cyc > 0.06:
			main.hurt_player(1, wc(t) + Vector2(0, -4))
	# boss saldırıları
	for h in hazards:
		h["t"] -= dt
	var done: Array = []
	for h in hazards:
		if h["t"] <= 0.0:
			done.append(h)
	for h in done:
		hazards.erase(h)
		_impact(h)
	var keep: Array = []
	for s in shots:
		var p: Vector2 = s["p"] + s["v"] * dt
		s["p"] = p
		s["life"] -= dt
		var hit := false
		if p.distance_to(pp + Vector2(0, -4)) < 15.0:
			main.hurt_player(1, p)
			hit = true
		elif s["life"] <= 0.0 or solid_at(p):
			hit = true
		if hit:
			main.fx.burst(p + Vector2(0, -14), Color("ff8a7a"), 5, 80.0)
		else:
			keep.append(s)
	shots = keep


func _reveal(pt: Vector2i, R: int) -> void:
	var ch := false
	for j in range(pt.y - R, pt.y + R + 1):
		for i in range(pt.x - R, pt.x + R + 1):
			if i < 0 or j < 0 or i >= W or j >= H:
				continue
			if (i - pt.x) * (i - pt.x) + (j - pt.y) * (j - pt.y) > R * R:
				continue
			var k := j * W + i
			if seen_px[k] == 1:
				continue
			seen_px[k] = 1
			var c := codes[k]
			if c == 0:
				continue
			var col := Color("d9c79e")
			if c == 1 or c == 7:
				col = Color("5b4a3c")
			elif c == 3 or c == 4:
				col = Color("c0563c")
			elif c == 5:
				col = Color("7fd6ff")
			elif c == 6:
				col = Color("9c8f78")
			explored.fill_rect(Rect2i(i * 4, j * 4, 4, 4), col)
			ch = true
	if ch:
		mini_tex.update(explored)


func _start_fight(r: int) -> void:
	room_state[r] = "fight"
	_set_doors(r, true)
	main.snd.play("kapi", null, 0.0, 0.05)
	main.shake = maxf(main.shake, 4.0)
	main.haptic(30)
	var list: Array = []
	var spawns: Array = (ROOMS[r]["en"] as Array).duplicate()
	var rr: Rect2i = ROOMS[r]["r"]
	for x in floori((depth - 1) / 2.0):
		var src: Array = spawns[randi() % spawns.size()]
		for tries in 20:
			var tt := Vector2i(randi_range(rr.position.x + 1, rr.end.x - 2), randi_range(rr.position.y + 1, rr.end.y - 2))
			if code(tt.x, tt.y) == 2:
				spawns.append([src[0], tt.x, tt.y])
				break
	var hm: float = minf(1.7, 1.0 + 0.09 * (depth - 1))
	for d in spawns:
		var tp := Vector2i(int(d[1]), int(d[2]))
		var e = main._make_enemy(str(d[0]), wc(tp) + Vector2(0, 6))
		e.dung = true
		e.room = r
		e.sight = 900.0
		e.hp = roundi(e.hp * hm)
		e.atk += (1 if depth >= 4 else 0) + (1 if depth >= 9 else 0)
		e.coin_mul = 1.5 + 0.3 * (depth - 1)
		if depth >= 2 and randf() < minf(0.4, 0.1 * (depth - 1)):
			main.make_elite(e)
		e.max_hp = e.hp
		list.append(e)
		main.fx.burst(e.position + Vector2(0, -10), Color(0.62, 0.5, 0.95), 10, 110.0)
		main.ground_fx.ring(e.position, 26.0, Color(0.7, 0.55, 1.0), 0.5, 2.0)
	room_en[r] = list
	main.toast("Kapılar kapandı!")


func _clear_room(r: int) -> void:
	room_state[r] = "clear"
	room_en[r] = []
	main.add_xp(20 * depth)
	_set_doors(r, false)
	main.snd.play("kapi", null, -3.0, 0.05)
	main.toast("Kapılar açıldı")
	var rr: Rect2i = ROOMS[r]["r"]
	var c := ORIGIN + Vector2(rr.position.x + rr.size.x / 2.0, rr.position.y + rr.size.y / 2.0) * TILE
	if randf() < 0.5:
		main._drop("heart", c, 1)
	for i in 4:
		main._drop("coin", c, 1)


# ============================================================ etkileşim
func find_interact(pp: Vector2):
	var best = null
	var bd := 56.0
	var d := pp.distance_to(stairs_pos())
	if d < bd:
		bd = d
		best = {"kind": "dg_exit", "label": "Çık"}
	if portal != Vector2.INF:
		d = pp.distance_to(portal)
		if d < bd:
			bd = d
			best = {"kind": "dg_exit", "label": "Işınlan"}
	for k in chests:
		var c = chests[k]
		if is_instance_valid(c) and not c.opened:
			var cp: Vector2 = c.position
			d = pp.distance_to(cp + Vector2(0, -4)) - 6.0
			if d < bd:
				bd = d
				best = {"kind": "dg_chest", "id": k, "label": "Aç"}
	if not main.dg["door"]:
		d = pp.distance_to(ORIGIN + Vector2(704, 16 * TILE + 6))
		if d < minf(bd, 60.0):
			best = {"kind": "dg_door", "label": "Kapı"}
	return best


func open_chest(k: String) -> void:
	var c = chests.get(k)
	if c == null or not is_instance_valid(c):
		return
	var room := 3 if k == "C" else 4
	if room_state[room] == "fight":
		main.toast("Önce yaratıkları yen!")
		return
	var pos: Vector2 = c.position + Vector2(0, -8)
	c.open_chest()
	chests.erase(k)
	main.add_xp(40)
	main.snd.play("sandik")
	main.fx.burst(pos, Color("ffd34d"), 26, 160.0)
	main.fx.sparks(pos + Vector2(0, -6), 16)
	main.ground_fx.ring(pos, 70.0, Color(1, 0.86, 0.35), 0.7, 4.0)
	main.shake = 6.0
	main.haptic(60)
	if k == "C":
		main.dg["key"] = true
		main.snd.play("anahtar", null, 0.0, 0.0)
		main.hud.show_banner("BÜYÜK ANAHTAR", "Muhafızın taş kapısını açar")
		for i in 4:
			main._drop("coin", pos, 2)
	else:
		main.dg["chest"] = true
		for i in 10:
			main._drop("coin", pos, 5)
		main.inv["iksir"] += 2
		main.hp = main.max_hp
		main.fx.text(pos + Vector2(0, -34), "2 Şifa İksiri!", Color("ff6b81"), true)
	main.save_game()


func try_door() -> void:
	if main.dg["door"]:
		return
	if not main.dg["key"]:
		main.open_dialog("Taş Kapı", "Kapının ortasında kocaman bir kilit var. Üstüne eski harflerle şöyle kazınmış:\n\n\"Anahtar, dikenli geçidin sonundaki odada saklı.\"", [{"l": "Tamam"}])
		return
	main.dg["door"] = true
	for d in doors:
		if d.boss:
			d.locked = false
			_apply_door(d)
	main.snd.play("kapi", null, 2.0, 0.0)
	main.shake = 8.0
	main.haptic(80)
	main.toast("Taş kapı açıldı")
	main.save_game()


func nearest_pot(pp: Vector2, rng: float) -> Dictionary:
	var best := {}
	var bd := rng
	for p in pots:
		if is_instance_valid(p) and not p.broken:
			var q: Vector2 = p.position
			var d := q.distance_to(pp) - 8.0
			if d < bd:
				bd = d
				best = {"p": q + Vector2(0, -8)}
	return best


func hit_pots(f: Vector2, extra: float) -> bool:
	var hit := false
	for p in pots:
		if is_instance_valid(p) and not p.broken:
			var q: Vector2 = p.position
			if (q + Vector2(0, -8)).distance_to(f) < 30.0 + extra:
				_break_pot(p)
				hit = true
	return hit


func _break_pot(p) -> void:
	p.broken = true
	var c: Vector2 = p.position + Vector2(0, -8)
	main.snd.play("kup", c, 0.0, 0.12)
	main.fx.burst(c, Color("b0643a"), 12, 130.0)
	main.fx.dust(c + Vector2(0, 6), Color(0.6, 0.5, 0.4, 0.7), 3)
	main.haptic(15)
	var r := randf()
	if r < 0.5:
		for i in randi_range(1, 3):
			main._drop("coin", c, 1)
	elif r < 0.68:
		main._drop("heart", c, 1)
	p.queue_free()


## Görev oku için zindandaki sıradaki hedef
func objective() -> Dictionary:
	if not main.dg["key"] and chests.has("C"):
		return {"p": wc(chest_t["C"]) + Vector2(0, 8), "h": 36.0, "hint": ""}
	if not main.dg["door"]:
		return {"p": ORIGIN + Vector2(704, 16 * TILE + 4), "h": 58.0, "hint": ""}
	if boss_state == "sleep" and boss != null and is_instance_valid(boss):
		return {"p": boss.position, "h": 110.0, "hint": ""}
	if boss_state == "fight" or boss_state == "dying":
		return {"hint": "Kadim Muhafız'ı yen!"}
	if portal != Vector2.INF:
		return {"p": portal, "h": 56.0, "hint": ""}
	return {"p": stairs_pos(), "h": 20.0, "hint": ""}


# ============================================================ Kadim Muhafız
func wake_boss() -> void:
	if boss_state != "sleep" or boss == null or not is_instance_valid(boss):
		return
	boss_state = "fight"
	boss.mode = "wake"
	boss.mt = 1.6
	_set_doors(BOSS_ROOM, true)
	main.snd.play("boss_kukre", null, 2.0, 0.0)
	main.snd.play("kapi", null, -2.0, 0.0)
	main.shake = 12.0
	main.haptic(120)
	main.hud.show_banner("KADİM MUHAFIZ", "Mağaranın bekçisi uyandı!")


func boss_ai(e, dt: float) -> void:
	var pp: Vector2 = main.player.position
	var dv: Vector2 = pp - e.position
	var d := maxf(dv.length(), 0.001)
	e.mt -= dt
	var m: String = e.mode
	if m == "sleep":
		e.arm = 0.0
		return
	var fast := _boss_fast(e)
	if m == "wake":
		e.arm = 0.6 + sin(e.t * 18.0) * 0.2
		if e.mt <= 0.0:
			_boss_walk(e, 1.0)
	elif m == "walk":
		e.arm = move_toward(e.arm, 0.0, dt * 3.0)
		if d > e.r + 18.0:
			main._move_body(e, dv / d * e.sp * fast * dt, e.r * 0.75)
		if randf() < dt * 3.0:
			main.fx.dust(e.position + Vector2(randf_range(-22, 22), 0), Color(0.6, 0.57, 0.5, 0.6), 1)
		if e.mt <= 0.0:
			_boss_choose(e, d)
	elif m == "slam":
		e.arm = minf(1.0, e.arm + dt * 2.6)
		if e.mt <= 0.0:
			e.arm = 0.0
			e.wave_n -= 1
			if e.wave_n > 0:
				_boss_slam(e, 0.62)   # öfkeliyken arka arkaya vurur
			else:
				e.mode = "recover"
				e.mt = 0.8 / fast
	elif m == "charge_w":
		# işaret: hangi yöne koşacağı yerde görünür, son anda yön kilitlenir
		e.arm = 0.35 + sin(e.t * 26.0) * 0.1
		e.st_t = e.mt
		if e.mt > 0.3:
			e.aim = dv / d
		if randf() < dt * 16.0:
			main.fx.dust(e.position - e.aim * 26.0, Color(0.6, 0.57, 0.5, 0.8), 1)
		if e.mt <= 0.0:
			e.st = ""
			e.mode = "charge"
			e.mt = 0.95
			main.snd.play("kosu", e.position, 2.0, 0.05)
	elif m == "charge":
		var was: Vector2 = e.position
		var st: Vector2 = e.aim * (310.0 + 25.0 * e.phase) * dt
		main._move_body(e, st, e.r * 0.75)
		main.shake = maxf(main.shake, 3.0)
		if randf() < dt * 30.0:
			main.fx.dust(e.position, Color(0.62, 0.58, 0.52, 0.8), 1)
		if d < e.r + 16.0:
			main.hurt_player(hit_dmg + 1, e.position)
		if was.distance_to(e.position) < st.length() * 0.35:
			# duvara çarptı: sersemler (daha çok hasar alır), tavandan kaya düşer
			main.snd.play("boss_vurus", e.position, 2.0, 0.05)
			main.shake = maxf(main.shake, 12.0)
			main.haptic(60)
			e.st = "stun"
			e.st_d = 1.8
			e.mode = "dizzy"
			e.mt = 1.8
			_drop_rocks(2 + e.phase, 60.0, 170.0)
		elif e.mt <= 0.0:
			e.mode = "recover"
			e.mt = 0.7
	elif m == "dizzy":
		e.arm = 0.0
		e.st_t = e.mt
		if e.mt <= 0.0:
			e.st = ""
			_boss_walk(e, 0.7)
	elif m == "rocks":
		e.arm = 0.5 + sin(e.t * 10.0) * 0.15
		if e.mt <= 0.0:
			_boss_walk(e, 0.9)
	elif m == "shards":
		e.arm = 0.8
		if e.wave_n < (3 if e.phase < 3 else 4) and e.mt <= 1.3 - e.wave_n * (0.45 if e.phase < 3 else 0.36):
			_shard_wave(e, e.wave_n)
			e.wave_n += 1
		if e.mt <= 0.0:
			_boss_walk(e, 0.8)
	elif m == "stagger":
		e.arm = 0.3 + sin(e.t * 30.0) * 0.12
		if e.mt <= 0.0:
			_summon_bats(e, 2 if e.phase == 2 else 3)
			_boss_walk(e, 0.6)
	elif m == "recover":
		e.arm = move_toward(e.arm, 0.0, dt * 3.0)
		if e.mt <= 0.0:
			_boss_walk(e, randf_range(0.9, 1.6) / fast)
	# öfke evresi
	var busy: bool = m == "slam" or m == "charge" or m == "charge_w" or m == "dizzy" or m == "stagger"
	if not busy and ((e.phase == 1 and e.hp * 100 <= e.max_hp * 65) or (e.phase == 2 and e.hp * 100 <= e.max_hp * 28)):
		e.phase += 1
		main._drop("heart", e.position + Vector2(0, 30), 1)
		e.mode = "stagger"
		e.mt = 1.4
		main.snd.play("boss_kukre", null, 3.0, 0.0)
		main.shake = 12.0
		main.haptic(90)
		main.toast("Muhafız öfkelendi!" if e.phase == 2 else "Muhafız çıldırdı!")
		main.fx.burst(e.position + Vector2(0, -60), Color("ff5a4a"), 30, 200.0)
	if d < e.r + 12.0 and m != "dizzy" and m != "stagger":
		main.hurt_player(hit_dmg - 1, e.position)


func _boss_fast(e) -> float:
	return [1.0, 1.0, 1.25, 1.4][clampi(e.phase, 0, 3)]


func _boss_slam(e, t: float) -> void:
	e.mode = "slam"
	e.mt = t
	var dir: Vector2 = (main.player.position - e.position).normalized()
	hazards.append({"k": "slam", "p": e.position + dir * 44.0, "r": 82.0, "t": e.mt, "t0": e.mt})


## Oyuncunun çevresine kaya düşürür (yere önce kırmızı çember düşer)
func _drop_rocks(n: int, r0: float, r1: float) -> void:
	var pp: Vector2 = main.player.position
	for i in n:
		var a := randf() * TAU
		var q := pp + Vector2(cos(a), sin(a)) * randf_range(r0, r1) * (0.0 if i == 0 else 1.0)
		if blocked(q.x, q.y, 8.0):
			continue
		var tt := 1.0 + i * 0.18
		hazards.append({"k": "rock", "p": q, "r": 34.0, "t": tt, "t0": tt})


func _boss_walk(e, t: float) -> void:
	e.mode = "walk"
	e.mt = t


func _boss_choose(e, d: float) -> void:
	var fast := _boss_fast(e)
	var r := randf()
	if d < 125.0 and r < 0.6:
		e.wave_n = [1, 1, 2, 3][clampi(e.phase, 0, 3)]
		_boss_slam(e, maxf(0.68, 0.88 / fast))
		main.snd.play("boss_kukre", e.position, -7.0, 0.1)
	elif d > 90.0 and r < 0.42:
		e.mode = "charge_w"
		e.mt = maxf(0.7, 0.95 / fast)
		e.st = "wind"
		e.st_t = e.mt
		e.st_d = e.mt
		e.aim = (main.player.position - e.position).normalized()
		main.snd.play("boss_kukre", e.position, -2.0, 0.08)
	elif e.phase >= 2 and r < 0.72:
		e.mode = "shards"
		e.mt = 1.7
		e.wave_n = 0
		main.snd.play("boss_kukre", e.position, -5.0, 0.1)
	else:
		e.mode = "rocks"
		var n: int = 2 + e.phase * 2
		e.mt = 1.0 + n * 0.18
		_drop_rocks(n, 45.0, 135.0)
		main.snd.play("boss_kukre", e.position, -4.0, 0.1)
		main.shake = maxf(main.shake, 5.0)


func _shard_wave(e, k: int) -> void:
	var n := 12
	var off := (PI / n) * (k % 2)
	for i in n:
		var a := TAU * i / n + off
		var dir := Vector2(cos(a), sin(a))
		shots.append({"p": e.position + dir * 30.0, "v": dir * 165.0, "life": 3.5, "a": a})
	main.snd.play("kristal", e.position, -2.0, 0.08)


func _summon_bats(e, n: int) -> void:
	for i in n:
		var q: Vector2 = e.position + Vector2(-70.0 if i % 2 == 0 else 70.0, -10.0)
		if blocked(q.x, q.y, 10.0):
			q = e.position + Vector2(0, 60)
		var b = main._make_enemy("bat", q)
		b.dung = true
		b.room = BOSS_ROOM
		b.sight = 900.0
		main.fx.burst(q + Vector2(0, -16), Color(0.55, 0.35, 0.8), 12, 120.0)


func _impact(h: Dictionary) -> void:
	var p: Vector2 = h["p"]
	var r: float = h["r"]
	var pp: Vector2 = main.player.position
	if h["k"] == "slam":
		main.snd.play("boss_vurus", p, 2.0, 0.05)
		main.shake = maxf(main.shake, 11.0)
		main.haptic(50)
		main.ground_fx.ring(p, r, Color(1, 0.75, 0.5), 0.5, 5.0)
		for i in 14:
			main.fx.dust(p + Vector2(randf_range(-r, r) * 0.8, randf_range(-r, r) * 0.5), Color(0.62, 0.58, 0.52, 0.8), 1)
		main.fx.burst(p, Color("8d8f94"), 12, 160.0)
		if pp.distance_to(p) < r + 4.0:
			main.hurt_player(hit_dmg, p)
	else:
		main.snd.play("tas_dusus", p, 0.0, 0.1)
		main.shake = maxf(main.shake, 5.0)
		main.ground_fx.ring(p, r + 6.0, Color(0.85, 0.8, 0.7), 0.45, 3.0)
		main.fx.burst(p + Vector2(0, -6), Color("8d8f94"), 14, 150.0)
		main.fx.dust(p, Color(0.62, 0.58, 0.52, 0.8), 6)
		if pp.distance_to(p) < r:
			main.hurt_player(hit_dmg, p)


func boss_down(e) -> void:
	boss_state = "dying"
	boss_last = e.position
	boss_end_t = 2.2
	boss_fx_t = 0.0
	hazards.clear()
	shots.clear()
	main.snd.play("boss_kukre", null, 3.0, 0.0)
	main.shake = 14.0
	main.haptic(200)
	for o in main.enemies:
		if o != e and o.dying < 0.0 and o.room == BOSS_ROOM:
			main._kill_enemy(o)


func _boss_finish() -> void:
	boss_state = "dead"
	boss = null
	var bp := boss_last
	main.dg["boss"] = true
	main.dg["kills"] = int(main.dg["kills"]) + 1
	main.dg["depth"] = depth + 1
	room_state[BOSS_ROOM] = "clear"
	_set_doors(BOSS_ROOM, false)
	_open_portal()
	var per := 2 + (depth - 1)
	for i in 30:
		main._drop("coin", bp, per)
	main.boss_bonus = 30 * per
	main._drop("heart", bp, 1)
	var gain := ""
	if depth == 1:
		main.bonus += 1
		gain = "+1 kalp  •  +1 güç" if main.add_heart() else "+1 güç"
	elif depth % 2 == 1:
		main.bonus += 1
		gain = "+1 güç"
	else:
		main.inv["iksir"] += 2
		gain = "2 Şifa İksiri"
	main.hp = main.max_hp
	main.fx.burst(bp + Vector2(0, -30), Color("ffd34d"), 40, 220.0)
	main.ground_fx.ring(bp, 120.0, Color(1, 0.86, 0.35), 0.9, 5.0)
	main.hud.show_banner("MUHAFIZ YENİLDİ!", I18N.t(gain) + "  •  " + I18N.t("%d altın" % (30 * per)) + "  •  " + I18N.t("Sıradaki: Kat %d" % (depth + 1)))
	main.snd.play("zafer", null, 0.0, 0.0)
	main.on_boss_killed()
	main.save_game()


# ============================================================ çizim yardımcıları
func draw_tile(ci: CanvasItem, i: int, j: int) -> void:
	var c := code(i, j)
	if c == 0:
		return
	var x := float(i * TILE)
	var y := float(j * TILE)
	if c == 1 or c == 7:
		_wall(ci, i, j, x, y, c == 7)
		return
	var h := DU.hs(i, j, 3)
	ci.draw_rect(Rect2(x, y, 32, 32), Color("2c2832"))
	var base := Color("5d5664").lerp(Color("4a4451"), h)
	if DU.hs(i, j, 5) < 0.3:
		DU.frr(ci, x + 1, y + 1, 30, 14.5, 3, base)
		DU.frr(ci, x + 1, y + 16.5, 30, 14.5, 3, base.lerp(Color("4f4956"), 0.5))
	else:
		DU.frr(ci, x + 1, y + 1, 30, 30, 4, base)
	ci.draw_rect(Rect2(x + 3, y + 2, 26, 2), Color(1, 1, 1, 0.05))
	if DU.hs(i, j, 7) < 0.15:
		var a := DU.hs(i, j, 8)
		ci.draw_polyline(PackedVector2Array([Vector2(x + 6 + a * 8, y + 6), Vector2(x + 14 + a * 6, y + 15), Vector2(x + 12 + a * 10, y + 26)]), Color(0, 0, 0, 0.3), 1.0)
	if DU.hs(i, j, 9) < 0.1:
		DU.fe(ci, x + 8 + h * 16, y + 22, 6, 2.6, Color(0.32, 0.44, 0.26, 0.5))
	if DU.hs(i, j, 11) < 0.12:
		DU.fc(ci, x + 6 + h * 20, y + 10 + DU.hs(i, j, 12) * 14, 1.6, Color("6e6774"))
	match c:
		3, 4:
			if code(i + 1, j) == c or code(i - 1, j) == c:
				ci.draw_rect(Rect2(x, y + 11, 32, 9), Color("38333d"))
			else:
				ci.draw_rect(Rect2(x + 11, y, 9, 32), Color("38333d"))
		5:
			for k in 4:
				DU.frr(ci, x + 1, y + 2 + k * 7.5, 30, 6, 1.5, Color("777181").lerp(Color("a8a3b0"), k / 3.0))
		6:
			for a in 3:
				for b in 3:
					DU.fc(ci, x + 7 + a * 9, y + 7 + b * 9, 2.0, Color("19161c"))
	if _wallish(code(i, j - 1)):
		ci.draw_rect(Rect2(x, y, 32, 14), Color(0, 0, 0, 0.2))
		ci.draw_rect(Rect2(x, y, 32, 6), Color(0, 0, 0, 0.18))
	if _wallish(code(i - 1, j)):
		ci.draw_rect(Rect2(x, y, 4, 32), Color(0, 0, 0, 0.15))


static func _wallish(c: int) -> bool:
	return c <= 1 or c == 7


func _wall(ci: CanvasItem, i: int, j: int, x: float, y: float, torch: bool) -> void:
	if _open(code(i, j + 1)):
		ci.draw_rect(Rect2(x, y, 32, 32), Color("3a3238"))
		ci.draw_rect(Rect2(x, y, 32, 9), Color("27222c"))
		ci.draw_rect(Rect2(x, y + 8, 32, 1.5), Color("4b4352"))
		if _open(code(i, j - 1)):
			ci.draw_rect(Rect2(x, y, 32, 2), Color("4b4352"))
		for row in 3:
			var by := y + 10.0 + row * 7.3
			var off := 8.0 if (row + i) % 2 == 1 else 0.0
			for k in range(-1, 3):
				var bx0 := maxf(x + k * 16.0 + off + 0.6, x)
				var bx1 := minf(x + k * 16.0 + off + 15.4, x + 32.0)
				if bx1 - bx0 < 1.0:
					continue
				var hb := DU.hs(i * 4 + k, j * 3 + row, 13)
				ci.draw_rect(Rect2(bx0, by + 0.6, bx1 - bx0, 6.2), Color("6b5e5b").lerp(Color("564a4a"), hb))
				ci.draw_rect(Rect2(bx0, by + 0.6, bx1 - bx0, 1.2), Color(1, 1, 1, 0.06))
		DU.vgrad(ci, x, y + 22, 32, 10, Color(0, 0, 0, 0), Color(0, 0, 0, 0.3))
		if _open(code(i - 1, j)):
			ci.draw_rect(Rect2(x, y, 2, 32), Color(0, 0, 0, 0.35))
		if _open(code(i + 1, j)):
			ci.draw_rect(Rect2(x + 30, y, 2, 32), Color(0, 0, 0, 0.35))
		if torch:
			ci.draw_line(Vector2(x + 16, y + 23), Vector2(x + 16, y + 11), Color("5a3a1e"), 3.0)
			DU.frr(ci, x + 12, y + 20, 8, 5, 1.5, Color("2a2a30"))
	else:
		ci.draw_rect(Rect2(x, y, 32, 32), Color("1f1b24"))
		for k in 3:
			var hx := DU.hs(i, j, 20 + k)
			var hy := DU.hs(i, j, 30 + k)
			DU.fe(ci, x + 5 + hx * 22, y + 5 + hy * 22, 3 + hx * 3, 2 + hy * 2, Color(1, 1, 1, 0.035))
		if _open(code(i, j - 1)):
			ci.draw_rect(Rect2(x, y, 32, 3), Color("4a4252"))
		if _open(code(i - 1, j)):
			ci.draw_rect(Rect2(x, y, 3, 32), Color("383140"))
		if _open(code(i + 1, j)):
			ci.draw_rect(Rect2(x + 29, y, 3, 32), Color("383140"))


# ============================================================ düğümler
class Bg:
	extends Node2D

	func _draw() -> void:
		draw_rect(Rect2(-1600, -1600, W * TILE + 3200, H * TILE + 3200), Color.BLACK)


class Piece:
	extends Node2D
	var dg
	var i0 := 0
	var j0 := 0

	func _draw() -> void:
		for j in range(j0, mini(j0 + PIECE, H)):
			for i in range(i0, mini(i0 + PIECE, W)):
				dg.draw_tile(self, i, j)


## Zemin üstü hareketli şeyler: dikenler, boss çemberi, düşen kaya gölgeleri, portal tabanı
class Anim:
	extends Node2D
	var dg

	func _draw() -> void:
		var D = dg
		var M = D.main
		var rt: float = M.real_time
		# boss çemberi
		var awake: bool = D.boss_state == "fight"
		var ca := 0.25 + (0.25 + 0.15 * sin(rt * 4.0) if awake else 0.0)
		draw_arc(ARENA_C, 92.0, 0, TAU, 64, Color(0.12, 0.1, 0.16, 0.8), 5.0, true)
		draw_arc(ARENA_C, 92.0, 0, TAU, 64, Color(0.55, 0.85, 0.95, ca), 1.5, true)
		draw_arc(ARENA_C, 70.0, 0, TAU, 48, Color(0.12, 0.1, 0.16, 0.6), 3.0, true)
		for k in 8:
			var a := TAU * k / 8.0 + 0.2
			var q := ARENA_C + Vector2(cos(a), sin(a)) * 81.0
			draw_line(q + Vector2(-4, -4), q + Vector2(4, 4), Color(0.55, 0.85, 0.95, ca), 1.4, true)
			draw_line(q + Vector2(4, -4), q + Vector2(-4, 4), Color(0.55, 0.85, 0.95, ca * 0.7), 1.4, true)
		# dikenler
		for s in D.spikes:
			var t: Vector2i = s
			var cyc := fposmod(D.spike_t + (1.2 if t.y == 22 else 0.0), 2.4)
			var hgt := 0.0
			if cyc < 0.9:
				hgt = minf(1.0, cyc / 0.06) * (1.0 if cyc < 0.8 else (0.9 - cyc) / 0.1)
			elif cyc > 2.05:
				hgt = 0.18
			if hgt < 0.08:
				continue
			var x := t.x * 32.0
			var y := t.y * 32.0
			for a in 3:
				for b in 3:
					var bx := x + 7 + a * 9
					var by := y + 8 + b * 9
					DU.fp(self, [bx - 2.6, by, bx, by - 10.0 * hgt, bx + 2.6, by], Color("8c919c"))
					draw_line(Vector2(bx - 0.6, by), Vector2(bx - 0.2, by - 9.0 * hgt), Color("d6dae2"), 0.9)
		# düşen kayaların gölgesi
		for h in D.hazards:
			if h["k"] == "rock":
				var p: Vector2 = h["p"] - ORIGIN
				var k := 1.0 - clampf(h["t"] / h["t0"], 0.0, 1.0)
				DU.fe(self, p.x, p.y, 6.0 + 16.0 * k, 2.4 + 6.0 * k, Color(0, 0, 0, 0.15 + 0.35 * k))
		# portal tabanı
		if D.portal != Vector2.INF:
			var pp: Vector2 = D.portal - ORIGIN
			DU.fe(self, pp.x, pp.y, 30, 10, Color(0.1, 0.09, 0.13))
			draw_arc(pp, 28.0, 0, TAU, 40, Color("6a6474"), 3.0, true)


## Düşen kayalar ve kristal parçalar (karakterlerin üstünde)
class Top:
	extends Node2D
	var dg

	func _draw() -> void:
		var D = dg
		for h in D.hazards:
			if h["k"] != "rock":
				continue
			var p: Vector2 = h["p"] - ORIGIN
			var f: float = clampf(h["t"] / h["t0"], 0.0, 1.0)
			var hgt := pow(f, 1.5) * 340.0
			var c := p + Vector2(0, -hgt - 12.0)
			DU.shapes(self, [["e", c.x, c.y, 15, 12, 0.3, Color("7d7a80")]], 2.4, Color("1c1b22"))
			DU.fe(self, c.x - 4, c.y - 4, 6, 4, Color("a3a0a8"), 0.3)
			DU.fc(self, c.x + 5, c.y + 3, 2, Color("5c5a62"))
		for s in D.shots:
			var p: Vector2 = s["p"] - ORIGIN + Vector2(0, -16)
			var a: float = s["a"]
			draw_set_transform(p, a)
			DU.fp(self, [9, 0, 0, -3.5, -7, 0, 0, 3.5], Color("ffb3a6"))
			DU.fp(self, [6, 0, 0, -1.5, -3, 0, 0, 1.5], Color.WHITE)
			draw_set_transform(Vector2.ZERO)


## Toplamalı ışıltılar: meşale alevleri, uyarı çemberleri, portal, boss gözleri
class Glow:
	extends Node2D
	var dg

	func _draw() -> void:
		var D = dg
		var M = D.main
		if M == null:
			return
		var rt: float = M.real_time
		var tex: Texture2D = M.light_tex
		for t in D.torches:
			var tt: Vector2i = t
			var fp := Vector2(tt.x * 32.0 + 16.0, tt.y * 32.0 + 9.0)
			var fl := 1.0 + sin(rt * 13.0 + tt.x * 1.7) * 0.12 + sin(rt * 7.3 + tt.y) * 0.08
			DU.fe(self, fp.x, fp.y - 1, 5.0 * fl, 9.0 * fl, Color(1, 0.4, 0.1, 0.55))
			DU.fe(self, fp.x, fp.y, 3.4, 6.2 * fl, Color(1, 0.72, 0.3, 0.85))
			DU.fe(self, fp.x, fp.y + 1.5, 1.8, 3.4, Color(1, 0.96, 0.75, 1.0))
		# merdivenden giren gün ışığı
		var sp: Vector2 = D.stairs_pos() - ORIGIN
		if tex != null:
			draw_texture_rect(tex, Rect2(sp + Vector2(-60, -40), Vector2(120, 90)), false, Color(1, 0.95, 0.8, 0.22))
		# uyarı çemberleri
		for h in D.hazards:
			var p: Vector2 = h["p"] - ORIGIN
			var r: float = h["r"]
			var k := 1.0 - clampf(h["t"] / h["t0"], 0.0, 1.0)
			draw_circle(p, r, Color(1, 0.12, 0.08, 0.1 + 0.2 * k))
			draw_arc(p, r, 0, TAU, 48, Color(1, 0.3, 0.18, 0.75), 3.0, true)
			draw_arc(p, maxf(2.0, r * k), 0, TAU, 40, Color(1, 0.55, 0.3, 0.6), 2.0, true)
		for s in D.shots:
			var p: Vector2 = s["p"] - ORIGIN + Vector2(0, -16)
			DU.fc(self, p.x, p.y, 9, Color(1, 0.3, 0.2, 0.35))
		# boss gözleri
		if D.boss != null and is_instance_valid(D.boss) and D.boss.mode != "sleep" and D.boss.dying < 0.0:
			var bp: Vector2 = D.boss.position - ORIGIN
			var cc := Color(0.37, 0.95, 1.0, 0.45) if D.boss.phase == 1 else (Color(1, 0.35, 0.25, 0.55) if D.boss.phase == 2 else Color(1, 0.7, 0.2, 0.6))
			for sx in [-8.0, 8.0]:
				var ex: float = sx
				DU.fc(self, bp.x + ex, bp.y - 71, 8, cc)
		# portal
		if D.portal != Vector2.INF:
			var pc: Vector2 = D.portal - ORIGIN + Vector2(0, -30)
			if tex != null:
				draw_texture_rect(tex, Rect2(pc - Vector2(70, 70), Vector2(140, 140)), false, Color(0.4, 0.9, 1.0, 0.35))
			draw_set_transform(pc, 0.0, Vector2(1.0, 1.45))
			for k in 4:
				var rr := 20.0 - k * 4.0
				var a0 := rt * (2.0 + k) + k
				draw_arc(Vector2.ZERO, rr, a0, a0 + 4.2, 24, Color(0.45, 0.95, 1.0, 0.5 + k * 0.12), 2.5, true)
			DU.fc(self, 0, 0, 7, Color(0.8, 1.0, 1.0, 0.5))
			draw_set_transform(Vector2.ZERO)
			for k in 8:
				var ph := fposmod(rt * 0.6 + k / 8.0, 1.0)
				var a := k * 2.1 + rt * 0.4
				var q := pc + Vector2(cos(a) * 22.0 * (1.0 - ph), 26.0 - ph * 70.0)
				DU.fc(self, q.x, q.y, 1.8 * (1.0 - ph) + 0.4, Color(0.7, 1.0, 1.0, 1.0 - ph))


## Kapı: odadaki parmaklıklar yerden yükselir; boss kapısı kilitliyken taş kapıdır
class Door:
	extends Node2D
	var tiles: Array = []
	var horiz := true
	var room := -1
	var boss := false
	var span := 64.0
	var prog := 0.0
	var target := 0.0
	var locked := false
	var lock_a := 0.0

	func _process(dt: float) -> void:
		var ch := false
		if prog != target:
			prog = move_toward(prog, target, dt * 3.5)
			ch = true
		var want := 1.0 if locked else 0.0
		if lock_a != want:
			lock_a = move_toward(lock_a, want, dt * 0.9)
			ch = true
		if ch:
			queue_redraw()

	func _draw() -> void:
		if lock_a > 0.01:
			_stone()
		if prog > 0.01:
			if horiz:
				_bars_h()
			else:
				_bars_v()

	func _bars_h() -> void:
		var hgt := 46.0 * prog
		draw_rect(Rect2(0, -3, span, 5), Color(0.05, 0.04, 0.06, 0.8))
		var n := int(span / 9.0)
		for k in n + 1:
			var x := 3.0 + k * (span - 6.0) / n
			draw_line(Vector2(x, 0), Vector2(x, -hgt), Color("2a2c33"), 4.0)
			draw_line(Vector2(x - 0.8, 0), Vector2(x - 0.8, -hgt), Color("7d828e"), 1.2)
			if prog > 0.15:
				DU.fp(self, [x - 2.6, -hgt, x, -hgt - 5.0 * prog, x + 2.6, -hgt], Color("9aa0ab"))
		for yy in [0.3, 0.75]:
			var y: float = -hgt * float(yy)
			draw_line(Vector2(1, y), Vector2(span - 1, y), Color("2a2c33"), 4.0)
			draw_line(Vector2(1, y - 1), Vector2(span - 1, y - 1), Color("6d727d"), 1.2)

	func _bars_v() -> void:
		var hgt := 12.0 * prog
		draw_rect(Rect2(-3, -span + 2, 6, span - 2), Color(0.05, 0.04, 0.06, 0.8))
		var n := 7
		for k in range(n - 1, -1, -1):
			var y := -4.0 - k * (span - 8.0) / (n - 1)
			draw_line(Vector2(0, y), Vector2(0, y - hgt), Color("2a2c33"), 5.0)
			draw_line(Vector2(-1, y), Vector2(-1, y - hgt), Color("7d828e"), 1.2)
			DU.fc(self, 0, y - hgt, 3.0, Color("2a2c33"))
			DU.fc(self, -0.5, y - hgt - 0.5, 2.0, Color("aab0bb"))

	func _stone() -> void:
		var hh := 52.0 * lock_a
		DU.frr(self, -4, -hh - 3, span + 8, hh + 3, 3, Color("221e27"))
		for s in 2:
			var x := 1.0 + s * span / 2.0
			DU.vgrad(self, x, -hh, span / 2.0 - 2.0, hh, Color("7a7381"), Color("4c4552"))
			draw_rect(Rect2(x + 3, -hh + 4, span / 2.0 - 8.0, 1.5), Color(1, 1, 1, 0.1))
			for r in 3:
				var ry := -hh + 14.0 + r * 12.0
				if ry < -4.0:
					draw_line(Vector2(x + 6, ry), Vector2(x + span / 2.0 - 8.0, ry), Color(0.37, 0.95, 1.0, 0.25), 1.2)
		draw_line(Vector2(span / 2.0, -hh), Vector2(span / 2.0, 0), Color("221e27"), 2.0)
		if hh > 30.0:
			var c := Vector2(span / 2.0, -hh + 24.0)
			DU.shapes(self, [["c", c.x, c.y, 10, Color("e8b640")]], 2.4, Color("3a2408"))
			DU.fc(self, c.x, c.y - 2, 3.2, Color("2a1a08"))
			DU.fp(self, [c.x - 2.2, c.y, c.x + 2.2, c.y, c.x + 1.2, c.y + 5.5, c.x - 1.2, c.y + 5.5], Color("2a1a08"))


class Pot:
	extends Node2D
	var tile := Vector2i.ZERO
	var broken := false

	func _draw() -> void:
		DU.fe(self, 1, 0, 10, 3.6, Color(0.02, 0.02, 0.05, 0.35))
		DU.shapes(self, [["e", 0, -10, 10.5, 10, 0.0, Color("a35d36")], ["r", -5.5, -24, 11, 6, 2.5, Color("8a4a2a")]], 2.2, Color("24140c"))
		DU.fe(self, 0, -23.5, 5.0, 1.8, Color("3a2012"))
		DU.fe(self, 0, -10, 9.6, 2.0, Color("c7894f"))
		DU.fe(self, 0, -5.5, 8.6, 1.3, Color("7a3f22"))
		DU.fe(self, -4.5, -14, 2.4, 3.8, Color(1, 1, 1, 0.22), -0.4)
