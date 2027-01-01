extends Node
var main
var L: Array = []
func _process(_d: float) -> void:
	Engine.max_fps = 0
func _ready() -> void:
	await _run()
	print("OLCUM " + OS.get_environment("EKRAN") + " " + " | ".join(L))
	get_tree().quit()
func _w(n: int) -> void:
	for k in n:
		main.dialog = null
		main.hp = main.max_hp
		main.player.inv_t = 1.0
		main.offer = ""
		main.tips.cur = ""
		main.tips.wait = 999.0
		main.rain = 0.0
		main.rain_target = 0.0
		main.rain_t = 999.0
		main.save_t = 99.0
		await get_tree().process_frame
func _olc(ad: String, p: Vector2, saat: float) -> void:
	main.player.position = p
	main.play_time = saat
	main.last_day = main.day_num()
	main._update_chunks(true, p)
	main._snap_cam()
	await _w(20)
	var t := Time.get_ticks_usec()
	await _w(40)
	L.append("%s %.1f" % [ad, (Time.get_ticks_usec() - t) / 40000.0])
func _run() -> void:
	while main.state != "title":
		await get_tree().process_frame
	main.has_save = true
	main.start_play()
	if "auto_on" in main:
		main.auto_on = false
	main.koy.next_t = 1e9
	var W = main.world
	var orman := Vector2(900, 900)
	for i in 9000:
		var a: float = float(i) * 2.399
		var q: Vector2 = Vector2(cos(a), sin(a)) * (700.0 + float(i) * 1.0)
		if W.biome(floori(q.x / 32), floori(q.y / 32)) == 4 and not W.blocked(q.x, q.y, 12.0):
			orman = q
			break
	for g in [0, 1, 2]:
		main.set_gfx(g)
		await _olc("g%d-koy" % g, Vector2(60, 200), 60.0)
		await _olc("g%d-gece" % g, Vector2(60, 200), 180.0)
		await _olc("g%d-orman" % g, orman, 60.0)
	if "auto_on" in main:
		main.set_gfx(1)
		for lv in [1, 2]:
			main.auto_lv = lv
			main._apply_auto()
			await _olc("oto%d-orman" % lv, orman, 60.0)
