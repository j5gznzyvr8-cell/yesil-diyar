extends Node2D
## Köy yapıları: ev, oyuncunun evi, yel değirmeni, kuyu, fener, fıçı, sandık, tezgâh, kamp ateşi.
## Ev düğümünün konumu ön cephenin sol alt köşesidir (derinlik sıralaması için).
## Gövde atlastan çizilir; geceleri yanan pencereler ve fener camı üstüne eklenir.

const DU = preload("res://du.gd")
const ART = preload("res://art.gd")
const BK = preload("res://baker.gd")

var kind := "house"
var idx := 0             # ev numarası ya da oyuncu evinin seviyesi
var night := 0.0         # 0 gündüz … 1 gece
var t := 0.0
var last_night := -1.0
var blades: Node2D
var shadow
var mat_sprite: Material
var mat_shadow: Material
var sign_n: Node2D


func _ready() -> void:
	if kind != "fire":
		material = mat_sprite if BK.tex() != null else null
		shadow = VShadow.new()
		shadow.host = self
		shadow.z_index = -6
		shadow.material = mat_shadow
		add_child(shadow)
	if kind == "mill":
		blades = Blades.new()
		blades.position = Vector2(0, -94)
		blades.material = mat_sprite if BK.tex() != null else null
		add_child(blades)
	if kind == "phouse":
		sign_n = HomeSign.new()
		sign_n.z_index = 1
		add_child(sign_n)
		_place_sign()
	set_process(kind == "mill" or kind == "fire" or kind == "house" or kind == "lamp" or kind == "phouse")


func key() -> String:
	match kind:
		"house": return "house" + str(idx)
		"phouse": return "phouse" + str(idx)
	return kind + "0"


func set_level(lv: int) -> void:
	idx = lv
	queue_redraw()
	_place_sign()
	if shadow != null:
		shadow.queue_redraw()


## "Evin" yazan tabela kapının üstünde asılı durur
func _place_sign() -> void:
	if sign_n != null:
		sign_n.position = [Vector2(34, -44), Vector2(34, -44), Vector2(48, -47), Vector2(48, -44)][clampi(idx, 0, 3)]


class HomeSign:
	extends Node2D
	const I18N = preload("res://i18n.gd")
	var shown := ""

	func _process(_dt: float) -> void:
		if I18N.t("Evin") != shown:
			queue_redraw()      # dil değişti

	func _draw() -> void:
		shown = I18N.t("Evin")
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 10.0
		for s in [-1.0, 1.0]:
			draw_line(Vector2(s * w * 0.3, -11), Vector2(s * w * 0.3, -6), Color("3a2a1a"), 1.2)
		DU.shapes(self, [["r", -w / 2.0, -7, w, 13, 3, Color("d9a45c")]], 2.0, Color("2b1a0e"))
		draw_string(f, Vector2(-w / 2.0, 3.2), shown, HORIZONTAL_ALIGNMENT_CENTER, w, 10, Color("3a200c"))


func _process(dt: float) -> void:
	t += dt
	if kind == "fire":
		queue_redraw()
		return
	if kind == "mill":
		blades.rotation = t * 0.7
	if absf(night - last_night) > 0.04:
		last_night = night
		queue_redraw()


func _pc(c: Color) -> Color:
	if material != null:
		return Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)
	return c


class Blades:
	extends Node2D

	func _draw() -> void:
		if BK.has("blades0"):
			var r := BK.reg("blades0")
			draw_texture_rect_region(BK.tex(), r["b"], r["r"])
		else:
			ART.blades(self, Transform2D.IDENTITY)


class VShadow:
	extends Node2D
	var host

	func _draw() -> void:
		var k: String = host.key()
		var rx := 20.0
		match host.kind:
			"house", "phouse": rx = 0.0
			"mill": rx = 26.0
			"well": rx = 22.0
			"lamp": rx = 6.0
			"barrel": rx = 9.0
			"crate": rx = 10.0
			"stall": rx = 0.0
		if rx > 0.0:
			DU.fe(self, 2, 1, rx, rx * 0.34, Color(1, 1, 1, 0.6))
		if BK.has(k):
			var r := BK.reg(k)
			draw_texture_rect_region(BK.tex(), r["b"], r["r"])


func _draw() -> void:
	if kind == "fire":
		_fire()
		return
	var k := key()
	if BK.has(k):
		var r := BK.reg(k)
		draw_texture_rect_region(BK.tex(), r["b"], r["r"])
	else:
		ART.draw_named(self, Transform2D.IDENTITY, kind if kind != "house" and kind != "phouse" else kind, idx if (kind == "house" or kind == "phouse") else 0)
	if night <= 0.02:
		return
	var glow := Color(1.0, 0.78, 0.38, night * 0.92)
	var hot := Color(1.0, 0.93, 0.7, night * 0.85)
	match kind:
		"house":
			for wn in ART.house_wins(idx):
				_win(Rect2(wn.x, wn.y - 96.0, 24, 20), glow, hot, Color("5a3a20"))
		"phouse":
			for wr in ART.phouse_wins(idx):
				var rr: Rect2 = wr
				_win(Rect2(rr.position.x, rr.position.y - 96.0, rr.size.x, rr.size.y), glow, hot, Color("4a2e18") if idx <= 1 else Color("5a3a20"))
		"lamp":
			DU.frr(self, -4.5, -52, 9, 9, 2, _pc(hot))
			DU.fc(self, 0, -47.5, 7, _pc(Color(1, 0.85, 0.5, night * 0.25)))
		"mill":
			DU.frr(self, -3.5, -54.5, 7, 10, 3, _pc(glow))


func _win(r: Rect2, glow: Color, hot: Color, frame: Color) -> void:
	draw_rect(r, _pc(glow))
	draw_rect(Rect2(r.position + r.size * Vector2(0.2, 0.25), r.size * Vector2(0.6, 0.5)), _pc(Color(hot.r, hot.g, hot.b, hot.a * 0.6)))
	draw_rect(Rect2(r.position.x + r.size.x / 2.0 - 1, r.position.y, 2, r.size.y), _pc(frame))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y / 2.0 - 1, r.size.x, 2), _pc(frame))


func _fire() -> void:
	DU.fe(self, 0, 3, 22, 8, Color(0.05, 0.03, 0.02, 0.3))
	for i in 9:
		var a := TAU * i / 9.0
		DU.shapes(self, [["e", cos(a) * 14, 2 + sin(a) * 6, 4, 3, 0.0, Color("8b8b92") if i % 2 else Color("9d9da4")]], 1.6, Color("2a2a30"))
	draw_set_transform(Vector2.ZERO, 0.4)
	DU.shapes(self, [["r", -11, -2.5, 22, 5, 2, Color("6b4222")]], 1.6, Color("2b1a0e"))
	draw_set_transform(Vector2.ZERO, -0.4)
	DU.shapes(self, [["r", -11, -2.5, 22, 5, 2, Color("7a4b26")]], 1.6, Color("2b1a0e"))
	draw_set_transform(Vector2.ZERO)
	DU.fe(self, 0, -2, 9, 3, Color(1, 0.55, 0.15, 0.5))
	var fy := -2.0
	_flame(sin(t * 9) * 1.2, fy, 10, 24 + sin(t * 13) * 3, Color("ff5a12"))
	_flame(-5, fy + 1, 5, 14 + sin(t * 11 + 1) * 2, Color("ff8a2a"))
	_flame(5, fy + 1, 5, 15 + sin(t * 10 + 2) * 2, Color("ff8a2a"))
	_flame(sin(t * 12) * 0.8, fy, 6.5, 16 + sin(t * 15) * 2, Color("ffbe3b"))
	_flame(0, fy, 3.2, 8 + sin(t * 17), Color("fff2b0"))


func _flame(x: float, y: float, w: float, h: float, col: Color) -> void:
	var a := DU.quad(Vector2(x, y - h), Vector2(x + w * 1.15, y - h * 0.25), Vector2(x, y), 6)
	var b := DU.quad(Vector2(x, y), Vector2(x - w * 1.15, y - h * 0.25), Vector2(x, y - h), 6)
	b.remove_at(0)
	b.remove_at(b.size() - 1)
	a.append_array(b)
	draw_colored_polygon(a, col)
