extends Node
## Ses sistemi: efektler (aynı anda en fazla 10), ortam sesleri (ateş, yağmur, kuşlar,
## cırcır böcekleri, dalgalar) ve müzik (gündüz / köy / gece arasında yumuşak geçiş).
## Ses seviyeleri "Muzik", "Efekt" ve "Ortam" veri yollarından ayarlanır.

const WorldS = preload("res://world.gd")
const SFX := ["savur", "vurus", "hasar", "olum_balcik", "olum_golge", "olum_golem", "balta", "kazma", "agac",
	"altin", "toplama", "ye", "sandik", "balik", "adim_cimen", "adim_kum", "adim_su", "tik", "satin", "gorev", "ev", "uyku",
	"kapi", "boss_kukre", "boss_vurus", "tas_dusus", "anahtar", "kup", "diken", "adim_tas", "kristal", "yarasa", "zafer", "portal",
	"olta_at", "balik_cek", "yakaladin", "ekim", "sulama", "hasat", "uretim",
	"vurus_tas", "domuz", "olum_domuz", "kosu", "golem_hazir", "atil", "yoruldu", "dolu"]
## Sık duyulan seslerin 3 çeşidi var (sfx_x, sfx_x2, sfx_x3); üst üste aynısı çalmaz
const VARIANTS := ["savur", "vurus", "vurus_tas", "balta", "kazma", "hasar", "adim_cimen", "adim_kum", "adim_tas"]
const AMB := ["ates", "yagmur", "kus", "cirgir", "dalga", "magara"]
## Ortam seslerinin kendi seviyeleri (dB)
const AMB_GAIN := {"ates": 4.0, "yagmur": -5.0, "kus": -9.0, "cirgir": -13.0, "dalga": -8.0, "magara": -4.0}
const MUS := ["koy", "gunduz", "gece", "zindan", "boss"]
const FADE_TIME := 3.0

var main
var streams := {}
var tracks := {}
var pool: Array = []
var pool_i := 0
var amb := {}
var amb_level := {}
var mus_new: AudioStreamPlayer
var mus_old: AudioStreamPlayer
var cur_track := ""
var fade := 1.0
var duck := 1.0
var near_water := 0.0
var water_t := 0.0
var last_play := {}
var last_var := {}
var coin_combo := 0


func _ready() -> void:
	_bus("Muzik")
	_bus("Efekt")
	_bus("Ortam")
	for n in SFX:
		streams[n] = load("res://sfx_%s.ogg" % n)
	for n in VARIANTS:
		for k in [2, 3]:
			streams["%s%d" % [n, k]] = load("res://sfx_%s%d.ogg" % [n, k])
	# aynı anda çok ses çalınca cızırtı olmasın
	if AudioServer.get_bus_effect_count(0) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, lim)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Efekt"
		add_child(p)
		pool.append(p)
	for n in AMB:
		var s = load("res://amb_%s.ogg" % n)
		if s is AudioStreamOggVorbis:
			s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = "Ortam"
		p.volume_db = -80.0
		add_child(p)
		amb[n] = p
		amb_level[n] = 0.0
	# müzikler baştan yüklenir; parça değişirken oyun takılmaz
	for n in MUS:
		var s = load("res://mus_%s.ogg" % n)
		if s is AudioStreamOggVorbis:
			s.loop = true
		tracks[n] = s
	mus_new = AudioStreamPlayer.new()
	mus_new.bus = "Muzik"
	add_child(mus_new)
	mus_old = AudioStreamPlayer.new()
	mus_old.bus = "Muzik"
	add_child(mus_old)
	apply_volumes()


func _bus(bus_name: String) -> int:
	var i := AudioServer.get_bus_index(bus_name)
	if i == -1:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")
	return i


func _set_bus(bus_name: String, v: float) -> void:
	var i := _bus(bus_name)
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


func apply_volumes() -> void:
	var mv: float = main.music_vol
	var sv: float = main.sfx_vol
	_set_bus("Muzik", mv)
	_set_bus("Efekt", sv)
	_set_bus("Ortam", sv)


## Efekt çal. pos verilirse oyuncuya uzaklığa göre kısılır.
func play(sfx_name: String, pos = null, vol_db: float = 0.0, pitch_var: float = 0.08, min_gap: float = 0.0) -> void:
	if not streams.has(sfx_name) or streams[sfx_name] == null:
		return
	var now: float = main.real_time
	if min_gap > 0.0 and now - float(last_play.get(sfx_name, -99.0)) < min_gap:
		return
	last_play[sfx_name] = now
	var v := vol_db
	if pos != null and main.player != null:
		var d: float = main.player.position.distance_to(pos)
		if d > 720.0:
			return
		v -= d / 720.0 * 16.0
	var p: AudioStreamPlayer = null
	for k in pool.size():
		var q: AudioStreamPlayer = pool[(pool_i + k) % pool.size()]
		if not q.playing:
			p = q
			pool_i = (pool_i + k + 1) % pool.size()
			break
	if p == null:
		p = pool[pool_i]
		pool_i = (pool_i + 1) % pool.size()
	var key := sfx_name
	if VARIANTS.has(sfx_name):
		var k: int = (int(last_var.get(sfx_name, 0)) + randi_range(1, 2)) % 3
		last_var[sfx_name] = k
		if k > 0:
			key = "%s%d" % [sfx_name, k + 1]
	p.stream = streams[key]
	p.volume_db = v
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


## Arka arkaya toplanan altınlarda ses giderek incelir
func coin() -> void:
	var now: float = main.real_time
	if now - float(last_play.get("altin", -99.0)) > 0.5:
		coin_combo = 0
	if now - float(last_play.get("altin", -99.0)) < 0.045:
		return
	coin_combo = mini(coin_combo + 1, 12)
	last_play["altin"] = now
	var p: AudioStreamPlayer = pool[pool_i]
	pool_i = (pool_i + 1) % pool.size()
	p.stream = streams["altin"]
	p.volume_db = -3.0
	p.pitch_scale = 1.0 + coin_combo * 0.045
	p.play()


func step(kind: String) -> void:
	match kind:
		"su":
			play("adim_su", null, -4.0, 0.12)
		"kum":
			play("adim_kum", null, -7.0, 0.12)
		"kar":
			play("adim_kum", null, -8.0, 0.1)
		"tas":
			play("adim_tas", null, -6.0, 0.12)
		_:
			play("adim_cimen", null, -8.0, 0.15)


func ui() -> void:
	play("tik", null, -4.0, 0.03, 0.04)


func _track() -> String:
	if main.state != "play" or main.player == null:
		return "koy"
	if main.in_dungeon:
		if main.dungeon != null and main.dungeon.boss_state == "fight":
			return "boss"
		return "zindan"
	if main.darkness() > 0.35:
		return "gece"
	if main.player.position.length() < (WorldS.VILLAGE_R + 3.0) * 32.0:
		return "koy"
	return "gunduz"


func _process(dt: float) -> void:
	if main == null or main.state == "loading":
		return
	# müzik
	var want := _track()
	if want != cur_track:
		cur_track = want
		var old_stream = mus_new.stream
		var old_pos := mus_new.get_playback_position() if mus_new.playing else 0.0
		mus_old.stream = old_stream
		if old_stream != null:
			mus_old.play(old_pos)
		mus_new.stream = tracks.get(want)
		mus_new.play()
		fade = 0.0 if old_stream != null else 1.0
	fade = minf(1.0, fade + dt / FADE_TIME)
	var target_duck := 1.0
	if main.paused:
		target_duck = 0.4
	elif main.sleep_fx != null:
		target_duck = 0.15
	elif main.map_open or main.shop != null:
		target_duck = 0.75
	if not main.in_dungeon:
		target_duck *= 1.0 - main.rain * 0.25
	duck = move_toward(duck, target_duck, dt * 1.5)
	mus_new.volume_db = linear_to_db(maxf(fade * duck, 0.001))
	mus_old.volume_db = linear_to_db(maxf((1.0 - fade) * duck, 0.001))
	if fade >= 1.0 and mus_old.playing:
		mus_old.stop()
	# ortam sesleri
	var lp: Vector2 = main.player.position if main.state == "play" else main.cam.position
	var dark: float = main.darkness()
	var rain: float = main.rain
	water_t -= dt
	if main.in_dungeon:
		near_water = 0.0
	elif water_t <= 0.0:
		water_t = 0.5
		var c := 0
		for i in 8:
			var a := TAU * i / 8.0
			var q := lp + Vector2(cos(a), sin(a)) * 170.0
			if main.world.elev(q.x / 32.0, q.y / 32.0) < WorldS.E_SHAL:
				c += 1
		near_water = c / 8.0
	var day := clampf(1.0 - dark / 0.3, 0.0, 1.0)
	var night := clampf((dark - 0.25) / 0.3, 0.0, 1.0)
	var in_village: bool = lp.length() < WorldS.VILLAGE_R * 32.0
	var want_lv := {
		"ates": clampf(1.0 - lp.distance_to(WorldS.FIRE) / 420.0, 0.0, 1.0),
		"yagmur": rain,
		"kus": day * (1.0 - rain) * (0.5 if in_village else 1.0),
		"cirgir": night * (1.0 - rain),
		"dalga": near_water,
		"magara": 0.0,
	}
	if main.in_dungeon:
		for k in want_lv:
			want_lv[k] = 0.0
		want_lv["magara"] = 1.0
	var mul := 0.4 if main.paused else 1.0
	for n in AMB:
		var lv: float = move_toward(amb_level[n], float(want_lv[n]) * mul, dt * 0.6)
		amb_level[n] = lv
		var p: AudioStreamPlayer = amb[n]
		if lv < 0.01:
			if p.playing:
				p.stop()
		else:
			if not p.playing:
				p.play(randf() * 10.0)
			p.volume_db = linear_to_db(lv) + float(AMB_GAIN[n])
