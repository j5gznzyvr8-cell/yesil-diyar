extends Node2D
## Doğal nesneler: ağaç, çam, kaya, çalı, sandık, kaktüs, palmiye, kütük.
## Atlas hazırsa tek doku parçası çizer; değilse çizimi doğrudan yapar.
## Gölgesi ayrı bir alt düğümdür (z = -6), güneşle birlikte gölgelendiricide döner.

const DU = preload("res://du.gd")
const ART = preload("res://art.gd")
const BK = preload("res://baker.gd")
const SH_R := [0.0, 15.0, 12.0, 15.0, 13.0, 0.0, 14.0, 9.0, 10.0, 10.0]

var kind := 1           # 1 ağaç, 2 çam, 3 kaya, 4 çalı, 6 sandık, 7 kaktüs, 8 palmiye, 9 kütük
var tile := Vector2i.ZERO
var variant := 0
var berries := true
var opened := false
var base_x := 0.0
var shake_t := 0.0
var open_t := 0.0
var falling := false
var shadow


func setup(k: int, t: Vector2i, v: int) -> void:
	kind = k
	tile = t
	variant = v
	position = Vector2(t.x * 32 + 16, t.y * 32 + 24)
	base_x = position.x
	shadow = Shadow.new()
	shadow.owner_prop = self
	shadow.z_index = -6
	add_child(shadow)


## Ağaç ve kayalar durağandır: yalnızca sandıklar ve vurulunca sallananlar her karede çalışır.
## (Godot, düğüm sahneye girerken _process'i kendisi açar; bu yüzden burada kapatılır.)
func _ready() -> void:
	set_process(kind == 6 or opened or shake_t > 0.0)


func art_name() -> String:
	match kind:
		1: return "tree"
		2: return "pine"
		3: return "rock"
		4: return "bush"
		6: return "chest"
		7: return "cactus"
		8: return "palm"
	return "stump"


func art_var() -> int:
	if kind == 4:
		return 1 if berries else 0
	if kind == 6 or kind == 8 or kind == 9:
		return 0
	return variant


func set_berries(b: bool) -> void:
	berries = b
	queue_redraw()
	shadow.queue_redraw()


func _process(dt: float) -> void:
	if falling:
		return
	if shake_t > 0.0:
		shake_t -= dt
		position.x = base_x + sin(shake_t * 70.0) * 2.4
		if shake_t <= 0.0:
			position.x = base_x
			set_process(kind == 6 or opened)
	if kind == 6 and not opened:
		queue_redraw()
	if opened:
		open_t += dt
		modulate.a = 1.0 if open_t < 1.3 else maxf(0.0, 1.0 - (open_t - 1.3) / 0.5)
		queue_redraw()
		if open_t > 1.8:
			queue_free()


func hit() -> void:
	shake_t = 0.25
	set_process(true)


## Ağaç devrilir; yere değince on_impact çağrılır
func fall(dir: int, on_impact: Callable) -> void:
	falling = true
	shadow.visible = false
	var tw := create_tween()
	tw.tween_property(self, "rotation", dir * 1.48, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(on_impact)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)


func open_chest() -> void:
	opened = true
	open_t = 0.0
	shadow.visible = false
	material = null
	set_process(true)
	queue_redraw()


func _draw() -> void:
	if kind == 6 and opened:
		_open_chest()
		return
	var key := art_name() + str(art_var())
	if BK.has(key):
		var r := BK.reg(key)
		draw_texture_rect_region(BK.tex(), r["b"], r["r"])
	else:
		ART.draw_named(self, Transform2D.IDENTITY, art_name(), art_var())
	if kind == 6:
		var tw := (sin(Time.get_ticks_msec() / 1000.0 * 3.0 + position.x) + 1.0) / 2.0
		var c := Color(1, 0.97, 0.77, tw)
		if material != null:
			c = Color(tw, tw * 0.97, tw * 0.77, tw)
		DU.fp(self, [12, -32, 13, -29, 16, -28, 13, -27, 12, -24, 11, -27, 8, -28, 11, -29], c)


func _open_chest() -> void:
	var a := minf(1.0, open_t * 3.0)
	for i in range(-2, 3):
		var ang := -PI / 2.0 + i * 0.3 + sin(open_t * 2.0 + i) * 0.05
		var l := 30.0 + a * 34.0
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -15), Vector2(cos(ang - 0.09) * l, -15 + sin(ang - 0.09) * l), Vector2(cos(ang + 0.09) * l, -15 + sin(ang + 0.09) * l), Vector2(3, -15)]), Color(1, 0.86, 0.47, 0.2))
	DU.shapes(self, [["p", DU.v2([-14, -16, -12, -31, 12, -31, 14, -16]), Color("9b5f2b")]], 2.2, Color("2b1a0e"))
	DU.fp(self, [-11, -18, -10, -29, 10, -29, 11, -18], Color("5e3716"))
	DU.shapes(self, [["r", -13, -16, 26, 16, 3, Color("8a5528")]], 2.2, Color("2b1a0e"))
	DU.fe(self, 0, -16, 11, 3, Color("ffd34d"))
	DU.fc(self, -4, -17, 2, Color("fff2a8"))
	draw_rect(Rect2(-10, -16, 3, 16), Color("e8b640"))
	draw_rect(Rect2(7, -16, 3, 16), Color("e8b640"))


class Shadow:
	extends Node2D
	var owner_prop

	func _draw() -> void:
		var p = owner_prop
		var rr: float = SH_R[p.kind]
		DU.fe(self, 1, 1, rr, rr * 0.32, Color(1, 1, 1, 0.55))
		var key: String = p.art_name() + str(p.art_var())
		if BK.has(key):
			var r := BK.reg(key)
			draw_texture_rect_region(BK.tex(), r["b"], r["r"])
