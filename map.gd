extends RefCounted
## Dünya haritası: 512×512 piksel; tüm dünyayı (768×768 karo) kapsar, bir piksel 1,5 karo.
## Arka planda (iş parçacığında) üretilir. Gezilen yerler "keşif" görüntüsüne işlenir;
## büyük haritada keşfedilmemiş yerler parşömenle örtülür. Mini harita da bu dokuyu kullanır.

const WorldS = preload("res://world.gd")
const N := 512
const PX := 48.0    # bir harita pikselinin dünya genişliği (1,5 karo)
const COL := [Color(0.13, 0.3, 0.52), Color(0.27, 0.6, 0.74), Color(0.9, 0.82, 0.6), Color(0.47, 0.72, 0.33),
	Color(0.24, 0.5, 0.24), Color(0.76, 0.73, 0.42), Color(0.6, 0.6, 0.45), Color(0.47, 0.46, 0.5), Color(0.94, 0.96, 0.99)]

var img: Image
var tex: ImageTexture
var fog: Image
var fog_tex: ImageTexture
var fog_dirty := false
var fog_ver := 0        # keşif her değiştiğinde artar
var fog_txt := ""
var fog_txt_ver := -1
var job := {}
var task := -1
var ready := false
var last_cell := Vector2i(999999, 999999)


func start(world, fog_data: PackedByteArray) -> void:
	fog = null
	if fog_data.size() == N * N:
		fog = Image.create_from_data(N, N, false, Image.FORMAT_L8, fog_data)
	if fog == null:
		fog = Image.create(N, N, false, Image.FORMAT_L8)
		fog.fill(Color(0, 0, 0))
	fog_tex = ImageTexture.create_from_image(fog)
	job = {"done": false, "img": null}
	task = WorkerThreadPool.add_task(_gen.bind(world, job))


func _gen(world, j: Dictionary) -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	var prev := PackedFloat32Array()
	prev.resize(N)
	for y in N:
		var left := 0.0
		for x in N:
			var tx := (x + 0.5 - N / 2) * PX / 32.0
			var ty := (y + 0.5 - N / 2) * PX / 32.0
			var e: float = world.elev(tx, ty)
			var m: float = world.moist(tx, ty)
			var b: int = world.biome_of(e, m)
			var vil := Vector2(tx, ty).length() < WorldS.VILLAGE_R
			if vil:
				b = 3
			var col: Color = COL[b]
			if b <= 1:
				col = COL[0].lerp(COL[1], clampf((e - 0.18) / 0.2, 0.0, 1.0))
			else:
				var up := prev[x] if y > 0 else e
				var lf := left if x > 0 else e
				var sh := clampf(1.0 + ((e - up) + (e - lf)) * 14.0, 0.75, 1.28)
				col = Color(col.r * sh, col.g * sh, col.b * sh)
				if b == 4:
					col = col.darkened(0.08 * float((x + y) % 2))
			if Vector2(tx, ty).length() < 5.0:
				col = Color(0.8, 0.66, 0.45)
			prev[x] = e
			left = e
			im.set_pixel(x, y, col)
	j["img"] = im
	j["done"] = true


## Her karede çağrılır; üretim bitince dokuyu oluşturur
func poll(world) -> void:
	if task == -1:
		return
	if not WorkerThreadPool.is_task_completed(task):
		return
	WorkerThreadPool.wait_for_task_completion(task)
	task = -1
	img = job["img"]
	if img == null:
		return
	# köy evleri
	for h in world.houses:
		_house_px(h)
	for h in world.extra:
		if h["done"]:
			_house_px(h)
	var ph: Dictionary = world.phouse
	var q := to_px(Vector2(ph["X"] + 48.0, ph["Y"] + 48.0))
	img.fill_rect(Rect2i(int(q.x) - 1, int(q.y) - 1, 2, 2), Color(0.2, 0.55, 0.6))
	img.generate_mipmaps()
	tex = ImageTexture.create_from_image(img)
	ready = true


func _house_px(h: Dictionary) -> void:
	var p := to_px(Vector2(h["X"] + h["Wp"] / 2.0, h["Y"] + h["Hp"] / 2.0))
	img.fill_rect(Rect2i(int(p.x) - 1, int(p.y) - 1, 3, 2), Color(0.75, 0.3, 0.25))


## Köyde yeni ev bitince haritaya da işle
func add_house(h: Dictionary) -> void:
	if not ready:
		return      # harita hazırlanınca poll() ekler
	_house_px(h)
	img.generate_mipmaps()
	tex.update(img)


func to_px(w: Vector2) -> Vector2:
	return w / PX + Vector2(N / 2, N / 2)


## Bu dünya noktası keşfedildi mi?
func seen(w: Vector2) -> bool:
	var p := to_px(w)
	var x := floori(p.x)
	var y := floori(p.y)
	if fog == null or x < 0 or y < 0 or x >= N or y >= N:
		return false
	return fog.get_pixel(x, y).r > 0.3


func to_world(p: Vector2) -> Vector2:
	return (p - Vector2(N / 2, N / 2)) * PX


## Oyuncunun çevresini keşfedilmiş say
func explore(w: Vector2) -> void:
	var p := to_px(w)
	var c := Vector2i(floori(p.x), floori(p.y))
	if c == last_cell:
		return
	last_cell = c
	var R := 13
	for y in range(c.y - R, c.y + R + 1):
		for x in range(c.x - R, c.x + R + 1):
			if x < 0 or y < 0 or x >= N or y >= N:
				continue
			var d := Vector2(x + 0.5, y + 0.5).distance_to(p)
			var v := clampf((R + 0.5 - d) / 4.0, 0.0, 1.0)
			if v <= 0.0:
				continue
			var old := fog.get_pixel(x, y).r
			if v > old:
				fog.set_pixel(x, y, Color(v, v, v))
				fog_dirty = true
				fog_ver += 1


func flush_fog() -> void:
	if fog_dirty:
		fog_dirty = false
		fog_tex.update(fog)


## Kayıt dosyası için sıkıştırılmış keşif; yalnızca değiştiyse yeniden sıkıştırılır
func fog_text() -> String:
	if fog_txt_ver != fog_ver:
		fog_txt_ver = fog_ver
		fog_txt = Marshalls.raw_to_base64(fog.get_data().compress(FileAccess.COMPRESSION_DEFLATE))
	return fog_txt
