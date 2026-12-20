extends Node2D
## Ekran arayüzü: açılış ekranı, kalpler, envanter, görev kutusu ve yönlendirme,
## mini harita ve büyük harita, saat, bildirimler, sanal joystick ve düğmeler,
## konuşma kutusu, dükkân, uyku, duraklatma menüsü. Dokunmaları da burası yorumlar.

const DU = preload("res://scripts/du.gd")
const CD = preload("res://scripts/chars.gd")
const MapS = preload("res://scripts/map.gd")
const MINI_SPAN := 106.0

var main
var font: Font
var bold: FontVariation
var joy_id := -1
var joy_o := Vector2.ZERO
var joy_p := Vector2.ZERO
var atk_id := -1
var bump := {}
var prev := {}
var chip_pos := {}
var dlg_boxes: Array = []
var pause_boxes: Array = []
var shop_boxes: Array = []
var title_boxes: Array = []
var map_boxes: Array = []
var map_touch := {}
var map_pinch := 0.0
var title_confirm := false
var safe := Rect2()
var hurt_flash := 0.0
var flyers: Array = []
var banner = null
var confetti: Array = []
var map_view
var map_marks


func _ready() -> void:
	font = ThemeDB.fallback_font
	bold = FontVariation.new()
	bold.base_font = font
	bold.variation_embolden = 0.7
	map_view = MapView.new()
	map_view.hud = self
	var mm := ShaderMaterial.new()
	mm.shader = load("res://scripts/map.gdshader")
	map_view.material = mm
	add_child(map_view)
	map_marks = MapMarks.new()
	map_marks.hud = self
	add_child(map_marks)


func vp() -> Vector2:
	return get_viewport_rect().size


func update_safe() -> void:
	var v := vp()
	var ws := Vector2(DisplayServer.window_get_size())
	var sa := Rect2(DisplayServer.get_display_safe_area())
	if ws.x <= 0.0 or sa.size.x <= 0.0 or OS.has_feature("pc"):
		safe = Rect2(Vector2.ZERO, v)
		return
	var k := v / ws
	safe = Rect2(sa.position * k, sa.size * k)


func layout() -> Dictionary:
	var v := vp()
	var bx := safe.end.x - 18.0
	var by := minf(safe.end.y, v.y) - 18.0
	return {"atk": Vector3(bx - 46, by - 50, 46), "act": Vector3(bx - 150, by - 30, 34), "eat": Vector3(bx - 46, by - 150, 28)}


func mini_rect() -> Rect2:
	var ms := minf(104.0, vp().x * 0.26)
	return Rect2(safe.end.x - 14.0 - ms, safe.position.y + 12.0, ms, ms)


func pause_pos() -> Vector2:
	var r := mini_rect()
	return Vector2(r.position.x - 26.0, r.position.y + 17.0)


func _hit(c: Vector3, p: Vector2) -> bool:
	return p.distance_to(Vector2(c.x, c.y)) < c.z + 8.0


func overlay_open() -> bool:
	return main.dialog != null or main.shop != null or main.map_open or main.sleep_fx != null or main.paused


# ------------------------------------------------------------ dokunma
## Dokunma başladı/bitti. true dönerse dokunma kullanıldı.
func on_touch(idx: int, p: Vector2, pressed: bool) -> bool:
	if not pressed:
		if idx == joy_id:
			joy_id = -1
		if idx == atk_id:
			atk_id = -1
			main.attack_held = false
		map_touch.erase(idx)
		map_pinch = 0.0
		return true
	if main.state == "title":
		for b in title_boxes:
			if b["r"].has_point(p):
				var f: Callable = b["f"]
				f.call()
				return true
		return true
	if main.sleep_fx != null:
		return true
	if main.paused:
		for b in pause_boxes:
			if b["r"].has_point(p):
				var f: Callable = b["f"]
				f.call()
				return true
		return true
	if main.map_open:
		for b in map_boxes:
			if b["r"].has_point(p):
				var f: Callable = b["f"]
				f.call()
				return true
		map_touch[idx] = p
		map_pinch = 0.0
		return true
	if main.shop != null:
		for b in shop_boxes:
			if b["r"].has_point(p):
				main.shop_action(b["a"])
				return true
		return true
	if main.dialog != null:
		for b in dlg_boxes:
			if b["r"].has_point(p):
				main.choose(b["o"])
				return true
		return true
	if p.distance_to(pause_pos()) < 24.0:
		main.set_paused(true)
		return true
	if mini_rect().grow(4.0).has_point(p):
		main.open_map()
		return true
	var L := layout()
	if _hit(L["atk"], p):
		atk_id = idx
		main.attack_held = true
		return true
	if _hit(L["act"], p):
		main.interact()
		return true
	if _hit(L["eat"], p):
		main.eat()
		return true
	if p.x < vp().x * 0.62 and joy_id == -1:
		joy_id = idx
		joy_o = p
		joy_p = p
	return true


func on_drag(idx: int, p: Vector2) -> void:
	if main.map_open and map_touch.has(idx):
		var old: Vector2 = map_touch[idx]
		if map_touch.size() >= 2:
			var ks: Array = map_touch.keys()
			var a: Vector2 = map_touch[ks[0]]
			var b: Vector2 = map_touch[ks[1]]
			var d0 := a.distance_to(b)
			map_touch[idx] = p
			a = map_touch[ks[0]]
			b = map_touch[ks[1]]
			var d1 := a.distance_to(b)
			if d0 > 10.0:
				main.map_zoom = clampf(main.map_zoom * d1 / d0, 1.0, 8.0)
		else:
			map_touch[idx] = p
			main.map_center -= (p - old) / map_scale()
			main.map_center = main.map_center.clamp(Vector2.ZERO, Vector2(MapS.N, MapS.N))
		return
	if idx != joy_id:
		return
	var d := p - joy_o
	if d.length() > 60.0:
		joy_o += d * (1.0 - 60.0 / d.length())
	joy_p = p


func joy_vec() -> Vector2:
	if joy_id == -1:
		return Vector2.ZERO
	var d := joy_p - joy_o
	if d.length() < 8.0:
		return Vector2.ZERO
	return d / 60.0


func _process(dt: float) -> void:
	hurt_flash = maxf(0.0, hurt_flash - dt * 2.5)
	queue_redraw()
	map_view.queue_redraw()
	map_marks.queue_redraw()


# ------------------------------------------------------------ çizim yardımcıları
func txt(s: String, p: Vector2, size: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_CENTER, outline: int = 0, ocol: Color = Color(0.08, 0.06, 0.12, 0.8), b: bool = false, ci: CanvasItem = null) -> void:
	var c: CanvasItem = self if ci == null else ci
	var f: Font = bold if b else font
	var w := 900.0
	var pos := Vector2(p.x - (w / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else (w if align == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)), p.y + size * 0.36)
	if outline > 0:
		c.draw_string_outline(f, pos, s, align, w, size, outline, ocol)
	c.draw_string(f, pos, s, align, w, size, col)


func tw(s: String, size: int, b: bool = false) -> float:
	return (bold if b else font).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func panel(x: float, y: float, w: float, h: float, r: float = 14.0, ci: CanvasItem = null) -> void:
	var c: CanvasItem = self if ci == null else ci
	var p := DU.rrect(x, y, w, h, r)
	var cols := PackedColorArray()
	for q in p:
		cols.append(Color(0.15, 0.17, 0.25, 0.86).lerp(Color(0.07, 0.086, 0.13, 0.86), clampf((q.y - y) / h, 0.0, 1.0)))
	c.draw_polygon(p, cols)
	var o := p.duplicate()
	o.append(p[0])
	c.draw_polyline(o, Color(1, 1, 1, 0.16), 1.0, true)


func big_panel(x: float, y: float, w: float, h: float) -> void:
	DU.frr(self, x, y + 5, w, h, 22, Color(0, 0, 0, 0.4))
	var p := DU.rrect(x, y, w, h, 22)
	var cols := PackedColorArray()
	for q in p:
		cols.append(Color("2b3350").lerp(Color("1a1f33"), clampf((q.y - y) / h, 0.0, 1.0)))
	draw_polygon(p, cols)
	var o := p.duplicate()
	o.append(p[0])
	draw_polyline(o, Color("e8c25a"), 2.5, true)
	var i2 := DU.rrect(x + 5, y + 5, w - 10, h - 10, 18)
	i2.append(i2[0])
	draw_polyline(i2, Color(0.91, 0.76, 0.35, 0.3), 1.0, true)


func grad_btn(r: Rect2, c1: Color, c2: Color, rad: float = 15.0) -> void:
	DU.frr(self, r.position.x, r.position.y + 3, r.size.x, r.size.y, rad, Color(0, 0, 0, 0.3))
	var bp := DU.rrect(r.position.x, r.position.y, r.size.x, r.size.y, rad)
	var bc := PackedColorArray()
	for q in bp:
		bc.append(c1.lerp(c2, clampf((q.y - r.position.y) / r.size.y, 0.0, 1.0)))
	draw_polygon(bp, bc)
	DU.frr(self, r.position.x + 6, r.position.y + 3, r.size.x - 12, r.size.y * 0.3, rad * 0.6, Color(1, 1, 1, 0.12))


func ease_back(t: float) -> float:
	var c1 := 1.70158
	return 1.0 + (c1 + 1.0) * pow(t - 1.0, 3.0) + c1 * pow(t - 1.0, 2.0)


func heart(x: float, y: float, s: float, fill: float) -> void:
	var p := DU.heart(x, y + s * 0.5, s)
	var o := p.duplicate()
	o.append(p[0])
	draw_colored_polygon(p, Color("4a3346"))
	if fill >= 1.0:
		var cols := PackedColorArray()
		for q in p:
			cols.append(Color("ff7a86").lerp(Color("d92f46"), clampf((q.y - y) / s, 0.0, 1.0)))
		draw_polygon(p, cols)
	elif fill > 0.0:
		var cut := PackedVector2Array([Vector2(x - s, y - s), Vector2(x - s / 2.0 + s * fill, y - s), Vector2(x - s / 2.0 + s * fill, y + s * 2.0), Vector2(x - s, y + s * 2.0)])
		for poly in Geometry2D.intersect_polygons(p, cut):
			draw_colored_polygon(poly, Color("e84a5a"))
	if fill > 0.0:
		DU.fe(self, x - s * 0.24, y + s * 0.3, s * 0.12, s * 0.08, Color(1, 1, 1, 0.7), -0.6)
	draw_polyline(o, DU.OUT, 3.0, true)


func icon(k: String, x: float, y: float, ci: CanvasItem = null) -> void:
	var c: CanvasItem = self if ci == null else ci
	match k:
		"wood":
			DU.shapes(c, [["r", x - 8, y - 4, 16, 8, 4, Color("8a5a30")], ["c", x + 6, y, 4, Color("d7a66b")]], 2.0)
			DU.fc(c, x + 6, y, 1.6, Color("8a5a30"))
		"stone":
			DU.shapes(c, [["e", x, y, 7, 5.5, 0.0, Color("9a9ca1")]], 2.0)
			DU.fe(c, x - 2, y - 2, 3, 1.8, Color("c8cacf"))
		"berry":
			DU.shapes(c, [["c", x - 3, y + 1.5, 3.6, Color("d8304a")], ["c", x + 3, y + 1.5, 3.6, Color("e8405a")], ["c", x, y - 2.5, 3.6, Color("c62840")]], 1.8)
			DU.fc(c, x - 1, y - 3.5, 1, Color("ffb0bd"))
		"gel":
			DU.shapes(c, [["e", x, y + 0.5, 6.5, 5.5, 0.0, Color("7fe07a")]], 2.0)
			DU.fc(c, x - 2, y - 1.5, 1.8, Color("e0ffd9"))
		"coin":
			DU.shapes(c, [["c", x, y, 7, Color("e0a82e")]], 2.0)
			DU.fc(c, x, y, 5, Color("ffd34d"))
			c.draw_rect(Rect2(x - 1, y - 3, 2, 6), Color("e0a82e"))


func _wrap(s: String, max_w: float, size: int) -> PackedStringArray:
	var out := PackedStringArray()
	for para in s.split("\n"):
		if para == "":
			out.append("")
			continue
		var line := ""
		for w in para.split(" "):
			var t := w if line == "" else line + " " + w
			if tw(t, size) > max_w and line != "":
				out.append(line)
				line = w
			else:
				line = t
		out.append(line)
	return out


func fit(s: String, max_w: float, size: int, b: bool = false) -> String:
	if tw(s, size, b) <= max_w:
		return s
	var t := s
	while t.length() > 1 and tw(t + "…", size, b) > max_w:
		t = t.substr(0, t.length() - 1)
	return t + "…"


# ------------------------------------------------------------ duyurular
func fly(kind: String, from: Vector2) -> void:
	if flyers.size() > 30:
		return
	flyers.append({"k": kind, "p": from, "t": 0.0, "dur": randf_range(0.5, 0.7), "o": Vector2(randf_range(-30, 30), randf_range(-60, -20))})


func show_banner(title: String, sub: String) -> void:
	banner = {"title": title, "sub": sub, "t": 0.0}
	var cols := [Color("ffd34d"), Color("ff6b8a"), Color("6fd3ff"), Color("7fe07a"), Color("c38bff")]
	var v := vp()
	var n := int(70.0 * maxf(0.4, main.fx.mul))
	for i in n:
		confetti.append({"p": Vector2(v.x / 2.0 + randf_range(-90, 90), safe.position.y + 110.0), "v": Vector2(randf_range(-280, 280), randf_range(-460, -120)),
			"r": randf() * 6.0, "vr": randf_range(-12, 12), "c": cols[i % 5], "life": randf_range(1.6, 2.6), "w": randf_range(4, 8)})


# ------------------------------------------------------------ çizim
func _draw() -> void:
	if main == null:
		return
	var v := vp()
	if main.state == "loading":
		_loading(v)
		return
	if main.state == "title":
		_title(v)
		return
	var dt: float = main.last_dt
	if hurt_flash > 0.0:
		_edge_glow(v, Color(0.85, 0.05, 0.1, 0.45 * hurt_flash))
	elif main.hp <= 2 and main.player.dying <= 0.0:
		_edge_glow(v, Color(0.85, 0.05, 0.1, 0.18 + 0.12 * sin(main.real_time * 6.0)))
	if not overlay_open():
		_guide_marker(v)
	var L := safe.position.x + 14.0
	var T := safe.position.y + 12.0
	# kalpler
	var hearts := int(main.max_hp / 2)
	var low: bool = main.hp <= 2
	for i in hearts:
		var f := clampf((main.hp - i * 2) / 2.0, 0.0, 1.0)
		var s := 21.0
		if low and f > 0.0:
			s *= 1.0 + maxf(0.0, sin(main.real_time * 8.0)) * 0.12
		heart(L + 12 + (i % 8) * 26, T + floorf(i / 8.0) * 25 - (s - 21.0) / 2.0, s, f)
	# envanter
	var iy := T + 30.0 + floorf((hearts - 1) / 8.0) * 25.0
	var ix := L
	for k in ["coin", "wood", "stone", "berry", "gel"]:
		var val: int = main.inv[k]
		if val > int(prev.get(k, val)):
			bump[k] = 1.0
		prev[k] = val
		var b: float = bump.get(k, 0.0)
		bump[k] = maxf(0.0, b - dt * 3.0)
		var s := str(val)
		var w := 32.0 + tw(s, 13, true)
		var sc := 1.0 + b * 0.22
		chip_pos[k] = Vector2(ix + 14, iy + 13.5)
		draw_set_transform(Vector2(ix + w / 2.0, iy + 13.5) * (1.0 - sc), 0.0, Vector2(sc, sc))
		panel(ix, iy, w, 27, 13.5)
		icon(k, ix + 14, iy + 13.5)
		txt(s, Vector2(ix + 25, iy + 13.5), 13, Color("ffe680") if b > 0.05 else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
		draw_set_transform(Vector2.ZERO)
		ix += w + 5.0
	iy += 35.0
	_quest_box(L, iy, v)
	_minimap()
	# saat ve gün
	var mr := mini_rect()
	var c := mr.get_center()
	var night: bool = main.darkness() > 0.35
	panel(c.x - 50, mr.end.y + 8, 100, 26, 13)
	var ix2 := c.x - 36
	var iy2 := mr.end.y + 21
	if night:
		DU.fc(self, ix2, iy2, 6, Color("e8eeff"))
		DU.fc(self, ix2 + 3, iy2 - 2, 5, Color("232a40"))
	elif main.rain > 0.3:
		DU.fc(self, ix2 - 2, iy2 + 1, 4.5, Color("c8d2e0"))
		DU.fc(self, ix2 + 3, iy2 - 1, 5.5, Color("dde4ee"))
	else:
		for i in 8:
			var a: float = TAU * i / 8.0 + main.real_time * 0.3
			draw_line(Vector2(ix2, iy2) + Vector2(cos(a), sin(a)) * 6.5, Vector2(ix2, iy2) + Vector2(cos(a), sin(a)) * 9.0, Color("ffd34d"), 1.6, true)
		DU.fc(self, ix2, iy2, 4.5, Color("ffd34d"))
	txt(main.clock_text(), Vector2(c.x - 24, iy2), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
	txt("Gün %d" % main.day_num(), Vector2(c.x + 46, iy2), 10, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
	# bölge bildirimi
	if main.toast_t > 0.0:
		var a2 := clampf(minf(main.toast_t, 2.6 - main.toast_t) * 3.0, 0.0, 1.0)
		var y := v.y * 0.24 - (1.0 - a2) * 10.0
		var ww := tw(main.toast_text, 24, true)
		var col := Color(1, 1, 1, a2)
		draw_line(Vector2(v.x / 2 - ww / 2 - 50, y), Vector2(v.x / 2 - ww / 2 - 14, y), Color(1, 1, 1, 0.7 * a2), 1.5)
		draw_line(Vector2(v.x / 2 + ww / 2 + 14, y), Vector2(v.x / 2 + ww / 2 + 50, y), Color(1, 1, 1, 0.7 * a2), 1.5)
		txt(main.toast_text, Vector2(v.x / 2, y), 24, col, HORIZONTAL_ALIGNMENT_CENTER, 6, Color(0.08, 0.06, 0.12, 0.75 * a2), true)
	# duraklat düğmesi
	var pb := pause_pos()
	DU.fc(self, pb.x, pb.y + 2.5, 17, Color(0, 0, 0, 0.3))
	DU.fc(self, pb.x, pb.y, 17, Color(0.13, 0.15, 0.23, 0.94))
	draw_arc(pb, 17, 0, TAU, 32, Color(1, 1, 1, 0.4), 1.5, true)
	DU.frr(self, pb.x - 5.5, pb.y - 6.5, 4, 13, 1.5, Color.WHITE)
	DU.frr(self, pb.x + 1.5, pb.y - 6.5, 4, 13, 1.5, Color.WHITE)
	if main.show_fps:
		var fps := int(Engine.get_frames_per_second())
		var fc := Color("6ff08a") if fps >= 50 else (Color("ffd25e") if fps >= 30 else Color("ff6b6b"))
		txt("%d FPS" % fps, Vector2(v.x / 2.0, safe.position.y + 10.0), 12, fc, HORIZONTAL_ALIGNMENT_CENTER, 3, Color(0.08, 0.06, 0.12, 0.8), true)
	_flyers(dt)
	_banner(v, dt)
	if not overlay_open():
		_controls(v)
	if main.dialog != null:
		_dialog(v)
	if main.shop != null:
		_shop(v)
	if main.map_open:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.05, 0.06, 0.1, 0.94))
	if main.sleep_fx != null:
		_sleep(v)
	if main.paused:
		_pause_menu(v)


func _edge_glow(v: Vector2, c: Color) -> void:
	var t := Color(c.r, c.g, c.b, 0.0)
	var d := minf(v.x, v.y) * 0.22
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(v.x, 0), Vector2(v.x - d, d), Vector2(d, d)]), PackedColorArray([c, c, t, t]))
	draw_polygon(PackedVector2Array([Vector2(0, v.y), Vector2(d, v.y - d), Vector2(v.x - d, v.y - d), Vector2(v.x, v.y)]), PackedColorArray([c, t, t, c]))
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(d, d), Vector2(d, v.y - d), Vector2(0, v.y)]), PackedColorArray([c, t, t, c]))
	draw_polygon(PackedVector2Array([Vector2(v.x, 0), Vector2(v.x, v.y), Vector2(v.x - d, v.y - d), Vector2(v.x - d, d)]), PackedColorArray([c, c, t, t]))


func _loading(v: Vector2) -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(v.x, 0), v, Vector2(0, v.y)]),
		PackedColorArray([Color("1c3b5a"), Color("1c3b5a"), Color("16301f"), Color("16301f")]))
	_logo(Vector2(v.x / 2.0, v.y * 0.36), 1.0)
	var t: float = main.real_time
	for i in 3:
		var a := clampf(0.5 + 0.5 * sin(t * 5.0 - i * 0.8), 0.0, 1.0)
		DU.fc(self, v.x / 2.0 - 16 + i * 16, v.y * 0.58, 4.0, Color(1, 1, 1, 0.3 + a * 0.7))
	txt("Dünya hazırlanıyor…", Vector2(v.x / 2.0, v.y * 0.58 + 26), 13, Color(1, 1, 1, 0.75))


func _logo(c: Vector2, a: float) -> void:
	for i in 7:
		var ang := -PI / 2.0 + (i - 3) * 0.32
		var lp := c + Vector2(cos(ang), sin(ang)) * 74.0 + Vector2(0, -10)
		DU.fe(self, lp.x, lp.y, 13, 5.5, Color(0.36 + i * 0.03, 0.72, 0.32, 0.85 * a), ang)
	txt("YEŞİL DİYAR", c, 40, Color(1, 0.97, 0.86, a), HORIZONTAL_ALIGNMENT_CENTER, 10, Color(0.1, 0.22, 0.1, 0.9 * a), true)
	txt("açık dünya macerası", c + Vector2(0, 34), 14, Color(0.85, 0.95, 0.8, a * 0.9), HORIZONTAL_ALIGNMENT_CENTER, 4, Color(0.05, 0.1, 0.05, 0.6 * a))


func _title(v: Vector2) -> void:
	title_boxes.clear()
	var t: float = main.real_time
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(v.x, 0), Vector2(v.x, v.y * 0.45), Vector2(0, v.y * 0.45)]),
		PackedColorArray([Color(0.03, 0.06, 0.12, 0.6), Color(0.03, 0.06, 0.12, 0.6), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	draw_polygon(PackedVector2Array([Vector2(0, v.y * 0.5), Vector2(v.x, v.y * 0.5), v, Vector2(0, v.y)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.03, 0.05, 0.1, 0.8), Color(0.03, 0.05, 0.1, 0.8)]))
	_logo(Vector2(v.x / 2.0, safe.position.y + v.y * 0.2 + sin(t * 1.4) * 4.0), 1.0)
	var w := minf(v.x - 48.0, 320.0)
	var x := (v.x - w) / 2.0
	var y := minf(safe.end.y, v.y) - 250.0
	if title_confirm:
		txt("Mevcut dünyan silinecek. Emin misin?", Vector2(v.x / 2.0, y - 18), 14, Color("ffd25e"), HORIZONTAL_ALIGNMENT_CENTER, 4)
		_tbtn(Rect2(x, y, w, 54), "Sil ve yeni dünya kur", Color("ff7a6a"), Color("c23b3b"), _title_new)
		_tbtn(Rect2(x, y + 66, w, 48), "Vazgeç", Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.1), _title_cancel)
	else:
		_tbtn(Rect2(x, y, w, 56), "Devam Et" if main.has_save else "Maceraya Başla", Color("63d777"), Color("2b8f45"), _title_play)
		if main.has_save:
			_tbtn(Rect2(x, y + 66, w, 46), "Yeni Dünya", Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.1), _title_ask)
	var gy := y + 132.0
	txt("GRAFİK KALİTESİ", Vector2(v.x / 2.0, gy), 11, Color("ffc933"), HORIZONTAL_ALIGNMENT_CENTER, 3, Color(0, 0, 0, 0.5), true)
	_gfx_seg(Rect2(x, gy + 12, w, 42), title_boxes)
	txt("İpucu: Ekranın soluyla yürü, sağdaki düğmelerle vur ve etkileş.", Vector2(v.x / 2.0, gy + 78), 11, Color(1, 1, 1, 0.55))


func _tbtn(r: Rect2, label: String, c1: Color, c2: Color, f: Callable) -> void:
	grad_btn(r, c1, c2)
	txt(label, r.get_center(), 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 4, Color(0, 0, 0, 0.3), true)
	title_boxes.append({"r": r, "f": f})


func _title_play() -> void:
	main.start_play()


func _title_ask() -> void:
	title_confirm = true


func _title_cancel() -> void:
	title_confirm = false


func _title_new() -> void:
	main.new_world()


func _gfx_seg(r: Rect2, boxes: Array) -> void:
	var sw := r.size.x / 3.0
	DU.frr(self, r.position.x, r.position.y, r.size.x, r.size.y, 14, Color(0, 0, 0, 0.35))
	for i in 3:
		var sx := r.position.x + i * sw
		var sel: bool = i == main.gfx
		if sel:
			DU.frr(self, sx + 3, r.position.y + 3, sw - 6, r.size.y - 6, 11, Color("f2c14e"))
		var nm: String = main.GFX_NAMES[i]
		var tw2 := tw(nm, 14, true)
		var start := sx + sw / 2.0 - (tw2 + 20.0) / 2.0
		var cy := r.position.y + r.size.y / 2.0
		for b in 3:
			var bh2 := 5.0 + b * 4.0
			var bc := Color("3a2a08") if sel else Color.WHITE
			if b > i:
				bc.a = 0.3
			DU.frr(self, start + b * 5, cy + 7 - bh2, 3.5, bh2, 1, bc)
		txt(nm, Vector2(start + 20, cy), 14, Color("3a2a08") if sel else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
		var lv := i
		boxes.append({"r": Rect2(sx, r.position.y, sw, r.size.y), "f": func(): main.set_gfx(lv)})


# ------------------------------------------------------------ görev kutusu ve yönlendirme
func _quest_box(L: float, iy: float, v: Vector2) -> void:
	if main.qi >= main.QL.size():
		return
	var q: Dictionary = main.QL[main.qi]
	var is_ready: bool = main.quest_ready()
	var w := minf(244.0, v.x - L - 150.0)
	panel(L, iy, w, 52, 12)
	DU.frr(self, L, iy + 8, 3.5, 36, 2, Color("3fbf5f") if is_ready else Color("ffc933"))
	txt("GÖREV", Vector2(L + 12, iy + 14), 10, Color("ffc933"), HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
	txt(fit(str(q["t"]), w - 70.0, 12, true), Vector2(L + 56, iy + 14), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
	if is_ready:
		draw_polyline(PackedVector2Array([Vector2(L + 13, iy + 35), Vector2(L + 16.5, iy + 38.5), Vector2(L + 22, iy + 31)]), Color("6ff08a"), 2.4, true)
		txt("Muhtar Arda'ya dön", Vector2(L + 28, iy + 35), 12, Color("6ff08a"), HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
	else:
		var goal := int(q["goal"])
		var cur := mini(main.q_cur(), goal)
		var bw := w - 66.0
		DU.frr(self, L + 12, iy + 31, bw, 9, 4.5, Color(1, 1, 1, 0.14))
		var fw := maxf(9.0, bw * cur / goal)
		var bp := DU.rrect(L + 12, iy + 31, fw, 9, 4.5)
		var bc := PackedColorArray()
		for p in bp:
			bc.append(Color("ffe066").lerp(Color("f0a020"), clampf((p.y - iy - 31.0) / 9.0, 0.0, 1.0)))
		draw_polygon(bp, bc)
		txt("%d/%d" % [cur, goal], Vector2(L + w - 48, iy + 36), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
	var hint: String = main.guide.get("hint", "")
	if main.guide_on and hint != "" and not main.guide.has("p"):
		txt("› " + hint, Vector2(L + 4, iy + 66), 12, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_LEFT, 4, Color(0.08, 0.06, 0.12, 0.75), true)


func _guide_marker(v: Vector2) -> void:
	if not main.guide_on or not main.guide.has("p"):
		return
	var g: Dictionary = main.guide
	var wp: Vector2 = g["p"]
	var h: float = g.get("h", 0.0)
	var sp: Vector2 = main.to_screen(wp - Vector2(0, h))
	var dist: float = wp.distance_to(main.player.position)
	var top := safe.position.y + 180.0
	var bot := minf(safe.end.y, v.y) - 180.0
	var lft := safe.position.x + 34.0
	var rgt := safe.end.x - 34.0
	var bob := sin(main.real_time * 4.0) * 3.0
	if sp.x > lft and sp.x < rgt and sp.y > top - 80.0 and sp.y < bot + 60.0:
		if dist < 34.0:
			return
		var c := sp + Vector2(0, -14 + bob)
		DU.fc(self, c.x, c.y, 15, Color(1, 0.82, 0.37, 0.22))
		DU.shapes(self, [["p", DU.v2([c.x, c.y - 11, c.x + 9, c.y, c.x, c.y + 11, c.x - 9, c.y]), Color("ffc933")]], 2.6)
		DU.fp(self, [c.x, c.y - 7, c.x + 5, c.y, c.x, c.y - 1, c.x - 5, c.y], Color(1, 1, 1, 0.45))
		txt("!", c + Vector2(0, 0.5), 12, DU.OUT, HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
		return
	var cx := v.x / 2.0
	var cy := v.y / 2.0
	var dx := sp.x - cx
	var dy := sp.y - cy
	var kx := INF
	var ky := INF
	if dx > 0.0:
		kx = (rgt - cx) / dx
	elif dx < 0.0:
		kx = (lft - cx) / dx
	if dy > 0.0:
		ky = (bot - cy) / dy
	elif dy < 0.0:
		ky = (top - cy) / dy
	var k := minf(kx, ky)
	var e := Vector2(cx + dx * k, cy + dy * k + bob * 0.5)
	var a := atan2(dy, dx)
	draw_set_transform(e, a)
	DU.shapes(self, [["p", DU.v2([25, 0, 12, -9, 12, 9]), Color("ffc933")]], 2.6)
	draw_set_transform(Vector2.ZERO)
	DU.shapes(self, [["c", e.x, e.y, 15, Color("2b3350")]], 2.6)
	draw_arc(e, 12.5, 0, TAU, 28, Color("ffc933"), 2.0, true)
	txt("!", e + Vector2(0, 0.5), 14, Color("ffd25e"), HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
	var lbl := "%d m" % roundi(dist / 32.0)
	txt(lbl, e + Vector2(0, -26 if e.y > cy else 27), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 4, Color(0.08, 0.06, 0.12, 0.85), true)


# ------------------------------------------------------------ mini harita
func _minimap() -> void:
	var r := mini_rect()
	var mx := r.position.x
	var my := r.position.y
	var ms := r.size.x
	var c := r.get_center()
	DU.frr(self, mx - 2, my + 1, ms + 4, ms + 4, 18, Color(0, 0, 0, 0.35))
	var M = main.map
	var span := MINI_SPAN
	var pp: Vector2 = main.player.position
	if M != null and M.ready:
		var pc: Vector2 = M.to_px(pp)
		var tint := Color(1, 1, 1, 1).lerp(Color(0.5, 0.55, 0.8), main.darkness() * 0.6)
		draw_texture_rect_region(M.tex, r, Rect2(pc - Vector2(span, span) / 2.0, Vector2(span, span)), tint)
	else:
		DU.frr(self, mx, my, ms, ms, 16, Color(0.12, 0.2, 0.16))
		txt("…", c, 16, Color(1, 1, 1, 0.6))
	var sc: float = ms / (span * MapS.PX)
	for e in main.enemies:
		var ep: Vector2 = c + (e.position - pp) * sc
		if r.grow(-3.0).has_point(ep):
			DU.fc(self, ep.x, ep.y, 1.8, Color("c38bff") if e.type == "shadow" else Color("ff6b6b"))
	var vpos: Vector2 = c - pp * sc
	vpos = vpos.clamp(r.position + Vector2(6, 6), r.end - Vector2(6, 6))
	DU.shapes(self, [["p", DU.v2([vpos.x - 5, vpos.y + 1, vpos.x, vpos.y - 5, vpos.x + 5, vpos.y + 1]), Color("d6453d")], ["r", vpos.x - 3.5, vpos.y, 7, 5, 1, Color("f3e5c8")]], 2.0)
	if main.guide_on and main.guide.has("p"):
		var gp: Vector2 = c + (main.guide["p"] - pp) * sc
		gp = gp.clamp(r.position + Vector2(6, 6), r.end - Vector2(6, 6))
		DU.shapes(self, [["p", DU.v2([gp.x, gp.y - 5.5, gp.x + 4.5, gp.y, gp.x, gp.y + 5.5, gp.x - 4.5, gp.y]), Color("ffc933")]], 1.8)
	draw_set_transform(c, main.player.dir)
	DU.shapes(self, [["p", DU.v2([7, 0, -4.5, -5, -2, 0, -4.5, 5]), Color.WHITE]], 2.2)
	draw_set_transform(Vector2.ZERO)
	var fr := DU.rrect(mx, my, ms, ms, 16)
	fr.append(fr[0])
	draw_polyline(fr, DU.OUT, 4.0, true)
	draw_polyline(fr, Color("e8c25a"), 2.2, true)
	DU.shapes(self, [["c", c.x, my, 8, Color("e8c25a")]], 2.4)
	txt("K", Vector2(c.x, my), 10, DU.OUT, HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
	# büyüteç: dokununca büyür
	var gx := mx + ms - 9.0
	var gy := my + ms - 9.0
	DU.fc(self, gx, gy, 9, Color(0.13, 0.15, 0.23, 0.92))
	draw_arc(Vector2(gx - 1, gy - 1), 3.6, 0, TAU, 16, Color.WHITE, 1.6, true)
	draw_line(Vector2(gx + 1.6, gy + 1.6), Vector2(gx + 4.5, gy + 4.5), Color.WHITE, 1.8, true)


# ------------------------------------------------------------ büyük harita
func map_rect() -> Rect2:
	var v := vp()
	var top := safe.position.y + 64.0
	var bot := minf(safe.end.y, v.y) - 84.0
	return Rect2(safe.position.x + 12.0, top, safe.size.x - 24.0, bot - top)


func map_scale() -> float:
	var r := map_rect()
	return minf(r.size.x, r.size.y) / float(MapS.N) * main.map_zoom


func map_to_screen(mp: Vector2) -> Vector2:
	var r := map_rect()
	return r.get_center() + (mp - main.map_center) * map_scale()


func _map_zoom_in() -> void:
	main.map_zoom = clampf(main.map_zoom * 1.6, 1.0, 8.0)


func _map_zoom_out() -> void:
	main.map_zoom = clampf(main.map_zoom / 1.6, 1.0, 8.0)


func _map_me() -> void:
	main.map_center = main.map.to_px(main.player.position)


func _map_close() -> void:
	main.map_open = false


class MapView:
	extends Node2D
	var hud

	func _draw() -> void:
		var M = hud.main
		if M == null or not M.map_open or M.map == null or not M.map.ready:
			return
		var r: Rect2 = hud.map_rect()
		var s: float = hud.map_scale()
		var src := Rect2(M.map_center - r.size / (2.0 * s), r.size / s)
		var clip := src.intersection(Rect2(0, 0, MapS.N, MapS.N))
		draw_rect(r, Color(0.84, 0.77, 0.62))
		if clip.size.x <= 0.0 or clip.size.y <= 0.0:
			return
		var dst := Rect2(r.position + (clip.position - src.position) * s, clip.size * s)
		var mat: ShaderMaterial = material
		mat.set_shader_parameter("fog_tex", M.map.fog_tex)
		draw_texture_rect_region(M.map.tex, dst, clip)


class MapMarks:
	extends Node2D
	var hud

	func _draw() -> void:
		var H = hud
		var M = H.main
		if M == null or not M.map_open:
			return
		H.map_boxes.clear()
		var v: Vector2 = H.vp()
		var r: Rect2 = H.map_rect()
		var sf: Rect2 = H.safe
		# çerçeve
		var fr := DU.rrect(r.position.x, r.position.y, r.size.x, r.size.y, 10)
		fr.append(fr[0])
		draw_polyline(fr, Color("2b1a0e"), 5.0, true)
		draw_polyline(fr, Color("c9a45a"), 2.5, true)
		H.txt("HARİTA", Vector2(v.x / 2.0, sf.position.y + 30), 22, Color("ffd25e"), HORIZONTAL_ALIGNMENT_CENTER, 5, Color(0.08, 0.06, 0.12, 0.9), true, self)
		H.txt("Gün %d  •  %s" % [M.day_num(), M.clock_text()], Vector2(v.x / 2.0, sf.position.y + 50), 11, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, false, self)
		if not M.map.ready:
			H.txt("Harita hazırlanıyor…", r.get_center(), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 4, Color.BLACK, false, self)
		else:
			# köy, ev, köylüler
			var vc: Vector2 = H.map_to_screen(M.map.to_px(Vector2(16, 16)))
			if r.has_point(vc):
				DU.shapes(self, [["p", DU.v2([vc.x - 7, vc.y, vc.x, vc.y - 7, vc.x + 7, vc.y]), Color("c4513f")], ["r", vc.x - 5, vc.y, 10, 7, 1, Color("f3e5c8")]], 2.0)
				H.txt("Köy", vc + Vector2(0, 16), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 3, Color(0.08, 0.06, 0.12, 0.85), true, self)
			if M.map_zoom >= 3.0:
				var hc: Vector2 = H.map_to_screen(M.map.to_px(Vector2(112, 250)))
				if r.has_point(hc):
					DU.shapes(self, [["c", hc.x, hc.y, 5, Color("2f9a8a")]], 1.8)
					H.txt("Evin", hc + Vector2(0, 12), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 3, Color(0.08, 0.06, 0.12, 0.85), false, self)
			if M.guide_on and M.guide.has("p"):
				var gp: Vector2 = H.map_to_screen(M.map.to_px(M.guide["p"]))
				gp = gp.clamp(r.position + Vector2(10, 10), r.end - Vector2(10, 10))
				var bob := sin(M.real_time * 4.0) * 2.0
				DU.shapes(self, [["p", DU.v2([gp.x, gp.y - 9 + bob, gp.x + 7, gp.y + bob, gp.x, gp.y + 9 + bob, gp.x - 7, gp.y + bob]), Color("ffc933")]], 2.2)
			var pp: Vector2 = H.map_to_screen(M.map.to_px(M.player.position))
			pp = pp.clamp(r.position + Vector2(10, 10), r.end - Vector2(10, 10))
			var pulse := fmod(M.real_time, 1.4) / 1.4
			draw_arc(pp, 8.0 + pulse * 14.0, 0, TAU, 28, Color(1, 1, 1, 0.6 * (1.0 - pulse)), 2.0, true)
			draw_set_transform(pp, M.player.dir)
			DU.shapes(self, [["p", DU.v2([9, 0, -6, -6.5, -2.5, 0, -6, 6.5]), Color("d6453d")]], 2.4)
			draw_set_transform(Vector2.ZERO)
			# pusula
			var cp := Vector2(r.position.x + 26, r.position.y + 26)
			DU.fc(self, cp.x, cp.y, 16, Color(0.1, 0.1, 0.16, 0.7))
			DU.fp(self, [cp.x, cp.y - 13, cp.x + 4, cp.y, cp.x - 4, cp.y], Color("d6453d"))
			DU.fp(self, [cp.x, cp.y + 13, cp.x + 4, cp.y, cp.x - 4, cp.y], Color.WHITE)
			H.txt("K", Vector2(cp.x, cp.y - 22), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 3, Color.BLACK, true, self)
		# düğmeler
		var by: float = minf(sf.end.y, v.y) - 66.0
		var bw := 58.0
		var gap := 10.0
		var total := bw * 3.0 + gap * 2.0 + 120.0 + gap
		var x0: float = v.x / 2.0 - total / 2.0
		_btn(Rect2(x0, by, bw, 48), "−", H._map_zoom_out)
		_btn(Rect2(x0 + bw + gap, by, bw, 48), "+", H._map_zoom_in)
		_btn(Rect2(x0 + (bw + gap) * 2.0, by, bw, 48), "◎", H._map_me)
		_btn(Rect2(x0 + (bw + gap) * 3.0, by, 120, 48), "Kapat", H._map_close, true)
		H.txt("Sürükle: kaydır  •  İki parmak: yakınlaştır", Vector2(v.x / 2.0, by - 12), 10, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, false, self)

	func _btn(r: Rect2, label: String, f: Callable, primary: bool = false) -> void:
		var H = hud
		DU.frr(self, r.position.x, r.position.y + 3, r.size.x, r.size.y, 14, Color(0, 0, 0, 0.35))
		DU.frr(self, r.position.x, r.position.y, r.size.x, r.size.y, 14, Color("2f9448") if primary else Color(0.2, 0.23, 0.33))
		DU.frr(self, r.position.x + 5, r.position.y + 3, r.size.x - 10, 12, 8, Color(1, 1, 1, 0.1))
		if label == "◎":
			var c := r.get_center()
			draw_arc(c, 8, 0, TAU, 24, Color.WHITE, 2.0, true)
			DU.fc(self, c.x, c.y, 3, Color.WHITE)
		else:
			H.txt(label, r.get_center(), 20 if label.length() == 1 else 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true, self)
		H.map_boxes.append({"r": r, "f": f})


# ------------------------------------------------------------ uçan simgeler, pankart
func _flyers(dt: float) -> void:
	for f in flyers:
		f["t"] += dt
		var k := clampf(f["t"] / f["dur"], 0.0, 1.0)
		var to: Vector2 = chip_pos.get(f["k"], Vector2(30, 60))
		var p0: Vector2 = f["p"]
		var mid: Vector2 = p0 + f["o"]
		var e := k * k
		var p := p0.lerp(mid, e).lerp(mid.lerp(to, e), e)
		var s := 1.0 + sin(k * PI) * 0.4
		draw_set_transform(p, 0.0, Vector2(s, s))
		icon(f["k"], 0, 0)
		draw_set_transform(Vector2.ZERO)
		if k >= 1.0:
			bump[f["k"]] = 1.0
	flyers = flyers.filter(func(f): return f["t"] < f["dur"])


func _banner(v: Vector2, dt: float) -> void:
	for c in confetti:
		c["v"] = c["v"] + Vector2(0, 600.0 * dt)
		c["v"] = c["v"] * 0.985
		c["p"] = c["p"] + c["v"] * dt
		c["r"] += c["vr"] * dt
		c["life"] -= dt
		var col: Color = c["col"] if c.has("col") else c["c"]
		col.a = clampf(c["life"], 0.0, 1.0)
		draw_set_transform(c["p"], c["r"])
		draw_rect(Rect2(-c["w"] / 2.0, -2, c["w"], 4), col)
	draw_set_transform(Vector2.ZERO)
	confetti = confetti.filter(func(c): return c["life"] > 0.0 and c["p"].y < v.y + 20.0)
	if banner == null:
		return
	banner["t"] += dt
	var t: float = banner["t"]
	if t > 3.2:
		banner = null
		return
	var a := clampf(minf(t * 4.0, (3.2 - t) * 3.0), 0.0, 1.0)
	var sc := ease_back(clampf(t / 0.35, 0.0, 1.0))
	var y := safe.position.y + 120.0
	var w := minf(v.x - 40.0, 330.0)
	draw_set_transform(Vector2(v.x / 2.0, y) * (1.0 - sc), 0.0, Vector2(sc, sc))
	var x := v.x / 2.0 - w / 2.0
	for s in [-1.0, 1.0]:
		var ex: float = v.x / 2.0 + s * (w / 2.0 + 18.0)
		DU.fp(self, [v.x / 2.0 + s * (w / 2.0 - 10.0), y - 16, ex, y - 16, ex - s * 12.0, y, ex, y + 16, v.x / 2.0 + s * (w / 2.0 - 10.0), y + 16], Color(0.7, 0.45, 0.05, a))
	var bp := DU.rrect(x, y - 24, w, 48, 10)
	var bc := PackedColorArray()
	for q in bp:
		bc.append(Color(1, 0.86, 0.36, a).lerp(Color(0.95, 0.62, 0.12, a), clampf((q.y - y + 24.0) / 48.0, 0.0, 1.0)))
	draw_polygon(bp, bc)
	var o := bp.duplicate()
	o.append(bp[0])
	draw_polyline(o, Color(0.48, 0.29, 0.03, a), 2.5, true)
	txt(str(banner["title"]), Vector2(v.x / 2.0, y - 8), 20, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 5, Color(0.48, 0.29, 0.03, a), true)
	txt(str(banner["sub"]), Vector2(v.x / 2.0, y + 13), 12, Color(0.35, 0.21, 0.02, a), HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
	draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------ kontroller
func _controls(v: Vector2) -> void:
	var L := layout()
	if joy_id != -1:
		DU.fc(self, joy_o.x, joy_o.y, 62, Color(0.08, 0.09, 0.14, 0.28))
		draw_arc(joy_o, 62, 0, TAU, 40, Color(1, 1, 1, 0.4), 2.0, true)
		var d := joy_p - joy_o
		var k := joy_o + d.limit_length(60.0)
		DU.fc(self, k.x, k.y + 2, 26, Color(0, 0, 0, 0.25))
		DU.fc(self, k.x, k.y, 26, Color(0.95, 0.96, 1.0, 0.85))
	else:
		var j := Vector2(safe.position.x + 92, minf(safe.end.y, v.y) - 104)
		draw_arc(j, 50, 0, TAU, 40, Color(1, 1, 1, 0.3), 2.0, true)
		DU.fc(self, j.x, j.y, 20, Color(1, 1, 1, 0.18))
	_btn(L["atk"], Color("ff6a5c"), Color("b8282c"), main.attack_held)
	var a: Vector3 = L["atk"]
	CD.weapon(self, Transform2D(0.0, Vector2(a.x - 6, a.y + 9 + (2.0 if main.attack_held else 0.0))), 0, 0, -PI / 4.0, main._weapon(), 1.25 if main._weapon()["type"] != "spear" else 0.9)
	draw_set_transform(Vector2.ZERO)
	var it = main.find_interact()
	var b: Vector3 = L["act"]
	_btn(b, Color("5fdc7a") if it != null else Color("5a5f70"), Color("23944a") if it != null else Color("353946"), false)
	txt(it["label"] if it != null else "El", Vector2(b.x, b.y), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 3, Color(0, 0, 0, 0.35), true)
	var e: Vector3 = L["eat"]
	_btn(e, Color("6a6f82"), Color("3a3e4c"), false)
	icon("berry", e.x, e.y - 3)
	txt("Ye " + str(main.inv["berry"]), Vector2(e.x, e.y + 15), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)


func _btn(c: Vector3, c1: Color, c2: Color, pressed: bool) -> void:
	DU.fc(self, c.x, c.y + 3, c.z, Color(0, 0, 0, 0.3))
	var y := c.y + (2.0 if pressed else 0.0)
	var r := c.z * (0.95 if pressed else 1.0)
	var p := DU.ell(c.x, y, r, r, 0.0, 32)
	var cols := PackedColorArray()
	for q in p:
		cols.append(c1.lerp(c2, clampf((q.y - (y - r)) / (2.0 * r), 0.0, 1.0)))
	draw_polygon(p, cols)
	draw_arc(Vector2(c.x, y), r, 0, TAU, 40, Color(1, 1, 1, 0.75), 2.5, true)
	DU.fe(self, c.x, y - r * 0.5, r * 0.6, r * 0.25, Color(1, 1, 1, 0.18))


# ------------------------------------------------------------ konuşma
func _dialog(v: Vector2) -> void:
	var d: Dictionary = main.dialog
	var w := minf(v.x - 24.0, 520.0)
	var pad := 18.0
	var pr := 32.0 if d.get("npc") != null else 0.0
	var tx := pad + (pr * 2.0 + 14.0 if pr > 0.0 else 0.0)
	var lines := _wrap(d["text"], w - tx - pad, 15)
	var opts: Array = d["opts"]
	var text_h := maxf(lines.size() * 21.0 + 30.0, pr * 2.0 + 4.0)
	var h := pad + text_h + 14.0 + opts.size() * 54.0 + pad - 8.0
	var x := (v.x - w) / 2.0
	var y := maxf(safe.position.y + 10.0, minf(safe.end.y, v.y) - h - 16.0)
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.04, 0.08, 0.4))
	var an := clampf((main.real_time - float(d.get("t0", 0.0))) / 0.24, 0.0, 1.0)
	var sc := ease_back(an)
	var pivot := Vector2(v.x / 2.0, y + h)
	draw_set_transform(pivot * (1.0 - sc), 0.0, Vector2(sc, sc))
	big_panel(x, y, w, h)
	if pr > 0.0:
		var cx := x + pad + pr
		var cy := y + pad + pr
		DU.fc(self, cx, cy, pr + 3, Color("e8c25a"))
		DU.fc(self, cx, cy, pr, Color("8fd3ff"))
		DU.fe(self, cx, cy + pr * 0.55, pr * 0.95, pr * 0.45, Color("6cbf54"))
		CD.draw(self, Transform2D(0.0, Vector2(sc, sc), 0.0, pivot * (1.0 - sc)) * Transform2D(0.0, Vector2(cx, cy + pr * 1.05)),
			{"pal": d["npc"], "dir": PI / 2.0, "s": 1.5, "time": main.real_time, "wave": true})
		draw_set_transform(pivot * (1.0 - sc), 0.0, Vector2(sc, sc))
	txt(d["title"], Vector2(x + tx, y + pad + 9), 16, Color("ffd25e"), HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
	for i in lines.size():
		txt(lines[i], Vector2(x + tx, y + pad + 36 + i * 21), 15, Color("eef0f6"), HORIZONTAL_ALIGNMENT_LEFT)
	dlg_boxes.clear()
	var oy := y + pad + text_h + 14.0
	for i in opts.size():
		var op: Dictionary = opts[i]
		var r := Rect2(x + pad, oy, w - pad * 2.0, 46)
		var dis: bool = op.get("disabled", false)
		if dis:
			DU.frr(self, r.position.x, oy, r.size.x, 46, 14, Color(1, 1, 1, 0.06))
		elif i == 0:
			grad_btn(r, Color("5fcf73"), Color("2f9448"), 14.0)
		else:
			grad_btn(r, Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.1), 14.0)
		txt(fit(op["l"], r.size.x - 20.0, 15, true), Vector2(v.x / 2.0, oy + 23), 15, Color(1, 1, 1, 0.35) if dis else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
		dlg_boxes.append({"r": r, "o": op})
		oy += 54.0
	draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------ dükkân
func _shop_rows() -> Array:
	var rows: Array = []
	var S: Dictionary = main.shop
	var coin: int = main.inv["coin"]
	match int(S["tab"]):
		0:
			for i in CD.WEAPONS.size():
				var wp: Dictionary = CD.WEAPONS[i]
				var cdv: float = wp["cd"]
				var spd := "Hızlı" if cdv <= 0.31 else ("Normal" if cdv <= 0.4 else "Yavaş")
				var note: String = main.WNOTE[i]
				var row := {"icon": "w", "i": i, "name": wp["name"], "desc": "%d hasar • %s%s" % [wp["dmg"], spd, (" • " + note) if note != "" else ""]}
				if main.weapon_i == i:
					row["btn"] = {"l": "Elinde", "kind": "on"}
				elif main.owned[i]:
					row["btn"] = {"l": "Kuşan", "kind": "equip", "a": {"act": "equip", "i": i}}
				else:
					row["btn"] = {"l": str(wp["price"]), "kind": "buy", "ok": coin >= int(wp["price"]), "a": {"act": "buyw", "i": i}}
				rows.append(row)
		1:
			for i in main.UPL.size():
				var u: Dictionary = main.UPL[i]
				var costs: Array = u["costs"]
				var lv: int = main.up[u["key"]]
				var row := {"icon": "u_" + str(u["key"]), "name": u["name"], "desc": u["desc"], "pips": Vector2i(lv, costs.size())}
				if lv >= costs.size():
					row["btn"] = {"l": "MAX", "kind": "on"}
				else:
					row["btn"] = {"l": str(costs[lv]), "kind": "buy", "ok": coin >= int(costs[lv]), "a": {"act": "up", "i": i}}
				rows.append(row)
		_:
			rows.append({"icon": "potion", "name": "Can İksiri", "desc": "Bütün canını hemen doldurur", "btn": {"l": "15", "kind": "buy", "ok": coin >= 15 and main.hp < main.max_hp, "a": {"act": "potion"}}})
			rows.append({"icon": "berry", "name": "5 Böğürtlen", "desc": "Yolda ye, can kazan", "btn": {"l": "10", "kind": "buy", "ok": coin >= 10, "a": {"act": "berries"}}})
			if not main.lantern:
				rows.append({"icon": "lantern", "name": "Fener", "desc": "Geceleri geniş ışık", "btn": {"l": "80", "kind": "buy", "ok": coin >= 80, "a": {"act": "lantern"}}})
			var g: int = main.inv["gel"]
			rows.append({"icon": "gel", "name": "Jöle Sat", "desc": "%d jöle × 3 altın" % g, "btn": {"l": "+%d" % (g * 3), "kind": "sell", "ok": g > 0, "a": {"act": "sell"}}})
	return rows


func _shop_icon(k: String, i: int, base: Transform2D) -> void:
	if k == "w":
		var wp: Dictionary = CD.WEAPONS[i]
		CD.weapon(self, base, -10, 8, -PI / 4.0, wp, 0.75 if wp["type"] == "spear" else 1.05)
		return
	draw_set_transform_matrix(base)
	match k:
		"u_hp":
			heart(0, -9, 18, 1.0)
		"u_pow":
			CD.weapon(self, base, -9, 8, -PI / 4.0, CD.WEAPONS[1], 0.85)
			DU.frr(self, 4, -12, 10, 3, 1.5, Color("5fcf73"))
			DU.frr(self, 7.5, -15.5, 3, 10, 1.5, Color("5fcf73"))
		"u_spd":
			DU.shapes(self, [["r", -5, -11, 8, 14, 2, Color("8a5a30")], ["r", -5, -1, 15, 7, 3, Color("8a5a30")]], 2.0)
			for yy in [-8.0, -4.0, 0.0]:
				draw_line(Vector2(-14, yy), Vector2(-9, yy), Color.WHITE, 1.8, true)
		"u_mag":
			draw_arc(Vector2(0, -3), 7.5, 0, PI, 16, DU.OUT, 8.5)
			draw_arc(Vector2(0, -3), 7.5, 0, PI, 16, Color("d6453d"), 5.5)
			DU.frr(self, -10.3, -7, 5.6, 5, 1, Color("e4e8ee"))
			DU.frr(self, 4.7, -7, 5.6, 5, 1, Color("e4e8ee"))
		"potion":
			DU.shapes(self, [["r", -3.5, -13, 7, 8, 2, Color("cfe6f2")], ["c", 0, 2, 9, Color("e8405a")]], 2.0)
			DU.fc(self, -3, -1, 2.5, Color(1, 1, 1, 0.5))
			DU.frr(self, -4, -16, 8, 4, 1.5, Color("8a5a30"))
		"lantern":
			DU.shapes(self, [["r", -7, -8, 14, 18, 3, Color("4a4450")]], 2.0)
			DU.frr(self, -4.5, -5.5, 9, 13, 2, Color("ffd877"))
			draw_arc(Vector2(0, -9), 5, PI, TAU, 12, DU.OUT, 2.0)
		_:
			icon(k, 0, 0)


func _shop(v: Vector2) -> void:
	shop_boxes.clear()
	var S: Dictionary = main.shop
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.04, 0.08, 0.58))
	var rows := _shop_rows()
	var w := minf(v.x - 20.0, 410.0)
	var pad := 14.0
	var rh := 58.0
	var gap := 6.0
	var h := 118.0 + rows.size() * (rh + gap) + 34.0
	var x := (v.x - w) / 2.0
	var y := maxf(safe.position.y + 8.0, (v.y - h) / 2.0)
	var sc := ease_back(clampf((main.real_time - float(S["t0"])) / 0.25, 0.0, 1.0))
	var pivot := Vector2(v.x / 2.0, y + h / 2.0)
	var T := Transform2D(0.0, Vector2(sc, sc), 0.0, pivot * (1.0 - sc))
	draw_set_transform_matrix(T)
	big_panel(x, y, w, h)
	# başlık: Tolga'nın portresi
	var pcx := x + pad + 24.0
	var pcy := y + pad + 24.0
	DU.fc(self, pcx, pcy, 27, Color("e8c25a"))
	DU.fc(self, pcx, pcy, 24, Color("8fd3ff"))
	DU.fe(self, pcx, pcy + 13, 23, 11, Color("6cbf54"))
	CD.draw(self, T * Transform2D(0.0, Vector2(pcx, pcy + 26)), {"pal": main.npcs[1].pal, "dir": PI / 2.0, "s": 1.15, "time": main.real_time, "wave": false})
	draw_set_transform_matrix(T)
	txt("Tolga'nın Dükkânı", Vector2(x + pad + 58, y + pad + 14), 17, Color("ffd25e"), HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
	txt("Ne lazımsa bende var dostum!", Vector2(x + pad + 58, y + pad + 34), 12, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_LEFT)
	# kapat
	var cr := Rect2(x + w - 46, y + 10, 36, 36)
	DU.fc(self, cr.get_center().x, cr.get_center().y, 16, Color(1, 1, 1, 0.12))
	var cc := cr.get_center()
	draw_line(cc + Vector2(-6, -6), cc + Vector2(6, 6), Color.WHITE, 2.4, true)
	draw_line(cc + Vector2(6, -6), cc + Vector2(-6, 6), Color.WHITE, 2.4, true)
	shop_boxes.append({"r": _tr(T, cr), "a": {"act": "close"}})
	# altın
	var coin_s := str(main.inv["coin"])
	var cw := 34.0 + tw(coin_s, 14, true)
	panel(x + w - 54 - cw, y + 14, cw, 28, 14)
	icon("coin", x + w - 54 - cw + 15, y + 28)
	txt(coin_s, Vector2(x + w - 54 - cw + 27, y + 28), 14, Color("ffe680"), HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
	# sekmeler
	var tabs := ["Silahlar", "Geliştirme", "Market"]
	var ty := y + 70.0
	var tw3 := (w - pad * 2.0) / 3.0
	DU.frr(self, x + pad, ty, w - pad * 2.0, 38, 12, Color(0, 0, 0, 0.3))
	for i in 3:
		var tr := Rect2(x + pad + i * tw3, ty, tw3, 38)
		if int(S["tab"]) == i:
			DU.frr(self, tr.position.x + 3, ty + 3, tw3 - 6, 32, 10, Color("f2c14e"))
		txt(tabs[i], tr.get_center(), 14, Color("3a2a08") if int(S["tab"]) == i else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
		shop_boxes.append({"r": _tr(T, tr), "a": {"act": "tab", "i": i}})
	# satırlar
	var ry := ty + 48.0
	for row in rows:
		var rr := Rect2(x + pad, ry, w - pad * 2.0, rh)
		DU.frr(self, rr.position.x, ry, rr.size.x, rh, 14, Color(1, 1, 1, 0.06))
		var ic := Vector2(rr.position.x + 28, ry + rh / 2.0)
		DU.fc(self, ic.x, ic.y, 21, Color(0, 0, 0, 0.25))
		_shop_icon(str(row["icon"]), int(row.get("i", 0)), T * Transform2D(0.0, ic))
		draw_set_transform_matrix(T)
		var bw := 86.0
		var tx := rr.position.x + 58.0
		var maxw := rr.size.x - 58.0 - bw - 14.0
		txt(fit(str(row["name"]), maxw, 14, true), Vector2(tx, ry + 18), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
		txt(fit(str(row["desc"]), maxw, 11), Vector2(tx, ry + 37), 11, Color(1, 1, 1, 0.62), HORIZONTAL_ALIGNMENT_LEFT)
		if row.has("pips"):
			var pv: Vector2i = row["pips"]
			for k in pv.y:
				DU.frr(self, tx + k * 13.0, ry + 46, 10, 5, 2.5, Color("ffc933") if k < pv.x else Color(1, 1, 1, 0.18))
		var btn: Dictionary = row["btn"]
		var br := Rect2(rr.end.x - bw - 8, ry + 11, bw, 36)
		var kind: String = btn["kind"]
		var ok: bool = btn.get("ok", true)
		match kind:
			"on":
				DU.frr(self, br.position.x, br.position.y, bw, 36, 12, Color(0.37, 0.81, 0.45, 0.18))
				txt(btn["l"], br.get_center(), 13, Color("6ff08a"), HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
			"equip":
				grad_btn(br, Color("5fb6ff"), Color("2f6fd1"), 12.0)
				txt(btn["l"], br.get_center(), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
			_:
				if ok:
					grad_btn(br, Color("ffd85a") if kind == "buy" else Color("7fe07a"), Color("e09a1a") if kind == "buy" else Color("2f9448"), 12.0)
				else:
					DU.frr(self, br.position.x, br.position.y, bw, 36, 12, Color(1, 1, 1, 0.1))
				var label: String = btn["l"]
				var lw := tw(label, 14, true)
				var lx := br.get_center().x - (lw + (18.0 if kind == "buy" else 0.0)) / 2.0
				if kind == "buy":
					icon("coin", lx + 7, br.get_center().y)
					lx += 18.0
				txt(label, Vector2(lx, br.get_center().y), 14, (Color("4a2e06") if kind == "buy" else Color.WHITE) if ok else Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
		if btn.has("a"):
			shop_boxes.append({"r": _tr(T, br), "a": btn["a"]})
		ry += rh + gap
	if S["msg_t"] > 0.0:
		var mc: Color = S["msg_c"]
		mc.a = clampf(S["msg_t"] * 2.0, 0.0, 1.0)
		txt(str(S["msg"]), Vector2(v.x / 2.0, ry + 12), 14, mc, HORIZONTAL_ALIGNMENT_CENTER, 4, Color(0.08, 0.06, 0.12, 0.8 * mc.a), true)
	else:
		txt("Hasar: %d  •  Kalp: %d" % [main.dmg_val(), int(main.max_hp / 2)], Vector2(v.x / 2.0, ry + 12), 12, Color(1, 1, 1, 0.5))
	draw_set_transform(Vector2.ZERO)


func _tr(T: Transform2D, r: Rect2) -> Rect2:
	var a := T * r.position
	var b := T * r.end
	return Rect2(a, b - a)


# ------------------------------------------------------------ uyku
func _sleep(v: Vector2) -> void:
	var t: float = main.sleep_fx["t"]
	var a := t / 0.9 if t < 0.9 else (1.0 if t < 2.5 else maxf(0.0, 1.0 - (t - 2.5) / 0.8))
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.016, 0.024, 0.063, clampf(a, 0.0, 1.0)))
	if t > 0.6 and t < 2.8:
		var al := clampf(minf(t - 0.6, 2.8 - t) * 3.0, 0.0, 1.0)
		for i in 3:
			var zt := fmod(t * 0.7 + i / 3.0, 1.0)
			txt("Z", Vector2(v.x / 2.0 + 10 + i * 18 + sin(zt * 6.0) * 4.0, v.y / 2.0 - 30 - zt * 50 - i * 10), 18 + i * 8, Color(0.78, 0.84, 1.0, (1.0 - zt) * al), HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
		var done: bool = main.sleep_fx["done"]
		txt("Gün %d" % main.day_num() if done else "İyi uykular…", Vector2(v.x / 2.0, v.y / 2.0 + 30), 19, Color(0.91, 0.93, 1.0, al), HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
		var gains: Array = main.sleep_fx["gains"]
		if done and gains.size() > 0:
			txt("  •  ".join(PackedStringArray(gains)), Vector2(v.x / 2.0, v.y / 2.0 + 58), 14, Color(1, 0.82, 0.37, al), HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)


# ------------------------------------------------------------ duraklatma
func _toggle(r: Rect2, label: String, sub: String, on: bool, f: Callable) -> void:
	DU.frr(self, r.position.x, r.position.y, r.size.x, r.size.y, 14, Color(1, 1, 1, 0.07))
	txt(label, Vector2(r.position.x + 14, r.position.y + 16), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 0, Color.BLACK, true)
	txt(sub, Vector2(r.position.x + 14, r.position.y + 33), 11, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	var sx := r.end.x - 64.0
	var sy := r.position.y + 9.0
	DU.frr(self, sx, sy, 50, 28, 14, Color("4cc46a") if on else Color(1, 1, 1, 0.2))
	DU.shapes(self, [["c", sx + (36.0 if on else 14.0), sy + 14, 11, Color.WHITE]], 1.5, Color(0, 0, 0, 0.25))
	pause_boxes.append({"r": r, "f": f})


func _big_btn(r: Rect2, label: String, primary: bool, f: Callable) -> void:
	if primary:
		grad_btn(r, Color("5fcf73"), Color("2f9448"))
	else:
		grad_btn(r, Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.1))
	txt(label, r.get_center(), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
	pause_boxes.append({"r": r, "f": f})


func _pause_menu(v: Vector2) -> void:
	pause_boxes.clear()
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.04, 0.08, 0.58))
	var w := minf(v.x - 32.0, 360.0)
	var h := 538.0
	var x := (v.x - w) / 2.0
	var y := maxf(safe.position.y + 10.0, (v.y - h) / 2.0)
	var sc := ease_back(clampf((main.real_time - main.paused_at) / 0.25, 0.0, 1.0))
	var pivot := Vector2(v.x / 2.0, y + h / 2.0)
	draw_set_transform(pivot * (1.0 - sc), 0.0, Vector2(sc, sc))
	big_panel(x, y, w, h)
	var pad := 20.0
	var bx := x + pad
	var bw := w - pad * 2.0
	var cy := y + pad + 14.0
	txt("Duraklatıldı", Vector2(v.x / 2.0, cy), 24, Color("ffd25e"), HORIZONTAL_ALIGNMENT_CENTER, 4, Color(0.08, 0.06, 0.12, 0.8), true)
	cy += 26.0
	var qtxt := "Görev %d/%d" % [mini(main.qi + 1, main.QL.size()), main.QL.size()]
	txt("Gün %d  •  %s  •  %d altın  •  %s" % [main.day_num(), qtxt, main.inv["coin"], main.clock_text()], Vector2(v.x / 2.0, cy), 12, Color(1, 1, 1, 0.72))
	cy += 20.0
	_big_btn(Rect2(bx, cy, bw, 52), "Devam Et", true, _resume)
	cy += 52.0 + 24.0
	txt("GRAFİK KALİTESİ", Vector2(v.x / 2.0, cy), 12, Color("ffc933"), HORIZONTAL_ALIGNMENT_CENTER, 0, Color.BLACK, true)
	cy += 12.0
	_gfx_seg(Rect2(bx, cy, bw, 46), pause_boxes)
	cy += 46.0 + 18.0
	txt("%s  •  %d FPS" % [main.GFX_DESC[main.gfx], int(Engine.get_frames_per_second())], Vector2(v.x / 2.0, cy), 12, Color(1, 1, 1, 0.75))
	cy += 22.0
	_toggle(Rect2(bx, cy, bw, 46), "Görev Yönlendirme", "Hedefe ok ve işaretle yol gösterir", main.guide_on, _toggle_guide)
	cy += 54.0
	_toggle(Rect2(bx, cy, bw, 46), "Titreşim", "Hasar, vuruş, hazine", main.vib_on, _toggle_vib)
	cy += 54.0
	_toggle(Rect2(bx, cy, bw, 46), "FPS Göster", "Ekranın üstünde kare hızı", main.show_fps, _toggle_fps)
	cy += 62.0
	var hw := (bw - 10.0) / 2.0
	_big_btn(Rect2(bx, cy, hw, 46), "Harita", false, _open_map_from_pause)
	_big_btn(Rect2(bx + hw + 10.0, cy, hw, 46), "Kaydet", false, _do_save)
	draw_set_transform(Vector2.ZERO)


func _resume() -> void:
	main.set_paused(false)


func _open_map_from_pause() -> void:
	main.set_paused(false)
	main.open_map()


func _toggle_guide() -> void:
	main.guide_on = not main.guide_on
	main.save_settings()


func _toggle_vib() -> void:
	main.vib_on = not main.vib_on
	main.save_settings()
	main.haptic(30)


func _toggle_fps() -> void:
	main.show_fps = not main.show_fps
	main.save_settings()


func _do_save() -> void:
	main.save_game()
	main.toast("Kaydedildi")
