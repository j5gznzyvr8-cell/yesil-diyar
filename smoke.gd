extends Node
## Otomatik deneme: yalnızca GitHub Actions'ta (CI=true ortam değişkeni) çalışır, telefonda asla.
## Oyunu başlatır, Kadim Mağara'ya girer, odaları temizler, küp/sandık/kapıyı dener,
## boss'un bütün saldırılarını çalıştırıp yener ve dışarı çıkar. Bir şey bozuksa
## derleme kaydında "SCRIPT ERROR" olarak görünür.

const DG = preload("res://dungeon.gd")

var main
var said := PackedStringArray()


func _ready() -> void:
	await _run()
	# GitHub'da derleme sayfasının altında not olarak görünür
	print("::notice title=Otomatik deneme::", "%0A".join(said))
	get_tree().quit()   # yarıda kalsa da boşuna beklemesin; "SMOKE OK" yalnızca sonuna gelince yazılır


func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if main.dialog != null and not main.dialog.get("smoke", false):
			main.dialog = null
		main.paused = false
		main.hp = main.max_hp
		if cond.call():
			return true
		await get_tree().process_frame
	return false


## Aşama 5: dükkân, tarla, balık, çanta ve çalışma masası
func _stage5() -> void:
	main.inv["coin"] = 2000
	main.open_shop()
	for t in 4:
		main.shop_action({"act": "tab", "i": t})
		await _until(func(): return false, 2)
	main.shop_action({"act": "rod"})
	main.shop_action({"act": "boat"})
	for c in ["havuc", "misir", "kabak"]:
		main.shop_action({"act": "seed", "id": c, "n": 3, "cost": 10})
	main.close_shop()
	main.player.position = main.farm.center(0) + Vector2(0, 10)
	await _until(func(): return false, 2)
	_say("tarla etkileşimi: " + str(main.find_interact()))
	main.farm.plant(0, "havuc")
	main.farm.plant(1, "misir")
	main.farm.plant(2, "kabak")
	for d in 4:
		for i in 3:
			if main.farm.label(i) == "Sula":
				main._plot_action(i)
		main.farm.new_day()
		await _until(func(): return false, 2)
	for i in 3:
		main._plot_action(i)
	_say("hasat: havuç %d, mısır %d, kabak %d" % [main.inv["havuc"], main.inv["misir"], main.inv["kabak"]])
	main.player.position = Vector2(200, 120)
	main.fishing.start(main.player.position + Vector2(60, 0))
	var ok: bool = await _until(func(): return main.fishing.stage == "bite", 600)
	if ok:
		main.fishing.tap()
		for k in 6:
			main.fishing.needle = main.fishing.zone_c
			main.fishing.tap()
			if main.fishing.stage == "done":
				break
		await _until(func(): return not main.fishing.active, 300)
	var fishn: int = main.have("fish")
	_say("balık tutuldu: %d" % fishn)
	main.inv["berry"] = 10
	main.inv["gel"] = 10
	main.inv["wood"] = 20
	main.inv["stone"] = 10
	main.open_bag(true, 1)
	await _until(func(): return false, 2)
	for i in main.RCL.size():
		main.shop_action({"act": "craft", "i": i})
	main.shop_action({"act": "tab", "i": 0})
	await _until(func(): return false, 2)
	for id in ["iksir", "izgara", "corba", "turta"]:
		main.hp = 1
		main.shop_action({"act": "use", "id": id})
	main.close_shop()
	main.open_shop()
	main.shop_action({"act": "tab", "i": 3})
	await _until(func(): return false, 2)
	main.shop_action({"act": "sellfish"})
	main.shop_action({"act": "sellcrop"})
	main.close_shop()
	_say("aşama 5 denendi (olta %d, altın %d)" % [main.rod, main.inv["coin"]])
	# kayık: en yakın derin suyu bul, kayıkla gez
	var wp := Vector2.INF
	for rr in range(8, 140, 4):
		for k in 24:
			var a := TAU * k / 24.0
			var q := Vector2(cos(a), sin(a)) * rr * 32.0
			if main.world.elev(q.x / 32.0, q.y / 32.0) < 0.28:
				wp = q
				break
		if wp != Vector2.INF:
			break
	if wp != Vector2.INF:
		main.player.position = wp
		for i in 40:
			main._move_body(main.player, Vector2(3, 1), 10.0)
			await _until(func(): return false, 1)
		_say("kayık: %s, suda: %s" % [str(main.boat_owned), str(main.player.boat)])
	main.player.position = Vector2(0, 120)
	await _until(func(): return false, 3)


func _say(s: String) -> void:
	print("SMOKE: ", s)
	said.append(s)


func _run() -> void:
	var ok: bool = await _until(func(): return main.state == "title", 3000)
	if not ok:
		_say("başlık ekranı gelmedi")
		return
	Engine.time_scale = 2.0
	_check("2 kalple başlar", main.max_hp, 4)
	main.max_hp = 12
	main.up["bag"] = 4
	main.start_play()
	for g in [2, 1, 0]:
		main.set_gfx(g)
		await _until(func(): return false, 20)
	_say("grafik kademeleri denendi")
	await _stage5()
	# mağara girişi
	main.player.position = main.world.cave + Vector2(0, 40)
	await _until(func(): return false, 3)
	_say("giriş etkileşimi: " + str(main.find_interact()))
	main._ask_cave()
	main.dialog["smoke"] = true
	main.choose(main.dialog["opts"][0])
	ok = await _until(func(): return main.in_dungeon and main.trans == null, 300)
	_say("zindan: " + str(ok))
	if not ok:
		return
	var D = main.dungeon
	# odalar
	for r in [1, 2, 3, 4]:
		var rr: Rect2i = DG.ROOMS[r]["r"]
		main.player.position = DG.ORIGIN + Vector2(rr.get_center()) * 32.0 + Vector2(16, 16)
		await _until(func(): return D.room_state[r] == "fight", 90)
		await _until(func(): return false, 20)
		for e in main.enemies.duplicate():
			# uyuyan boss da bu listede: ona dokunma, onun sırası sonra
			if is_instance_valid(e) and e.dying < 0.0 and e.type != "boss":
				main.damage_enemy(e, 999, 0.0)
		ok = await _until(func(): return D.room_state[r] == "clear", 120)
		_say("oda %d temizlendi: %s" % [r, str(ok)])
	# küpler, sandıklar, taş kapı
	for p in D.pots.duplicate():
		if is_instance_valid(p) and not p.broken:
			var pp: Vector2 = p.position
			main.player.position = pp + Vector2(0, 30)
			D.hit_pots(pp + Vector2(0, -8), 0.0)
	await _until(func(): return false, 10)
	D.open_chest("C")
	D.open_chest("H")
	D.try_door()
	_say("anahtar %s, kapı %s" % [str(main.dg["key"]), str(main.dg["door"])])
	# boss
	main.player.position = DG.ORIGIN + DG.ARENA_C + Vector2(0, 120)
	ok = await _until(func(): return D.boss_state == "fight", 90)
	_say("boss uyandı: " + str(ok))
	if not ok:
		return
	var b = D.boss
	await _until(func(): return b.mode == "walk", 200)
	main.player.position = b.position + Vector2(0, 70)
	D._boss_choose(b, 70.0)
	await _until(func(): return b.mode == "walk" and D.hazards.is_empty(), 300)
	D._boss_choose(b, 500.0)
	await _until(func(): return b.mode == "walk" and D.hazards.is_empty(), 300)
	_say("yumruk ve kaya yağmuru denendi")
	_check("muhafız erken öfkelenmez", b.phase, 1)
	main.damage_enemy(b, int(b.hp) - int(b.max_hp * 0.5), 0.0)
	ok = await _until(func(): return b.phase == 2 and b.mode == "walk", 400)
	_say("öfke evresi ve yarasalar: " + str(ok))
	b.mode = "shards"
	b.mt = 1.7
	b.wave_n = 0
	await _until(func(): return b.mode == "walk" and D.shots.is_empty(), 400)
	_say("kristal parçalar denendi")
	# üstüne koşma, duvara çarpıp sersemleme, üçüncü evre
	await _until(func(): return b.mode == "walk", 300)
	b.mode = "charge_w"
	b.mt = 0.5
	b.st = "wind"
	b.st_t = 0.5
	b.st_d = 0.5
	ok = await _until(func(): return b.mode == "charge", 200)
	var ch: bool = await _until(func(): return b.mode == "dizzy" or b.mode == "recover", 200)
	_say("muhafız koştu: %s, durdu: %s" % [str(ok), str(ch)])
	await _until(func(): return b.mode == "walk", 300)
	main.damage_enemy(b, int(b.hp) - int(b.max_hp * 0.2), 0.0)
	ok = await _until(func(): return b.phase == 3 and b.mode == "walk", 500)
	_say("üçüncü evre: " + str(ok))
	main.damage_enemy(b, 99999, 0.0)
	ok = await _until(func(): return D.boss_state == "dead", 600)
	_say("boss yenildi: " + str(ok))
	# çıkış
	main.player.position = D.portal
	await _until(func(): return false, 3)
	_say("portal etkileşimi: " + str(main.find_interact()))
	main.interact()
	ok = await _until(func(): return not main.in_dungeon and main.trans == null, 300)
	_say("dışarı çıkıldı: " + str(ok))
	await _stage7()
	await _stage8()
	await _stage9()
	await _stage10()
	await _stage11()
	await _stage12()
	await _stage13()
	await _stage14()
	Engine.time_scale = 1.0
	print("SMOKE OK")
	said.append("SMOKE OK")


## Uzun ilerleme, başarımlar, menüler, dil, geri tuşu
func _stage7() -> void:
	main.add_xp(5000)
	_say("seviye: %d" % main.lvl)
	main.qi = main.QL.size()
	main.bounty = {}
	for i in 3:
		var b: Dictionary = main.cq()
		_say("ilan: %s (%s)" % [str(b["t"]), str(b["kind"])])
		if b["kind"] == "wood" or b["kind"] == "stone":
			main.inv[b["kind"]] = int(b["goal"])
		else:
			main.qc = float(b["goal"])
		main._talk_arda()
		await _until(func(): return false, 3)
		main.dialog = null
	_say("köy seviyesi %d, ilan %d" % [main.village_lv(), main.bn])
	# son ilan (100. görev) ve bitiş
	main.bn = main.quest_total() - main.QL.size() - 1
	main.bounty = {}
	var fb: Dictionary = main.cq()
	_say("son ilan: %s" % str(fb["t"]))
	main.qc = float(fb["goal"])
	main._talk_arda()
	await _until(func(): return false, 3)
	main.dialog = null
	_say("hepsi bitti: %s, görev %d/%d" % [str(main.all_done()), main.quest_no(), main.quest_total()])
	main._talk_arda()
	await _until(func(): return false, 3)
	main.dialog = null
	var e = main._make_enemy("slime", main.player.position + Vector2(80, 0))
	main.make_elite(e)
	await _until(func(): return false, 5)
	main.damage_enemy(e, 9999, 0.0)
	await _until(func(): return false, 30)
	main._ach_tick()
	_say("başarım: %d" % main.ach_count())
	for page in ["main", "settings", "ach", "about", "lic"]:
		main.set_paused(true)
		main.hud.pause_page = page
		await _until_paused(4)
	main.handle_back()
	main.handle_back()
	main.set_paused(false)
	main.set_battery(true)
	main.set_lang("en")
	main.open_shop()
	await _until(func(): return false, 3)
	main.close_shop()
	main.set_lang("tr")
	main.set_battery(false)
	_say("menüler, dil ve pil denendi")


func _until_paused(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Ödüllü reklamlar: eklentinin bilgisayardaki sahte reklamıyla üç ödül de denenir
func _stage8() -> void:
	if main.ads == null:
		_say("reklam eklentisi yok, atlandı")
		return
	main.inv["coin"] = 300
	if not await _ad_ready():
		return
	main._death_dialog()
	main.choose(main.dialog["opts"][1])
	await _watch_mock()
	_check("bayılınca altın geri geldi", int(main.inv["coin"]), 300)
	if not await _ad_ready():
		return
	main.choose(main._bounty_opts(100)[1])
	await _watch_mock()
	_check("ilan ödülü ikiye katlandı", int(main.inv["coin"]), 400)
	if not await _ad_ready():
		return
	var n: int = main.gift_coin()
	var ik: int = main.inv["iksir"]
	main.open_shop()
	main.shop_action({"act": "tab", "i": 2})
	await _until(func(): return false, 3)
	main.shop_action({"act": "gift"})
	await _watch_mock()
	_check("günlük hediye altını", int(main.inv["coin"]), 400 + n)
	_check("günlük hediye iksiri", int(main.inv["iksir"]), ik + 1)
	_check("hediyeden iki tane kaldı", main.gift_left(), 2)
	main.gift_n = 3
	_check("günde üçten fazla hediye yok", int(main.gift_ready()), 0)
	await _stage8b()


## Yeni reklam yerleri: eksik tamamlama, görev, mağara, boss ve ödüllü geçiş
func _stage8b() -> void:
	# altın yetmeyince
	if not await _ad_ready():
		return
	main.inv["coin"] = 5
	main.open_shop()
	main.shop_action({"act": "berries"})
	_check("altın yetmeyince pencere", main.dialog["opts"].size(), 3)
	main.choose(main.dialog["opts"][0])
	await _watch_mock()
	_check("eksik altın tamamlandı", int(int(main.inv["coin"]) >= 10), 1)
	# ev malzemesi
	if not await _ad_ready():
		return
	main.house_lv = 1
	main.inv["wood"] = 12
	main.inv["stone"] = 0
	main.inv["coin"] = 40
	main._talk_home()
	main.choose(main.dialog["opts"][1])
	main.choose(main.dialog["opts"][0])
	await _watch_mock()
	_check("eksik odun tamamlandı", int(main.inv["wood"]), 20)
	_check("eksik taş tamamlandı", int(main.inv["stone"]), 10)
	main._talk_home()
	main.choose(main.dialog["opts"][1])
	_check("ev reklamdan sonra yükseldi", main.house_lv, 2)
	# üretim malzemesi
	if not await _ad_ready():
		return
	main.inv["berry"] = 1
	main.inv["gel"] = 0
	main.open_bag(true, 1)
	await _until(func(): return false, 3)
	main.shop_action({"act": "craft", "i": 0})
	main.choose(main.dialog["opts"][0])
	await _watch_mock()
	_check("eksik üretim malzemesi tamamlandı", int(main.can_craft(0)), 1)
	# odun görevi, hikâye altını, mağara iksiri
	if not await _ad_ready():
		return
	main.inv["wood"] = 0
	main.choose(main._mat_opts("wood", 40)[0])
	await _watch_mock()
	_check("görev odunu", int(main.inv["wood"]), 15)
	if not await _ad_ready():
		return
	main.inv["coin"] = 100
	main.choose(main._quest_opts("Sıradaki görev", 40)[1])
	await _watch_mock()
	_check("görev altını ikiye katlandı", int(main.inv["coin"]), 140)
	if not await _ad_ready():
		return
	var ik: int = main.inv["iksir"]
	main._ask_cave()
	main.choose(main.dialog["opts"][1])
	await _watch_mock()
	_check("mağara iksiri", int(main.inv["iksir"]), ik + 1)
	# boss ganimeti
	if not await _ad_ready():
		return
	main.shop = null
	main.inv["coin"] = 100
	main.boss_bonus = 60
	main.set_offer("gecis")
	main.offer_t = 0.0
	main._update_offer(0.01)
	_check("boss ganimeti penceresi", main.dialog["opts"].size() if main.dialog != null else 0, 2)
	if main.dialog == null:
		return
	main.choose(main.dialog["opts"][0])
	await _watch_mock()
	_check("boss altını ikiye katlandı", int(main.inv["coin"]), 160)
	# ödüllü geçiş: bekleme süresi, vazgeçme ve geri sayımla başlama
	var gok: bool = await _until(func(): return main.ads.gecis_ready(), 600)
	_check("ödüllü geçiş yüklendi", int(gok), 1)
	if not gok:
		return
	main.inv["coin"] = 100
	main.set_offer("gecis")
	main.offer_t = 0.0
	main._update_offer(0.01)
	_check("5 dakika dolmadan çıkmaz", int(main.dialog != null), 0)
	main._offer_gecis()
	main.choose(main.dialog["opts"][1])
	_check("Geç deyince reklam açılmaz", int(main.ads.showing), 0)
	main._offer_gecis()
	main.dialog["smoke"] = true
	main.dialog["cd"] = 0.3
	await _watch_mock("PoingGodotAdMobRewardedInterstitialAd")
	_check("ödüllü geçiş altını", int(main.inv["coin"]), 100 + main.GECIS_COIN)


func _check(what: String, got: int, want: int) -> void:
	# altın, o sırada açılan bir başarımla da artabilir; bu yüzden fazlası sorun değil
	if got == want or (want >= 100 and got > want):
		_say("%s: tamam" % what)
	else:
		_say("HATA %s: %d olmalıydı, %d" % [what, want, got])


func _ad_ready() -> bool:
	var ok: bool = await _until(func(): return main.ads_ok(), 600)
	if not ok:
		_say("HATA sahte reklam yüklenmedi")
	return ok


func _watch_mock(what: String = "PoingGodotAdMobRewardedAd") -> void:
	var F = load("res://addons/admob/internal/mock/mock_admob_factory.gd")
	var m = F.get_mock_plugin(what)
	await _until(func(): return m._active_uid != -1 and m._timer_active, 60)
	m._time_elapsed = 7.9
	await _until(func(): return m._reward_earned, 60)
	m._on_close_pressed()
	await _until(func(): return not main.ads.showing, 120)


## Dağ eteği: karosu dağ sayılan ama yürünebilen noktalarda oyuncu kıpırdayabilmeli
func _stage9() -> void:
	var W = main.world
	var tried := 0
	var stuck := 0
	for i in 60000:
		if tried >= 6:
			break
		var a := randf() * TAU
		var q: Vector2 = Vector2(cos(a), sin(a)) * randf_range(35.0, 250.0) * 32.0
		var tx := floori(q.x / 32.0)
		var ty := floori(q.y / 32.0)
		if float(W.elev(tx + 0.5, ty + 0.5)) <= 0.78 or W.blocked(q.x, q.y, 10.0):
			continue
		tried += 1
		var best := 0.0
		for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
			main.player.position = q
			main.hp = main.max_hp
			_key(k, true)
			await _until(func(): return false, 12)
			_key(k, false)
			best = maxf(best, main.player.position.distance_to(q))
		if best < 8.0:
			stuck += 1
	_say("dağ eteğinde %d nokta denendi" % tried)
	_check("dağ eteğinde takılma yok", stuck, 0)


## Kayıt yedeği, durağan nesneler, yol arama, ilan işareti ve uzak hedef değiştirme
func _stage10() -> void:
	main.player.position = Vector2(0, 120)
	await _until(func(): return main.chunks.size() > 4, 120)
	await _until(func(): return false, 10)
	# ağaç ve kayalar her karede çalışmamalı
	var busy := 0
	var total := 0
	for t in main.prop_at:
		var p = main.prop_at[t]
		if is_instance_valid(p) and p.kind != 6:
			total += 1
			if p.is_processing():
				busy += 1
	var t0 := Time.get_ticks_usec()
	for t in main.prop_at:
		var p = main.prop_at[t]
		if is_instance_valid(p) and p.kind != 6:
			p._process(0.016)
	_say("durağan nesne: %d, kapatılan iş kare başına en az %d mikrosaniye" % [total, Time.get_ticks_usec() - t0])
	_check("sahnede ağaç ve kaya var", int(total > 0), 1)
	_check("ağaç ve kayalar boşta", busy, 0)
	# büyümüş ağaçların kaydı silinir, yenisi durur
	main.world.removed[Vector2i(9000, 9000)] = main.play_time - 5.0
	main.world.removed[Vector2i(9001, 9000)] = main.play_time + 500.0
	main.save_game()
	_check("eski ağaç kaydı silindi", int(main.world.removed.has(Vector2i(9000, 9000))), 0)
	_check("yeni ağaç kaydı duruyor", int(main.world.removed.has(Vector2i(9001, 9000))), 1)
	main.world.removed.erase(Vector2i(9001, 9000))
	# analog basılan yerde sabit kalmalı
	main.hud.joy_id = 5
	main.hud.joy_o = Vector2(100, 600)
	main.hud.joy_p = Vector2(100, 600)
	main.hud.on_drag(5, Vector2(260, 600))
	_check("analog yerinde duruyor", int(main.hud.joy_o == Vector2(100, 600)), 1)
	_check("analog tam hızda", int(main.hud.joy_vec().is_equal_approx(Vector2(1, 0))), 1)
	main.hud.joy_id = -1
	# asıl kayıt bozulursa yedekten açılmalı
	main.inv["coin"] = 77
	main.save_game()
	main.save_game()
	var f := FileAccess.open(main.SAVE_PATH, FileAccess.WRITE)
	f.store_string("{\"seed\": 12, \"inv")
	f.close()
	var d: Dictionary = main._best_save()
	_check("bozuk kayıt yedekten açıldı", int(d.get("inv", {}).get("coin", -1)), 77)
	main.save_game()
	_check("kayıt yeniden sağlam", int(main._read_save(main.SAVE_PATH).get("inv", {}).get("coin", -1)), 77)
	# ilan işareti ve uzak hedefi değiştirme
	main.qi = main.QL.size()
	main.bn = 0
	while str(main.ProgS.bounty(main.bn, 1)["kind"]) != "go" and main.bn < 89:
		main.bn += 1
	main.lvl = 1
	main.bounty = {}
	main.qc = 0.0
	_say("uzak ilan: %s" % main.cq_kind())
	await _until(func(): return false, 3)
	_check("Sabri'nin işareti ilanda görünüyor", int(main.npcs[0].badge), 1)
	var p0: Vector2 = main.bounty_target()
	main._move_go()
	_check("uzak hedef değişti", int(main.bounty_target() != p0), 1)
	# yerinde duran oyuncu için yol araması tekrarlanmamalı
	main.guide_on = true
	main.rod = 1
	main.bounty = {"t": "Deneme", "kind": "fish", "goal": 9, "d": "", "coin": 1, "xp": 1}
	main.guide = {}
	main.guide_t = 0.0
	var ok: bool = await _until(_fish_guide_done, 700)
	_check("yol araması bitti", int(ok), 1)
	var n0: int = main.guide_n
	await _until(func(): return false, 90)
	_check("dururken yeniden arama yok", main.guide_n - n0, 0)


## Büyüyen köy ve kıyı uyarısı
func _stage11() -> void:
	main.max_hp = 80
	main.player.position = Vector2(0, 120)
	main._update_chunks(true)
	await _until(func(): return false, 5)
	var K = main.koy
	main.play_time = floorf(main.play_time / 300.0) * 300.0 + 300.0
	var tested := false
	for i in 8:
		K.next_t = 0.0
		if K.sites.size() < i + 1:
			await _until(func(): return K.sites.size() > i, 20)
		if not tested and K.sites[i]["p"] < 0.5:
			tested = true
			var f0 = null
			for f in K.folk:
				if f.site == i and f.role == "a":
					f0 = f
			main.inv["wood"] = 30
			K.talk(f0)
			var p0: float = K.sites[i]["p"]
			main.choose(main.dialog["opts"][0])
			_check("inşaata yardım", int(K.sites[i]["p"] > p0), 1)
			var at: Vector2 = f0.position
			var acts := {}
			for k in 500:
				await _until(func(): return false, 1)
				acts[f0.act] = true
			_check("usta çalışıyor", int(acts.has("chop") and acts.has("hammer")), 1)
			_say("usta yürüdü: %d" % int(f0.position.distance_to(at)))
		main.play_time += 340.0
		await _until(func(): return K.sites[i]["p"] >= 1.0, 20)
	main.play_time += 400.0
	await _until(func(): return false, 5)
	var done := 0
	for s in K.sites:
		done += int(s["p"] >= 1.0)
	_check("biten yeni ev", int(done == 8), 1)
	_check("köy nüfusu", int(K.population() == 30), 1)
	_check("yeni ev geçilmez", int(main.world.blocked(-11.0 * 32.0, -4.0 * 32.0, 10.0)), 1)
	# gündüz dolaşsınlar: evin içinden geçen kaç kare var, süre ne kadar
	main.play_time = floorf(main.play_time / 300.0) * 300.0 + 300.0
	var inside := 0
	var ghosts := 0
	for k in 600:
		await _until(func(): return false, 1)
		if k % 10 == 0:
			for f in K.folk:
				if not f.inside:
					inside += int(K.solid(f.position, 0.0))
					ghosts += int(f.ghost)
	_say("köylüler: ev içinde görülen %d, düz geçen %d (1560 örnek)" % [inside, ghosts])
	var t0 := Time.get_ticks_usec()
	for k in 60:
		K.update(0.016)
	_say("köy canlandırma: kare başına %d mikrosaniye" % int((Time.get_ticks_usec() - t0) / 60.0))
	var sv: Dictionary = K.save_data()
	_check("köy kaydı", int(sv["s"].size() == 8 and float(sv["s"][7][0]) >= 1.0), 1)
	# kıyı: kayık ve olta yok uyarısı
	main.boat_owned = false
	main.rod = 0
	var found := false
	for r in range(20, 300, 2):
		for a in 32:
			var q := Vector2(cos(a * TAU / 32.0), sin(a * TAU / 32.0)) * float(r) * 32.0
			var e: float = main.world.elev(q.x / 32.0, q.y / 32.0)
			if e > 0.385 and e < 0.41 and not main.world.blocked(q.x, q.y, 14.0):
				main.player.position = q
				found = true
				break
		if found:
			break
	main._update_chunks(true)
	main.shore_msg_t = 0.0
	var sh: bool = await _until(func(): return main.at_shore, 60)
	_check("kıyı fark edildi", int(sh), 1)
	var said_it: bool = await _until(func(): return main.shore_on, 200)
	_check("kayık yok uyarısı", int(said_it), 1)
	Engine.max_fps = 0
	main.open_shop()
	main._frame_cap()
	_check("dükkânda kare hızı düşmüyor", int(Engine.max_fps == 60 or main.battery), 1)
	main.shop = null


## Uzun yazılar dar ekranda taşmıyor mu, yağmur boşluksuz çalışıyor mu
func _stage12() -> void:
	var H = main.hud
	var I = load("res://i18n.gd")
	var rx := RegEx.new()
	rx.compile("(?:toast\\(|return |else )\"([^\"]{12,})\"")
	var all: Array = []
	for f in ["main.gd", "dungeon.gd", "koy.gd", "fishing.gd"]:
		for m in rx.search_all(FileAccess.get_file_as_string("res://" + f)):
			all.append(m.get_string(1))
	var old: String = I.lang
	var bad := 0
	var worst := 0.0
	for lg in ["tr", "en"]:
		I.set_lang(lg)
		for s in all:
			var r: Array = H.toast_lines(s, 360.0)
			for ln in r[0]:
				worst = maxf(worst, H.tw(ln, r[1], true))
				bad += int(H.tw(ln, r[1], true) > 350.0)
			var q: Array = H.squeeze(s, 200.0, 16, true)
			bad += int(H.tw(q[0], q[1], true) > 202.0)
	I.set_lang(old)
	_say("duyuru sayısı %d, en geniş satır %d / 360" % [all.size(), int(worst)])
	_check("duyuru yazıları bulundu", int(all.size() >= 10), 1)
	_check("yazılar ekrana sığıyor", int(bad == 0), 1)
	main.rain_t = 999.0
	main.rain_target = 1.0
	main.rain = 1.0
	await _until(func(): return false, 20)
	_check("yağmur görünüyor", int(main.rain_node.visible or main.in_dungeon), 1)
	main.rain_target = 0.0
	main.rain = 0.0
	await _until(func(): return false, 5)
	_check("yağmur bitince gizleniyor", int(not main.rain_node.visible), 1)
	# menüler ayrı katmanda: açılınca görünür, düğmeleri çalışır, kapanınca gizlenir
	main.battery = false
	main.dialog = null
	main.open_shop()
	await _until(func(): return false, 30)
	var sb: int = H.shop_boxes.size()
	_check("dükkân kartı açık", int(H.cards.visible and sb >= 5), 1)
	H.on_touch(0, H.shop_boxes[2]["r"].get_center(), true)
	H.on_touch(0, Vector2.ZERO, false)
	_check("dükkân sekmesi değişti", int(main.shop != null and int(main.shop["tab"]) == 1), 1)
	main.close_shop()
	await _until(func(): return false, 4)
	_check("dükkân kartı kapandı", int(not H.cards.visible), 1)
	main.set_paused(true)
	await _until_paused(20)   # tam hız süresinin (1,5 sn) ortasında bak
	main._frame_cap()
	_check("menü açılırken tam hız", int(Engine.max_fps == 60), 1)
	_check("duraklatma düğmeleri", int(H.pause_boxes.size() >= 5), 1)
	H.pause_page = "settings"
	await _until_paused(12)
	_check("ayarlar sayfası", int(H.pause_boxes.size() >= 8), 1)
	H.touch_at = main.real_time - 5.0
	main._frame_cap()
	_check("menüde beklerken 30", int(Engine.max_fps == 30), 1)
	main.set_paused(false)
	Engine.max_fps = 0


## 1.0.2: çanta sınırı, 6 kalp, yorulma, canavarların canı ve özel saldırıları, eski kayıt
func _stage13() -> void:
	main.dialog = null
	main.in_dungeon = false
	# çanta
	main.up["bag"] = 0
	main.inv["wood"] = 18
	_check("çantaya sığan", main.bag_add("wood", 5), 2)
	_check("çanta sınırı", int(main.inv["wood"]), 20)
	_check("dolu çantaya girmez", main.bag_add("wood", 3), 0)
	main.inv["wood"] = 90
	main.bag_add("wood", 1)
	_check("fazlalık silinmez", int(main.inv["wood"]), 90)
	for lv in 5:
		main.up["bag"] = lv
		for bi in 60:
			var b: Dictionary = main.ProgS.bounty(bi, 1 + bi, main.bag_cap())
			if (b["kind"] == "wood" or b["kind"] == "stone") and int(b["goal"]) > main.bag_cap():
				_say("HATA ilan çantaya sığmıyor: %d" % int(b["goal"]))
	main.inv["wood"] = 5
	main.open_bag(false, 0)
	await _until(func(): return false, 10)
	main.close_shop()
	# kalp
	main.max_hp = 10
	_check("altıncı kalp", int(main.add_heart()), 1)
	_check("yedinci kalp yok", int(main.add_heart()), 0)
	_check("en çok 6 kalp", main.max_hp, 12)
	# en iyi silahla kaç vuruşta ölüyorlar
	main.weapon_i = main.CD.WEAPONS.size() - 1
	main.up["pow"] = 8
	main.bonus = 3
	main.pow_t = 0.0
	main.lvl = 20
	var want := {"slime": [3, 4], "shadow": [4, 5], "bat": [2, 3], "boar": [6, 7], "golem": [8, 10]}
	main.player.position = Vector2(1200, 1200)
	for ty in want:
		for w in main.CD.WEAPONS.size():
			main.weapon_i = w
			var n := ceili(float(main.enemy_hp(ty)) / float(main.dmg_val()))
			_say("%s, silah %d: %d vuruş (can %d, hasar %d)" % [ty, w, n, main.enemy_hp(ty), main.dmg_val()])
			if w == main.CD.WEAPONS.size() - 1 and (n < want[ty][0] or n > want[ty][1]):
				_say("HATA %s vuruş sayısı %d" % [ty, n])
	var bh := ceili(float(main.enemy_hp("boss")) / float(main.dmg_val()))
	_say("muhafız: %d vuruş" % bh)
	# yorulma
	for e in main.enemies.duplicate():
		main.damage_enemy(e, 99999, 0.0)
	await _until(func(): return main.enemies.is_empty(), 200)
	main.sta = 100.0
	main.tired = 0.0
	main.atk_cd = 0.0
	main.weapon_i = 0
	var sw := 0
	var prev := 0.0
	var dummy = main._make_enemy("golem", main.player.position + Vector2(26, 0))
	dummy.hp = 99999
	dummy.max_hp = 99999
	main.attack_held = true
	for k in 900:
		main.attack_held = true
		dummy.cd = 9.0
		dummy.st = ""
		dummy.position = main.player.position + Vector2(26, 0)
		await _until(func(): return false, 1)
		if main.player.atk > prev + 0.01:
			sw += 1
		prev = main.player.atk
		if main.tired > 0.0:
			break
	_say("basılı tutunca %d vuruşta yoruldu" % sw)
	_check("yorulma sayısı", int(sw >= 6 and sw <= 8), 1)
	_check("yorulunca bırakır", int(main.attack_held), 0)
	var rest: bool = await _until(func(): return main.tired <= 0.0, 200)
	_check("soluklandı", int(rest and main.sta > 40.0), 1)
	main.damage_enemy(dummy, 999999, 0.0)
	# özel saldırılar: her canavar işaret verip saldırmalı
	for ty in want:
		var e = main._make_enemy(ty, main.player.position + Vector2(70, 0))
		var seen := {}
		for k in 500:
			await _until(func(): return false, 1)
			if not is_instance_valid(e) or e.dying >= 0.0:
				break
			main.player.inv_t = 1.0
			e.fade = 1.0          # gölge gündüz solmasın
			if e.position.distance_to(main.player.position) > 240.0:
				e.position = main.player.position + Vector2(70, 0)
			seen[e.st] = true
			if seen.has("wind") and seen.has("go") and (seen.has("rest") or seen.has("stun")):
				break
		_check("%s özel saldırısı" % ty, int(seen.has("wind") and seen.has("go")), 1)
		if is_instance_valid(e):
			main.damage_enemy(e, 99999, 0.0)
	# eski kayıt
	main.up["hp"] = 5
	main.max_hp = 26
	main.up["bag"] = 0
	main.inv["wood"] = 300
	main.inv["coin"] = 100
	main.refund = 0
	main.save_game()
	var d: Dictionary = main._load()
	_check("kayıt okundu", int(not d.is_empty()), 1)
	if not d.is_empty():
		d.erase("rev")
		main._apply_save(d)
		_check("eski kayıt kalbi", main.max_hp, 12)
		_check("kalp parası geri", main.refund, 140 + 220 + 330)
		_check("eski malzeme durur", int(main.inv["wood"]), 300)
		main._show_news()
		_check("yenilikler penceresi", int(main.dialog != null), 1)
		main.choose(main.dialog["opts"][0])
		_check("yenilikler hemen kapanmaz", int(main.dialog != null), 1)
		for k in 400:
			if main.dialog_wait() <= 0.0:
				break
			await get_tree().process_frame
		main.choose(main.dialog["opts"][0])
		_check("5 saniye sonra kapanır", int(main.dialog == null), 1)
		main.dialog = null
	# sesler
	var eksik := 0
	for n in ["dolu", "yoruldu", "domuz", "golem_hazir", "kosu", "atil", "vurus_tas3", "olum_domuz", "savur2", "hasar3"]:
		eksik += int(main.snd.streams.get(n) == null)
	_check("yeni sesler", eksik, 0)


## 1.0.3: ev görevleri, eski kayıt sırası, Ömrüye, hazır zemin ve çözünürlük
func _stage14() -> void:
	main.dialog = null
	main.shop = null
	main.up["bag"] = 0
	main.house_lv = 1
	main.phouse_node.set_level(1)
	main.qi = 0
	main.qc = 0.0
	main.inv["wood"] = 10
	main._talk_arda()
	main.dialog = null
	_check("ev görevi geldi", int(main.cq_kind() == "home"), 1)
	main.play_time = floorf(main.play_time / main.DAY) * main.DAY + main.DAY + 30.0
	_check("ilk uyku gündüz olur", int(main.can_sleep()), 1)
	main.guide = {}
	main.guide_t = 0.0
	await _until(func(): return main.guide.has("p"), 60)
	_check("ok evi gösteriyor", int(main.guide.get("p", Vector2.ZERO) == main.WorldS.DOOR), 1)
	main.player.position = main.WorldS.DOOR + Vector2(0, 6)
	main._talk_home()
	main.choose(main.dialog["opts"][0])
	await _until(func(): return main.sleep_fx == null, 400)
	_check("uyuyunca görev bitti", int(main.quest_ready()), 1)
	main.play_time = floorf(main.play_time / main.DAY) * main.DAY + 30.0
	main._talk_arda()
	main.dialog = null
	_check("sonra gündüz uyunmaz", int(main.can_sleep()), 0)
	_check("sıra taşta", int(main.cq_kind() == "stone"), 1)
	main.inv["stone"] = 6
	main._talk_arda()
	main.dialog = null
	_check("sıra ev büyütmede", int(main.cq_kind() == "house"), 1)
	main.inv["wood"] = 20
	main.inv["stone"] = 10
	main.inv["coin"] = maxi(40, int(main.inv["coin"]))
	_check("ev malzemesi çantaya sığar", int(main.bag_cap() >= int(main.HOUSE_LV[2]["wood"])), 1)
	main._talk_home()
	main.choose(main.dialog["opts"][1])
	_check("ev büyüdü, görev hazır", int(main.house_lv == 2 and main.quest_ready()), 1)
	main._talk_arda()
	main.dialog = null
	_check("sıra balçıkta", int(main.cq_kind() == "slime"), 1)
	# eski kayıttaki görev sırası
	main.save_game()
	var d: Dictionary = main._load()
	for c in [[0, 0], [1, 2], [2, 4], [10, 12]]:
		d["rev"] = 102
		d["qi"] = c[0]
		main._apply_save(d)
		_check("eski görev %d" % c[0], main.qi, c[1])
	main.news = 0
	# Ömrüye
	var O = main.koy.omr
	main.in_dungeon = false
	main.player.position = Vector2(700, 700)
	for i in 400:
		var q := Vector2(500.0 + i * 7.0, 500.0 + fmod(i * 53.0, 900.0))
		if main.world.biome(floori(q.x / 32.0), floori(q.y / 32.0)) == 4 and not main.world.blocked(q.x, q.y, 14.0):
			main.player.position = q
			break
	main._update_chunks(true, main.player.position)
	main._snap_cam()
	main.qi = 5
	O.mode_t = 0.0
	var acts := {}
	for k in 900:
		await _until(func(): return false, 1)
		acts[O.act] = true
		if O.mode == "iz" and acts.has("gozle"):
			break
	_check("Ömrüye gözlüyor", int(O.mode == "iz" and acts.has("gozle")), 1)
	_say("Ömrüye: kip %s, hâl %s, görülen %s, uzaklık %d, kalan %.0f, oyuncu %s, kayık %s, görev %d" % [O.mode, O.act, str(acts.keys()), int(O.position.distance_to(main.player.position)), O.mode_t, str(main.player.position), str(main.player.boat), main.qi])
	main.player.dir = (O.position - main.player.position).angle()
	await _until(func(): return O.act == "saklan", 60)
	acts[O.act] = true
	O.act = "gozle"
	O.tree = Vector2.INF
	O.position = main.player.position + Vector2(60, 0)
	await _until(func(): return O.act == "kac", 30)
	_check("yaklaşınca kaçıyor", int(O.act == "kac"), 1)
	await _until(func(): return O.act != "kac", 200)
	O.act = "dustu"
	O.act_t = 3.0
	_check("düşünce konuşulur", int(main.koy.nearest(O.position, 46.0) == O), 1)
	main.koy.talk(O)
	_check("Ömrüye konuştu", int(main.dialog != null), 1)
	main.dialog = null
	O.mode_t = 0.0
	O.act = "gozle"
	await _until(func(): return O.mode == "koy", 900)
	_check("Ömrüye köye döndü", int(O.mode == "koy"), 1)
	# çözünürlük düşüp geri gelsin: ekrandaki yerler değişmemeli
	main.auto_on = false
	for g in [1, 0, 2]:
		main.set_gfx(g)
		for lv in [0, 2, 1, 0]:
			main.auto_lv = lv
			main._apply_auto()
			await _until(func(): return false, 12)
			var sp: Vector2 = main.to_screen(main.player.position)
			var c2: Vector2 = main.get_viewport_rect().size / 2.0
			if sp.distance_to(c2) > 60.0:
				_say("HATA çözünürlük %d/%d: oyuncu ekranda yanlış yerde %s" % [g, lv, str(sp)])
	_check("dünya ana ekranda", int(main.dunya.get_parent() == main), 1)
	_check("zemin parçaları boyandı", int(main.zemin.used.size() == main.chunks.size()), 1)
	main.set_gfx(1)
	# ağaç ve kayalar sıraya konunca eksik kalmasın
	main.player.position += Vector2(700, 0)
	await _until(func(): return main.prop_q.is_empty() and main.chunk_jobs.is_empty(), 300)
	var eksik := 0
	for k in main.chunks:
		for i in 64:
			var t := Vector2i(k.x * 8 + i % 8, k.y * 8 + (i >> 3))
			var ro: int = main.world.raw_obj(t.x, t.y)
			if ro != 0 and ro != 5 and not main.world.removed.has(t) and not main.prop_at.has(t):
				eksik += 1
	_check("eksik ağaç yok", eksik, 0)


func _fish_guide_done() -> bool:
	OS.delay_msec(8)   # arama ayrı iş parçacığında; ona gerçek zaman tanı
	return str(main.guide.get("k", "")).ends_with("/1")


func _key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k as Key
	e.pressed = down
	Input.parse_input_event(e)
