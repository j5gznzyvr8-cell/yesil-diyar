extends Node2D
## Ömrüye: köyün çılgını. Kendini büyük bir casus sanır; ara ara oyuncunun peşine takılır,
## ağaç arkasından gözler, bakınca saklanır, yaklaşınca kaçar. Kimseye zararı yoktur.

const DU = preload("res://du.gd")
const CD = preload("res://chars.gd")
const WorldS = preload("res://world.gd")
const I18N = preload("res://i18n.gd")

const SPY := ["Hi hi hi!", "Şşşt...", "Hedef görüldü!", "Not alıyorum...", "Çok şüpheli!"]
const HIDE := ["Ben bir ağacım!", "Beni görmedin!", "Miyav...", "Burada kimse yok!"]
const FLEE := ["Yakalandım!", "Kaçın!", "İmdaaat!", "Beni tutamazsın!"]
const TALK := [
	"Seni takip etmiyordum! Sadece aynı yöne, aynı anda, parmak ucunda yürüyordum.",
	"Bugün tam on dört kez zıpladın. Saydım. Deftere de yazdım.",
	"Balçıklarla konuştum. Senden çok korkuyorlar. Biri ağladı, sarıldık.",
	"Tarık, Tahir ve Tevfik aslında tek kişi. Üçünü aynı anda gören oldu mu? Olduysa da saymam!",
	"Latif'in şapkasının altında minik bir Latif daha var. Pazarlığı o yapıyor.",
	"Golemle saklambaç oynadım. Üç gündür sayıyor, sakın söyleme.",
	"Muhtar Sabri'nin sakalına kuş yuva yapmış. Kuşun adı da Sabri.",
	"Ben gizli bir casusum! Kimin için mi? Onu ben de bilmiyorum, çok gizli.",
	"Dün bir ağaca günaydın dedim, cevap vermedi. Küstük.",
]
const CAUGHT := [
	"Tamam, yakaladın! Ama bu bir tatbikattı. Gerçeğinde ruhun bile duymaz.",
	"Ben Ömrüye değilim. Ben onun ikiziyim. Onun adı da Ömrüye.",
	"Ayağım takılmasaydı rüzgâr gibiydim! Neyse, seni biraz daha gözleyeceğim. Görmemiş gibi yap.",
]

var main
var koy
var nm := "Ömrüye"
var pal: Dictionary
var home := Vector2.ZERO
var mode := "koy"        # koy: köyde, iz: oyuncunun peşinde, git: eve dönüyor
var act := "dur"         # dur, kos, gozle, saklan, kac, dustu
var mode_t := 70.0       # bu kipin kalan süresi
var act_t := 0.0
var target := Vector2.ZERO
var tree := Vector2.INF  # arkasına saklandığı ağacın dibi
var side := 1.0
var dir := PI / 2.0
var walk := 0.0
var moving := false
var lean := 0.0
var time := 0.0
var acc := 0.0
var stuck := 0.0
var best_d := 1e9
var say := ""
var say_t := 0.0
var say_wait := 0.0
var hop := 0.0


func setup(h: Dictionary) -> void:
	pal = CD.make_pal({"skin": "f5d3b3", "hair": "d1602a", "shirt": "e0559a", "pants": "5a4a8a", "boots": "3f8f7c", "crazy": true})
	home = Vector2(float(h["X"]) + float(h["Wp"]) / 2.0, float(h["Y"]) + float(h["Hp"]) + 16.0)
	position = home
	target = home
	var b := Bubble.new()
	b.who = self
	b.z_index = 24
	add_child(b)
	main.ysort.add_child(self)


func can_talk() -> bool:
	return visible and (mode == "koy" or act == "dustu")


func _speak(s: String, t := 2.2) -> void:
	say = I18N.t(s)
	say_t = t
	say_wait = randf_range(5.0, 11.0)


# ------------------------------------------------------------ her kare
func update(dt: float) -> void:
	if main.state != "play" or main.in_dungeon or main.sleep_fx != null:
		visible = false
		if mode != "koy" and main.state == "play":
			_go_home()
		return
	time += dt
	mode_t -= dt
	act_t -= dt
	say_t -= dt
	say_wait -= dt
	hop = maxf(0.0, hop - dt * 2.4)
	var pp: Vector2 = main.player.position
	match mode:
		"koy":
			_village(dt, pp)
			# ilk görev bitmeden peşine düşmez
			if mode_t <= 0.0:
				if main.qi >= 1 and main.dialog == null and main.shop == null and not main.player.boat:
					_start_spy(pp)
				else:
					mode_t = 5.0
		"iz":
			_spy(dt, pp)
		"git":
			visible = true
			_run(dt, 190.0)
			if position.distance_to(pp) > 620.0 or mode_t <= 0.0:
				_go_home()
	acc += dt
	if visible and acc > 0.04 and DU.on_screen(self):
		acc = 0.0
		queue_redraw()


func _go_home() -> void:
	mode = "koy"
	mode_t = randf_range(80.0, 150.0)
	act = "dur"
	act_t = 1.0
	position = home
	target = home
	tree = Vector2.INF
	lean = 0.0
	moving = false


## Köyde: oradan oraya seker, yanına gelince el sallar
func _village(dt: float, pp: Vector2) -> void:
	visible = pp.length() < 1500.0
	if not visible:
		return
	lean = sin(time * 2.0) * 0.1
	if position.distance_to(pp) < 54.0:
		moving = false
		dir = (pp - position).angle()
		if hop <= 0.0:
			hop = 1.0
		return
	if act == "dur":
		moving = false
		dir += dt * (7.0 if fmod(time, 5.0) < 1.1 else 0.0)      # arada kendi etrafında döner
		if act_t <= 0.0:
			for i in 8:
				target = Vector2(randf_range(-170, 190), randf_range(70, 330))
				if not koy.solid(target, 10.0):
					break
			act = "kos"
			_reset_run()
	elif _run(dt, 105.0):
		act = "dur"
		act_t = randf_range(1.0, 3.5)


func _start_spy(pp: Vector2) -> void:
	# ekranın dışından gelir
	for i in 24:
		var a := randf() * TAU
		var q := pp + Vector2(cos(a) * 300.0, sin(a) * 520.0)
		if not main.world.blocked(q.x, q.y, 10.0):
			mode = "iz"
			mode_t = randf_range(45.0, 75.0)
			position = q
			visible = true
			_pick_spot(pp)
			return
	mode_t = 15.0


## Oyuncuya uzaktan bakabileceği bir ağaç seçer; yoksa açıkta uygun bir yer
func _pick_spot(pp: Vector2) -> void:
	act = "kos"
	_reset_run()
	tree = Vector2.INF
	var bs := 1e9
	for k in main.prop_at:
		var p = main.prop_at[k]
		if not is_instance_valid(p) or (p.kind != 1 and p.kind != 2 and p.kind != 8):
			continue
		var o: Vector2 = p.position - pp
		if absf(o.x) > 165.0 or absf(o.y) > 300.0 or o.length() < 125.0:
			continue
		var s: float = absf(o.length() - 175.0) + p.position.distance_to(position) * 0.3 + randf() * 40.0
		if s < bs:
			bs = s
			tree = p.position
	if tree != Vector2.INF:
		side = 1.0 if pp.x > tree.x else -1.0
		target = tree + Vector2(side * 4.0, -5.0)
		return
	for i in 16:
		var a := randf() * TAU
		target = pp + Vector2(cos(a) * 150.0, sin(a) * 210.0)
		if not main.world.blocked(target.x, target.y, 10.0):
			return
	_leave(pp)


func _leave(pp: Vector2) -> void:
	mode = "git"
	mode_t = 9.0
	act = "kos"
	_reset_run()
	var o := (position - pp).normalized()
	target = position + (o if o != Vector2.ZERO else Vector2.UP) * 900.0


func _spy(dt: float, pp: Vector2) -> void:
	var o := position - pp
	var d := o.length()
	if mode_t <= 0.0 and act != "dustu":
		_speak("Rapor vermeye gidiyorum!")
		_leave(pp)
		return
	if d > 900.0 or main.player.boat:
		_go_home()
		return
	match act:
		"kos":
			if _run(dt, 175.0 if d > 260.0 else 130.0):
				act = "gozle"
				act_t = randf_range(3.0, 7.0)
				moving = false
		"gozle", "saklan":
			moving = false
			dir = (-o).angle()
			# oyuncu ona doğru bakıyorsa saklanır
			var looks: bool = d < 240.0 and absf(angle_difference(main.player.dir, o.angle())) < 0.5
			if looks and act == "gozle":
				act = "saklan"
				act_t = randf_range(1.6, 3.0)
				if randf() < 0.55 and say_wait <= 0.0:
					_speak(HIDE[randi() % HIDE.size()])
			elif act == "saklan" and not looks and act_t <= 0.0:
				act = "gozle"
				act_t = randf_range(3.0, 7.0)
			elif act == "gozle" and say_wait <= 0.0:
				_speak(SPY[randi() % SPY.size()])
			if tree != Vector2.INF:
				var want := 13.0 if act == "gozle" else 1.0
				target = tree + Vector2(side * want, -5.0)
				position = position.lerp(target, minf(1.0, dt * 7.0))
				lean = lerpf(lean, side * (0.3 if act == "gozle" else 0.0), minf(1.0, dt * 7.0))
			else:
				lean = 0.0
				if act == "saklan":
					dir = o.angle()      # saklanacak yer yok: arkasını döner, ıslık çalar
			if d < 88.0:
				_speak(FLEE[randi() % FLEE.size()])
				act = "kac"
				act_t = 1.9
				hop = 1.0
				_reset_run()
				tree = Vector2.INF
				target = position + o.normalized().rotated(randf_range(-0.5, 0.5)) * 420.0
			elif d > 330.0 or (act == "gozle" and act_t <= 0.0 and randf() < 0.5):
				_pick_spot(pp)
			elif act_t <= 0.0:
				act_t = randf_range(2.0, 5.0)
		"kac":
			lean = sin(time * 14.0) * 0.14
			_run(dt, 215.0)
			if randf() < dt * 14.0:
				main.fx.dust(position + Vector2(randf_range(-4, 4), 0), Color(0.86, 0.78, 0.63, 0.6), 1)
			if act_t <= 0.0:
				if randf() < 0.4:
					act = "dustu"       # ayağı takılır: konuşma fırsatı
					act_t = 4.5
					moving = false
					_speak("Ayy! Ayağım!")
				else:
					_pick_spot(pp)
		"dustu":
			moving = false
			lean = lerpf(lean, 1.35, minf(1.0, dt * 12.0))
			if act_t <= 0.0:
				lean = 0.0
				_pick_spot(pp)


func _reset_run() -> void:
	stuck = 0.0
	best_d = 1e9


## Hedefe koşar; varınca true. Engelin etrafından dolanır, olmuyorsa düz geçer.
func _run(dt: float, sp: float) -> bool:
	var dv := target - position
	var d := dv.length()
	if d < 5.0:
		moving = false
		return true
	moving = true
	if act != "kac":
		lean = 0.0
	if d < best_d - 6.0:
		best_d = d
		stuck = 0.0
	else:
		stuck += dt
	var base := dv.angle()
	var ang := base
	if stuck < 1.5:
		for o in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
			var q := position + Vector2.from_angle(base + o * side) * 13.0
			var bad: bool = koy.solid(q, 9.0) if q.length() < 520.0 else main.world.blocked(q.x, q.y, 8.0)
			if not bad:
				ang = base + o * side
				break
	dir = lerp_angle(dir, ang, minf(1.0, dt * 12.0))
	position += Vector2.from_angle(ang) * minf(sp * dt, d)
	walk += dt * sp * 0.11
	return false


# ------------------------------------------------------------ konuşma
func talk() -> void:
	var L: Array = CAUGHT if act == "dustu" else TALK
	if act == "dustu":
		act_t = 0.6
	main.open_dialog(nm, L[randi() % L.size()], [{"l": "Hmm... peki"}], pal)


func _draw() -> void:
	DU.fe(self, 1, 1, 8.5, 3.1, Color(0.055, 0.1, 0.16, 0.22))
	var up := sin(hop * PI) * 9.0
	var o := {"pal": pal, "dir": dir, "walk": walk, "moving": moving, "time": time, "s": 0.92, "tilt": lean,
		"wave": mode == "koy" and not moving and hop > 0.0}
	CD.draw(self, Transform2D(0.0, Vector2(0, -up)), o)
	draw_set_transform(Vector2.ZERO)


## Konuşma balonu
class Bubble:
	extends Node2D
	var who
	var shown := ""

	func _process(_dt: float) -> void:
		visible = who.visible and who.say_t > 0.0
		if visible and who.say != shown:
			queue_redraw()

	func _draw() -> void:
		shown = who.say
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 16.0
		DU.shapes(self, [["r", -w / 2.0, -72, w, 20, 9, Color("fffdf2")]], 2.0)
		DU.fp(self, [-4, -53, 4, -53, 0, -46], Color("fffdf2"))
		draw_string(f, Vector2(-w / 2.0, -58), shown, HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color("2a1f3a"))
