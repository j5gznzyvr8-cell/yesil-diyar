extends RefCounted
## Bütün statik çizimleri açılışta tek bir dokuya (atlas) basar.
## Böylece oyun sırasında her ağaç/ev tek bir dörtgen olarak çizilir; ekran kartı
## bunları toplu hâlde çizer ve kare hızı yükselir.

const ART = preload("res://scripts/art.gd")

static var _tex: Texture2D = null
static var _regs := {}
static var _tried := false
static var _scale := 3.0


static func tex() -> Texture2D:
	return _tex


static func has(key: String) -> bool:
	return _tex != null and _regs.has(key)


## {"r": atlas bölgesi (piksel), "b": yerel sınırlar (1x)}
static func reg(key: String) -> Dictionary:
	return _regs.get(key, {})


static func tried() -> bool:
	return _tried


static func set_result(t: Texture2D) -> void:
	_tex = t
	if t == null:
		_regs.clear()


## Yerleşim planı: [tür, varyant, sınırlar, atlas konumu]; boyut Vector2i olarak son eleman
static func plan() -> Dictionary:
	_tried = true
	var items: Array = ART.list()
	items.sort_custom(func(a, b): return a[2].size.y > b[2].size.y)
	for sc in [3.0, 2.5, 2.0, 1.5]:
		var W := 2048
		var x := 0
		var y := 0
		var row_h := 0
		var placed: Array = []
		var regs := {}
		for it in items:
			var b: Rect2 = it[2]
			var w := ceili(b.size.x * sc) + 8
			var h := ceili(b.size.y * sc) + 8
			if x + w > W:
				x = 0
				y += row_h
				row_h = 0
			var pos := Vector2(x + 4, y + 4)
			placed.append([it[0], it[1], b, pos])
			regs[str(it[0]) + str(it[1])] = {"r": Rect2(pos, b.size * sc), "b": b}
			x += w
			row_h = maxi(row_h, h)
		var H := y + row_h
		if H <= 2048:
			_scale = sc
			_regs = regs
			return {"items": placed, "size": Vector2i(W, H), "sc": sc}
	return {}


class Canvas:
	extends Node2D
	var items: Array = []
	var sc := 3.0

	func _draw() -> void:
		for it in items:
			var b: Rect2 = it[2]
			var pos: Vector2 = it[3]
			var base := Transform2D(0.0, Vector2(sc, sc), 0.0, pos - b.position * sc)
			draw_set_transform_matrix(base)
			ART.draw_named(self, base, it[0], it[1])
		draw_set_transform_matrix(Transform2D.IDENTITY)
