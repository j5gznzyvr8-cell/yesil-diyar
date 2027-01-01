extends Node2D
## Bir arazi parçası (8×8 karo = 256×256 piksel). Yükseklik/nem/toprak verisi arka planda
## (iş parçacığında) hesaplanır, renkler gölgelendiricide üretilir. Çimen, çiçek, taş gibi
## küçük ayrıntılar atlastan tek düğümde çizilir.

const DU = preload("res://du.gd")
const ART = preload("res://art.gd")
const BK = preload("res://baker.gd")
const RCW := 256.0
const N := 37

var world
var cpos := Vector2i.ZERO
var tex: ImageTexture
var slot                      # boyanmış zemin dokusu (zemin.gd)


func build(w, c: Vector2i, mat: ShaderMaterial, img: Image, density: float, det_mat: Material, zemin) -> void:
	world = w
	cpos = c
	position = Vector2(c.x * RCW, c.y * RCW)
	material = mat
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tex = ImageTexture.create_from_image(img)
	slot = zemin.take(position, tex)
	var det := Details.new()
	det.world = w
	det.cpos = c
	det.density = density
	det.material = det_mat if BK.tex() != null else null
	det.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(det)
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(slot.vp.get_texture(), Rect2(0, 0, RCW, RCW), false)


class Details:
	extends Node2D
	var world
	var cpos := Vector2i.ZERO
	var density := 1.0

	func _draw() -> void:
		var ox := -cpos.x * 256.0
		var oy := -cpos.y * 256.0
		for ty in range(cpos.y * 8, cpos.y * 8 + 8):
			for tx in range(cpos.x * 8, cpos.x * 8 + 8):
				_tile(tx, ty, tx * 32.0 + ox, ty * 32.0 + oy)

	func _spr(kind: String, v: int, x: float, y: float) -> void:
		var k := kind + str(v)
		if BK.has(k):
			var r := BK.reg(k)
			var b: Rect2 = r["b"]
			draw_texture_rect_region(BK.tex(), Rect2(Vector2(x, y) + b.position, b.size), r["r"])
		else:
			var tr := Transform2D(0.0, Vector2(x, y))
			draw_set_transform_matrix(tr)
			ART.draw_named(self, tr, kind, v)
			draw_set_transform_matrix(Transform2D.IDENTITY)

	func _h(tx: int, ty: int, i: int) -> float:
		return world.hash3(tx, ty, 60 + i)

	func _n(tx: int, ty: int, base: float) -> int:
		return int(floorf(base * density + _h(tx, ty, 99)))

	func _tile(tx: int, ty: int, X: float, Y: float) -> void:
		var b: int = world.biome(tx, ty)
		if world.is_dirt_tile(tx, ty):
			for i in _n(tx, ty, 1.6):
				_spr("dirtspot", 0, X + 4 + _h(tx, ty, i + 5) * 24, Y + 4 + _h(tx, ty, i + 9) * 24)
			if _h(tx, ty, 20) > 0.85:
				_spr("pebble", 0, X + 6 + _h(tx, ty, 21) * 20, Y + 6 + _h(tx, ty, 22) * 20)
			return
		match b:
			3, 4:
				var n := _n(tx, ty, (2.0 + _h(tx, ty, 0) * 3.0) if b == 4 else _h(tx, ty, 0) * 4.0)
				for i in n:
					_spr("tuft", 1 if b == 4 else 0, X + 4 + _h(tx, ty, i + 1) * 24, Y + 8 + _h(tx, ty, i + 6) * 22)
				if density >= 0.45 and _h(tx, ty, 40) > (0.9 if b == 4 else 0.94):
					_spr("tall", 1 if b == 4 else 0, X + 6 + _h(tx, ty, 41) * 20, Y + 10 + _h(tx, ty, 42) * 18)
				if b == 4 and _h(tx, ty, 30) > 0.93:
					_spr("mush", 0, X + 8 + _h(tx, ty, 31) * 16, Y + 14 + _h(tx, ty, 32) * 12)
				if b == 3 and _h(tx, ty, 33) > 0.9:
					_spr("pebble", int(_h(tx, ty, 36) * 2.0), X + 6 + _h(tx, ty, 34) * 20, Y + 8 + _h(tx, ty, 35) * 18)
			5:
				for i in _n(tx, ty, _h(tx, ty, 0) * 3.0):
					_spr("tuft", 2, X + 4 + _h(tx, ty, i + 1) * 24, Y + 8 + _h(tx, ty, i + 6) * 22)
				if _h(tx, ty, 12) > 0.8:
					_spr("pebble", 1, X + 6 + _h(tx, ty, 13) * 20, Y + 8 + _h(tx, ty, 14) * 18)
			2:
				for i in 2:
					if _h(tx, ty, i) < 0.6:
						_spr("ripple", 0, X + 6 + _h(tx, ty, i + 3) * 20, Y + 8 + _h(tx, ty, i + 6) * 18)
				if _h(tx, ty, 10) > 0.9:
					_spr("shell", 0, X + 8 + _h(tx, ty, 11) * 16, Y + 8 + _h(tx, ty, 12) * 16)
			6:
				for i in 2:
					if _h(tx, ty, i) < 0.5:
						_spr("pebble", i, X + 4 + _h(tx, ty, i + 3) * 24, Y + 6 + _h(tx, ty, i + 6) * 22)
				if _h(tx, ty, 9) < 0.55 * density:
					_spr("tuft", 3, X + 6 + _h(tx, ty, 10) * 20, Y + 10 + _h(tx, ty, 11) * 18)
			7:
				for i in 1 + int(_h(tx, ty, 0) * 2.0):
					_spr("mrock", int(_h(tx, ty, i + 7) * 2.0), X + 6 + _h(tx, ty, i + 1) * 20, Y + 8 + _h(tx, ty, i + 4) * 18)
			8:
				for i in 2:
					_spr("drift", 0, X + 4 + _h(tx, ty, i + 1) * 22, Y + 8 + _h(tx, ty, i + 4) * 18)
			1:
				var te: float = world.tile_e(tx, ty)
				if te > 0.33 and _h(tx, ty, 0) < 0.07:
					_spr("lily", 1 if _h(tx, ty, 4) < 0.5 else 0, X + 8 + _h(tx, ty, 1) * 16, Y + 8 + _h(tx, ty, 2) * 16)
				if te > 0.362 and _h(tx, ty, 5) > 0.8:
					_spr("reeds", 0, X + 6 + _h(tx, ty, 6) * 18, Y + 18 + _h(tx, ty, 7) * 10)
		if world.raw_obj(tx, ty) == 5:
			var fc := int(world.hash3(tx, ty, 6) * 5.0) % 5
			for i in 5:
				_spr("flower", fc if i < 4 else (fc + 2) % 5, X + 5 + _h(tx, ty, 40 + i) * 22, Y + 8 + _h(tx, ty, 46 + i) * 20)
