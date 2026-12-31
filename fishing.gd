extends Node2D
## Balık tutma: olta at → bekle → şamandıra batınca Çek! → ibre yeşil bölgedeyken Çek!
## Balık türü suya, saate ve havaya göre seçilir. Olta ve şamandıra dünyada çizilir;
## ibre çubuğu arayüzde (hud.gd) çizilir.

const DU = preload("res://du.gd")
const WorldS = preload("res://world.gd")
## n ad, c renk, need kaç kez isabet gerekir, zone yeşil bölge genişliği, spd ibre hızı, price satış
const FISH := {
	"sazan": {"n": "Sazan", "c": Color("c9a25a"), "need": 1, "zone": 0.30, "spd": 1.1, "price": 6},
	"hamsi": {"n": "Hamsi", "c": Color("8fb3c9"), "need": 1, "zone": 0.27, "spd": 1.4, "price": 5},
	"alabalik": {"n": "Alabalık", "c": Color("d98f8f"), "need": 2, "zone": 0.24, "spd": 1.3, "price": 10},
	"yayin": {"n": "Yayın Balığı", "c": Color("6f7360"), "need": 2, "zone": 0.22, "spd": 1.5, "price": 16},
	"altin": {"n": "Altın Balık", "c": Color("ffc933"), "need": 3, "zone": 0.17, "spd": 1.9, "price": 45},
}
const ORDER := ["sazan", "hamsi", "alabalik", "yayin", "altin"]

var main
var active := false
var stage := ""          # cast, wait, bite, reel, done
var t := 0.0
var target := Vector2.ZERO
var wait := 0.0
var fish := "sazan"
var needle := 0.0
var ndir := 1.0
var zone_c := 0.5
var zone_w := 0.3
var hits := 0
var need := 1
var speed := 1.0
var timer := 0.0
var probe_t := 0.0
var probe_p := Vector2.INF
var total := 0.0


func _ready() -> void:
	z_index = 12


## Oyuncunun önündeki en yakın su noktası (yoksa INF). Sonuç 0.2 sn saklanır.
func water_target() -> Vector2:
	if main.real_time < probe_t:
		return probe_p
	probe_t = main.real_time + 0.2
	probe_p = Vector2.INF
	var pp: Vector2 = main.player.position
	var base: float = main.player.dir
	for d in [44.0, 70.0, 96.0]:
		for k in 12:
			var off := floorf((k + 1) / 2.0) * 0.52 * (1.0 if k % 2 == 0 else -1.0)
			var a := base + off
			var q := pp + Vector2(cos(a), sin(a)) * float(d)
			if main.world.elev(q.x / 32.0, q.y / 32.0) < WorldS.E_SHAL - 0.006:
				probe_p = q
				return q
	return probe_p


func label() -> String:
	match stage:
		"bite":
			return "Çek!"
		"reel":
			return "Çek!"
		"done":
			return "…"
	return "Bırak"


func start(p: Vector2) -> void:
	active = true
	stage = "cast"
	t = 0.0
	total = 0.0
	target = p
	main.player.dir = (p - main.player.position).angle()
	main.player.moving = false
	main.snd.play("olta_at", null, -2.0, 0.08)
	main.attack_held = false
	main.hud.atk_id = -1
	queue_redraw()


func cancel(msg: String) -> void:
	if not active:
		return
	active = false
	stage = ""
	if msg != "":
		main.toast(msg)
	queue_redraw()


func _pick() -> String:
	var deep: bool = main.world.elev(target.x / 32.0, target.y / 32.0) < WorldS.E_DEEP
	var night: bool = main.darkness() > 0.35
	var w := {"sazan": 25.0 if deep else 50.0, "hamsi": 40.0 if deep else 8.0, "alabalik": 0.0 if night else 22.0,
		"yayin": 28.0 if night else 0.0, "altin": 3.0 + float(main.rain) * 9.0}
	var tot := 0.0
	for k in w:
		tot += float(w[k])
	var r := randf() * tot
	for k in ORDER:
		r -= float(w[k])
		if r <= 0.0:
			return k
	return "sazan"


func update(dt: float) -> void:
	if not active:
		return
	t += dt
	total += dt
	if total > 25.0 or main.player.dying > 0.0:
		cancel("Olta toplandı")
		return
	match stage:
		"cast":
			if t >= 0.45:
				stage = "wait"
				t = 0.0
				wait = randf_range(1.6, 4.2)
				main.ground_fx.ring(target, 16.0, Color.WHITE, 0.6, 1.6)
				main.snd.play("balik", target, -10.0, 0.2)
		"wait":
			if randf() < dt * 0.8:
				main.ground_fx.ring(target, 10.0, Color.WHITE, 0.5, 1.0)
			if t >= wait:
				stage = "bite"
				t = 0.0
				fish = _pick()
				main.ground_fx.ring(target, 22.0, Color.WHITE, 0.5, 2.0)
				main.fx.burst(target + Vector2(0, -2), Color(0.85, 0.95, 1.0, 0.8), 5, 60.0)
				main.snd.play("balik", target, -2.0, 0.1)
				main.haptic(35)
		"bite":
			if t >= (0.75 if fish == "altin" else 0.95):
				cancel("Balık yemi kaptı, kaçtı…")
		"reel":
			needle += ndir * speed * dt
			if needle >= 1.0:
				needle = 1.0
				ndir = -1.0
			elif needle <= 0.0:
				needle = 0.0
				ndir = 1.0
			timer -= dt
			if timer <= 0.0:
				cancel("Balık oltadan kurtuldu")
		"done":
			if t >= 1.6:
				active = false
				stage = ""
	queue_redraw()


## Çek! düğmesi
func tap() -> void:
	if not active:
		return
	match stage:
		"cast", "wait":
			cancel("Olta toplandı")
		"bite":
			var F: Dictionary = FISH[fish]
			stage = "reel"
			t = 0.0
			needle = 0.0
			ndir = 1.0
			hits = 0
			need = F["need"]
			zone_w = float(F["zone"]) * (1.3 if main.rod >= 2 else 1.0)
			speed = float(F["spd"])
			zone_c = randf_range(0.2 + zone_w / 2.0, 0.8 - zone_w / 2.0)
			timer = 6.0 + need * 1.5
			main.snd.play("balik_cek", null, -2.0, 0.05)
			main.haptic(15)
		"reel":
			if absf(needle - zone_c) <= zone_w / 2.0 + 0.015:
				hits += 1
				main.snd.play("balik_cek", null, 0.0, 0.05)
				main.haptic(20)
				if hits >= need:
					_caught()
				else:
					zone_c = randf_range(0.15 + zone_w / 2.0, 0.85 - zone_w / 2.0)
					speed *= 1.15
			else:
				main.haptic(40)
				cancel("Kaçırdın! Balık kurtuldu")


func _caught() -> void:
	stage = "done"
	t = 0.0
	var F: Dictionary = FISH[fish]
	var got: int = main.bag_add("fish_" + fish, 1)
	main.on_fish_caught(fish)
	main.snd.play("yakaladin", null, 0.0, 0.0)
	main.fx.burst(target + Vector2(0, -6), Color(0.85, 0.95, 1.0), 12, 120.0)
	if got > 0:
		main.fx.text(main.player.position + Vector2(0, -46), "+1 " + str(F["n"]), Color("bff0ff"), true)
	else:
		main._say_full("fish_" + fish, main.player.position + Vector2(0, -46))
	main.haptic(50)


func _draw() -> void:
	if not active or main == null or main.player == null:
		return
	var pp: Vector2 = main.player.position
	var a: float = main.player.dir
	var hand := pp + Vector2(cos(a) * 7.0, -16.0)
	var tip := pp + Vector2(cos(a) * 34.0, -50.0 + sin(a) * 8.0)
	draw_line(hand, tip, Color("2b1a0e"), 5.0, true)
	draw_line(hand, tip, Color("b07a44"), 3.0, true)
	DU.fc(self, hand.x, hand.y, 3.0, Color("5a5a62"))
	var bob := target
	var rt: float = main.real_time
	match stage:
		"cast":
			var k := clampf(t / 0.45, 0.0, 1.0)
			bob = tip.lerp(target, k) + Vector2(0, -sin(k * PI) * 40.0)
		"wait":
			bob = target + Vector2(0, sin(rt * 3.0) * 1.2)
		"bite":
			bob = target + Vector2(0, 3.0 + sin(rt * 30.0) * 1.5)
		"reel":
			bob = target + Vector2(sin(rt * 9.0) * 3.0, 2.0)
	if stage != "done":
		var mid := (tip + bob) / 2.0 + Vector2(0, 14.0 if stage == "wait" else 4.0)
		draw_polyline(DU.quad(tip, mid, bob, 10), Color(1, 1, 1, 0.75), 1.0, true)
		DU.fe(self, bob.x, bob.y + 1, 5.5, 2.0, Color(0.02, 0.06, 0.12, 0.25))
		DU.shapes(self, [["c", bob.x, bob.y - 3, 3.6, Color("e8403a")]], 1.4)
		DU.fe(self, bob.x, bob.y - 1.5, 3.3, 1.3, Color.WHITE)
	if stage == "bite":
		var c := pp + Vector2(0, -66 + sin(rt * 14.0) * 2.0)
		DU.shapes(self, [["c", c.x, c.y, 11, Color("ffc933")]], 2.4)
		draw_line(Vector2(c.x, c.y - 6), Vector2(c.x, c.y + 1), DU.OUT, 3.0)
		DU.fc(self, c.x, c.y + 5, 1.8, DU.OUT)
	if stage == "done":
		var F: Dictionary = FISH[fish]
		var c := pp + Vector2(0, -60 - minf(t, 0.4) * 30.0)
		draw_fish(self, c.x, c.y, 1.2, F["c"], fish == "altin")


## Balık çizimi (arayüzde de kullanılır). s ölçek.
static func draw_fish(ci: CanvasItem, x: float, y: float, s: float, col: Color, shiny: bool = false) -> void:
	var o := DU.OUT
	var tail := PackedVector2Array([Vector2(x - 9 * s, y), Vector2(x - 16 * s, y - 6 * s), Vector2(x - 15 * s, y + 6 * s)])
	var q := tail.duplicate()
	q.append(tail[0])
	ci.draw_polyline(q, o, 2.0, true)
	ci.draw_colored_polygon(tail, col.darkened(0.15))
	DU.shapes(ci, [["e", x, y, 11 * s, 6 * s, 0.0, col]], 2.0)
	DU.fe(ci, x + 1 * s, y + 2.2 * s, 8 * s, 2.4 * s, col.lightened(0.35))
	DU.fp(ci, [x - 3 * s, y - 5 * s, x + 2 * s, y - 9 * s, x + 4 * s, y - 5 * s], col.darkened(0.2))
	DU.fc(ci, x + 6 * s, y - 1.5 * s, 1.6 * s, Color.WHITE)
	DU.fc(ci, x + 6.4 * s, y - 1.5 * s, 0.9 * s, o)
	if shiny:
		DU.fc(ci, x - 2 * s, y - 2 * s, 1.4 * s, Color(1, 1, 1, 0.8))
		DU.fc(ci, x + 2 * s, y + 1 * s, 1.0 * s, Color(1, 1, 1, 0.7))
