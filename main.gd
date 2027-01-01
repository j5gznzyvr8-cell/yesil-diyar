extends Node2D
## Yeşil Diyar — ana oyun döngüsü
## Açılış ekranı, dünya akışı, oyuncu, düşmanlar, savaş, toplama, köy, görevler,
## dükkân, ev ve uyku, hava durumu, gece-gündüz ve güneş gölgeleri, harita, kayıt.

const DU = preload("res://du.gd")
const WorldS = preload("res://world.gd")
const ChunkS = preload("res://chunk.gd")
const PropS = preload("res://prop.gd")
const VPropS = preload("res://vprop.gd")
const KoyS = preload("res://koy.gd")
const ZeminS = preload("res://zemin.gd")
const CD = preload("res://chars.gd")
const A = preload("res://actors.gd")
const FxS = preload("res://fx.gd")
const HudS = preload("res://hud.gd")
const BK = preload("res://baker.gd")
const ART = preload("res://art.gd")
const LifeS = preload("res://life.gd")
const MapS = preload("res://map.gd")
const SoundS = preload("res://sound.gd")
const DungeonS = preload("res://dungeon.gd")
const CaveS = preload("res://cave.gd")
const FishS = preload("res://fishing.gd")
const FarmS = preload("res://farm.gd")
const TipsS = preload("res://tips.gd")
const ProgS = preload("res://prog.gd")
const I18N = preload("res://i18n.gd")

static var autostart := false

const TILE := 32
const RCW := 256
const DAY := 300.0
const SAVE_PATH := "user://kayit.json"
const SAVE_TMP := "user://kayit.yeni"
const SAVE_BAK := "user://kayit.yedek"
const SET_PATH := "user://ayarlar.json"
const ETYPES := {
	"slime": {"hp": 4, "hits": 3.4, "sp": 66.0, "r": 11.0, "atk": 1, "sight": 260.0, "c0": 1, "c1": 3},
	"shadow": {"hp": 6, "hits": 4.4, "sp": 104.0, "r": 12.0, "atk": 2, "sight": 330.0, "c0": 2, "c1": 5},
	"boar": {"hp": 8, "hits": 6.4, "sp": 82.0, "r": 14.0, "atk": 2, "sight": 270.0, "c0": 3, "c1": 6},
	"golem": {"hp": 12, "hits": 9.0, "sp": 50.0, "r": 16.0, "atk": 2, "sight": 250.0, "c0": 5, "c1": 9},
	"bat": {"hp": 3, "hits": 2.4, "sp": 116.0, "r": 9.0, "atk": 1, "sight": 290.0, "c0": 1, "c1": 2},
	"boss": {"hp": 60, "hits": 46.0, "sp": 56.0, "r": 28.0, "atk": 2, "sight": 900.0, "c0": 0, "c1": 0},
}
const MAX_HP := 12               # en fazla 6 kalp
## Çanta: her malzemeden en çok kaç tane taşınır (Latif'te büyütülür)
const BAG_CAP := [20, 40, 70, 110, 150]
const BAG_KEYS := ["wood", "stone", "berry", "gel", "fish_sazan", "fish_hamsi", "fish_alabalik", "fish_yayin", "fish_altin", "havuc", "misir", "kabak"]
# yorulma
const STA_FIGHT := 15.0          # bir vuruşun yorgunluğu (100 üzerinden)
const STA_WORK := 6.0            # ağaç, kaya
const TIRED_T := 1.5
const QUESTS := [
	{"t": "Kışa Hazırlık", "kind": "wood", "goal": 10,
		"d": "Hoş geldin yolcu! Ben Sabri, bu köyün muhtarıyım. Meydanın güneyindeki kulübeyi sana ayırdık, birazdan göstereceğim.\nKöyümüz kışa hazırlanıyor. Bana 10 odun getirir misin? Ağaçlara vurarak odun toplayabilirsin."},
	{"t": "Yeni Yuvan", "kind": "home", "goal": 1,
		"d": "Çok yoruldun! Sarı oku izle: kapısında \"Evin\" yazan kulübe artık senin.\nKapıdan gir ve bir güzel uyu. Uyuyunca canın dolar, sabah olur. Sonra yanıma gel."},
	{"t": "Yıkık Duvar", "kind": "stone", "goal": 6,
		"d": "Köy duvarı çatladı. Kayalardan 6 taş getir. Tepelerde bolca kaya bulursun."},
	{"t": "Evini Büyüt", "kind": "house", "goal": 1,
		"d": "O kulübe sana dar gelir! 20 odun, 10 taş ve 40 altın topla, kapına git ve \"Ev yap\" de.\nBüyüyen evin bahçesi her sabah sana böğürtlen verir."},
	{"t": "Balçık İstilası", "kind": "slime", "goal": 8,
		"d": "Balçıklar tarlalarımızı yiyor! Köyün dışında 8 balçık yen."},
	{"t": "Kayıp Hazine", "kind": "chest", "goal": 1,
		"d": "Atalarımız diyarın dört bir yanına sandıklar saklamış. Uzaklara git, bir tane bul ve aç."},
	{"t": "Gece Bekçisi", "kind": "shadow", "goal": 5,
		"d": "Hava kararınca mor gölgeler ortaya çıkar. 5 gölge yen ve köyümüzü koru."},
	{"t": "Taş Devler", "kind": "golem", "goal": 3,
		"d": "Tepelerde taş golemler uyanmış. 3 tanesini yen. Dikkat et, çok sağlamlar!"},
	{"t": "Ufkun Ötesi", "kind": "far", "goal": 120,
		"d": "Gerçek bir kâşif ol: köyden en az 120 adım uzağa git, sonra dönüp bana anlat."},
	{"t": "Kadim Mağara", "kind": "boss", "goal": 1,
		"d": "Tepelerin eteğinde eski bir mağara var. Derinliklerinde Kadim Muhafız uyuyor; geceleri homurtusu köye kadar geliyor.\nMağaraya gir, taş kapının anahtarını bul ve Muhafız'ı yen. Yanına böğürtlen almayı unutma!"},
	{"t": "Balıkçı Ruhu", "kind": "fish", "goal": 3,
		"d": "Biraz dinlenmeyi hak ettin! Latif'ten bir olta al (Çiftlik sekmesi), su kenarında 3 balık tut.\nŞamandıra batınca hemen Çek!, sonra ibre yeşil bölgeye gelince bir daha Çek!"},
	{"t": "Bereketli Toprak", "kind": "harvest", "goal": 6,
		"d": "Evinin yanındaki tarlayı senin için sürdük. Latif'ten tohum al, ek ve her gün sula; yağmur yağarsa kendiliğinden sulanır.\nBüyüyünce topla ve 6 ürün hasat et."},
]
## Çalışma masası tarifleri ("fish" herhangi bir balık demek)
const RECIPES := [
	{"id": "iksir", "n": "Şifa İksiri", "need": {"berry": 3, "gel": 2}, "desc": "Bütün canını doldurur"},
	{"id": "izgara", "n": "Izgara Balık", "need": {"fish": 1, "wood": 1}, "desc": "2 kalp doldurur"},
	{"id": "corba", "n": "Sebze Çorbası", "need": {"havuc": 2, "misir": 1}, "desc": "Canı doldurur, 90 sn hız"},
	{"id": "turta", "n": "Kabak Turtası", "need": {"kabak": 1, "berry": 2}, "desc": "2 dakika boyunca +2 hasar"},
	{"id": "olta2", "n": "Usta Olta", "need": {"wood": 8, "stone": 4, "gel": 3}, "desc": "Yeşil bölge %30 genişler"},
]
const ITEM_NAMES := {"berry": "böğürtlen", "gel": "jöle", "fish": "balık", "wood": "odun", "stone": "taş",
	"havuc": "havuç", "misir": "mısır", "kabak": "balkabağı", "iksir": "Şifa İksiri", "izgara": "Izgara Balık",
	"corba": "Sebze Çorbası", "turta": "Kabak Turtası"}
const UPGRADES := [
	{"key": "bag", "name": "Büyük Çanta", "desc": "Her malzemeden daha çok taşırsın", "costs": [60, 150, 320, 650]},
	{"key": "hp", "name": "Dayanıklılık", "desc": "Her seviye +1 kalp", "costs": [80, 240]},
	{"key": "pow", "name": "Güç", "desc": "Her seviye +1 hasar", "costs": [60, 130, 240, 380, 560, 800, 1100, 1500]},
	{"key": "spd", "name": "Çeviklik", "desc": "Her seviye %8 daha hızlı", "costs": [30, 70, 120]},
	{"key": "mag", "name": "Mıknatıs", "desc": "Eşyaları uzaktan çeker", "costs": [25, 60]},
]
const WEAPON_NOTE := ["", "", "Ağaçları 2 kat hızlı keser", "Uzun menzil", "Işıldar", "Alev saçar"]
const HOUSE_LV := [
	{},
	{"name": "Kulübe", "desc": "Küçük ama senin. Sobası ve yatağı var."},
	{"name": "Ev", "desc": "Taş temelli, bahçeli, sıcacık bir ev.", "wood": 20, "stone": 10, "coin": 40},
	{"name": "Konak", "desc": "İki katlı, bayraklı; köyün en güzel evi!", "wood": 50, "stone": 30, "coin": 120},
]

var QL: Array = QUESTS
var UPL: Array = UPGRADES
var WNOTE: Array = WEAPON_NOTE
var state := "loading"           # loading, title, play
var has_save := false
var world
var dunya: Node2D                # oyun dünyasının kökü: tam ekranda doğrudan, tasarrufta küçük görüntüde çizilir
var dunya_vp: SubViewport
var dunya_rect: TextureRect
var dunya_sc := 1.0
var zemin
var zemin_pt := -99.0
var live_mat: ShaderMaterial     # ekrandaki sulu zemin (zemin.gdshader)
var dry_mat: ShaderMaterial      # ekrandaki susuz zemin (kuru.gdshader)
var prop_q: Array = []           # henüz görünmeyen parçaların sırada bekleyen ağaç ve kayaları
var auto_on := true
var auto_lv := 0                 # FPS düşük kalınca 1-2: çözünürlük ve ışık azalır
var auto_n := 0
var auto_t := 0
var auto_low := 0
var auto_ok := 0.0
var auto_need := 60.0
var terrain_layer: Node2D
var ysort: Node2D
var ground_fx
var fx
var hud
var life
var glow
var map
var cam: Camera2D
var canvas_mod: CanvasModulate
var player
var shader_mat: ShaderMaterial
var sprite_mat: ShaderMaterial
var sway_mat: ShaderMaterial
var bush_mat: ShaderMaterial
var shadow_mat: ShaderMaterial
var shadow_sway_mat: ShaderMaterial
var post_mat: ShaderMaterial
var vign_mat: ShaderMaterial
var post_rect: ColorRect
var vign_rect: ColorRect
var rain_node
var light_tex: GradientTexture2D
var lights: Array = []
var halos: Array = []
var player_light: PointLight2D
var village: Array = []
var phouse_node
var npcs: Array = []
var chunks := {}
var chunk_jobs := {}
var prop_at := {}
var bush_regrow: Array = []
var enemies: Array = []
var items: Array = []

var play_time := DAY * 0.1
var real_time := 0.0
var last_dt := 0.016
var inv := {"coin": 0, "wood": 0, "stone": 0, "berry": 0, "gel": 0,
	"fish_sazan": 0, "fish_hamsi": 0, "fish_alabalik": 0, "fish_yayin": 0, "fish_altin": 0,
	"seed_havuc": 0, "seed_misir": 0, "seed_kabak": 0, "havuc": 0, "misir": 0, "kabak": 0,
	"iksir": 0, "izgara": 0, "corba": 0, "turta": 0}
var RCL: Array = RECIPES
var INAMES: Dictionary = ITEM_NAMES
var rod := 0                     # 0 yok, 1 olta, 2 usta olta
var pow_t := 0.0
var last_day := -1
var fishing
var farm
var tips
var tips_saved = []
var boat_owned := false
var koy                   # büyüyen köy (koy.gd)
var koy_save := {}
var at_shore := false
var shore_t := 0.0
var shore_on := false
var shore_msg_t := 0.0
var push_t := 0.0
var push_msg_t := 0.0
var safe_p := Vector2.INF   # oyuncunun son rahat durduğu nokta
var crumb_t := 0.0
var stuck_t := 0.0
var esc_on := false
var hp := 10
var max_hp := 4          # 2 kalp
var bonus := 0
var weapon_i := 0
var owned: Array = [true, false, false, false, false, false]
var up := {"hp": 0, "pow": 0, "spd": 0, "mag": 0, "bag": 0}
var sta := 100.0          # güç çubuğu
var tired := 0.0          # soluklanma süresi
var sta_wait := 0.0
var tired_said := false
var news := 0                  # eski kayıt: 1 → 1.0.3 yenilikleri, 2 → 1.0.2 de
var refund := 0            # eski kayıttan geri ödenen altın (açılışta söylenir)
var full_t := 0.0         # "çantan dolu" uyarısını sık sık tekrarlama
var lantern := false
var house_lv := 1
var rest_t := 0.0
var qi := 0
var qc := 0.0
# uzun ilerleme
var xp := 0
var lvl := 1
var bn := 0
var bounty := {}
var stats := {"kills": 0, "elites": 0, "wood": 0, "stone": 0, "fish": 0, "gold_fish": 0, "harvest": 0, "crafts": 0, "bounties": 0, "boss": 0}
var ach := {}
var ach_t := 0.0
var inv_prev := {}
var ACHL: Array = ProgS.ACH
var ads = null            # ödüllü reklamlar (ads.gd)
var gift_day := ""        # günlük hediyenin son alındığı gün
var gift_n := 0           # o gün alınan hediye sayısı
var ad_wait := 600.0      # ödüllü geçiş reklamına kalan en az süre (sn)
var offer := ""           # molada önerilecek reklam: "boss" ya da "gecis"
var offer_t := 0.0
var boss_bonus := 0       # yenilen boss'un ikiye katlanabilecek altını
var kb := Vector2.ZERO
var atk_cd := 0.0
var hit_t := 0.0
var hit_stop := 0.0
var shake := 0.0
var spawn_t := 0.0
var save_t := 5.0
var regrow_t := 1.0
var explore_t := 0.0
var fog_t := 0.0
var last_zone := -1
var step_i := 0
var dialog = null
var shop = null
var sleep_fx = null
var map_open := false
var map_zoom := 2.0
var map_center := Vector2(128, 128)
var toast_text := ""
var toast_t := 0.0
var attack_held := false
var rain := 0.0
var rain_target := 0.0
var rain_t := 90.0
var wet := 0.0
var guide := {}
var guide_t := 0.0
var guide_job := {}
var guide_from := Vector2.INF   # son aramanın yapıldığı yer
var guide_n := 0                # yapılan arama sayısı (deneme için)
var guide_task := -1
var in_dungeon := false
var dungeon = null
var dg := {"key": false, "door": false, "boss": false, "chest": false, "depth": 1, "kills": 0}
var trans = null
var cave_node

var vib_on := true
var music_vol := 0.7
var sfx_vol := 0.85
var snd
var show_fps := false
var guide_on := true
var battery := false
var lang := ""
const VERSION := "1.0.3"
const PRIVACY_URL := "https://j5gznzyvr8-cell.github.io/gizlilik.html"
var gfx := 1                      # 0 Düşük, 1 Orta, 2 Yüksek
var paused := false
var paused_at := 0.0
var GFX_NAMES := ["Düşük", "Orta", "Yüksek"]
var GFX_DESC := ["En akıcı, pil dostu", "Dengeli görüntü ve hız", "Tüm efektler, en gerçekçi görüntü"]


# ============================================================ kurulum
func _ready() -> void:
	randomize()
	_load_settings()
	if lang != "tr" and lang != "en":
		lang = "tr" if OS.get_locale_language() == "tr" else "en"
	I18N.set_lang(lang)
	_build_layers()
	snd = SoundS.new()
	snd.main = self
	add_child(snd)
	if not BK.tried():
		await _bake()
	world = WorldS.new()
	var s := _load()
	if s.is_empty():
		world.setup(randi() % 1000000000)
	has_save = not s.is_empty()
	_build_scene()
	map = MapS.new()
	map.start(world, _fog_from_save(s))
	if has_save:
		_apply_save(s)
	else:
		player.position = WorldS.SPAWN
	tips = TipsS.new()
	tips.main = self
	add_child(tips)
	tips.setup(tips_saved, has_save and qi > 0)
	world.play_time = play_time
	cam.position = player.position
	cam.reset_smoothing()
	get_viewport().size_changed.connect(_on_resize)
	_on_resize()
	apply_gfx()
	_update_chunks(true)
	if autostart:
		autostart = false
		start_play()
	else:
		state = "title"
		cam.position_smoothing_enabled = false
	koy = KoyS.new()
	koy.main = self
	add_child(koy)
	koy.setup(koy_save)
	_setup_ads()
	# GitHub derlemesinde otomatik zindan denemesi (telefonda çalışmaz)
	if OS.get_environment("CI") == "true":
		var sm = load("res://smoke.gd").new()
		sm.main = self
		add_child(sm)


# ============================================================ ödüllü reklamlar
## Reklam düğümü oyunun kökünde durur; yeni dünya kurulunca yeniden başlatılmaz.
## Eklenti yoksa (bilgisayarda önizleme) ads boş kalır ve reklam düğmeleri hiç görünmez.
func _setup_ads() -> void:
	if not ResourceLoader.exists("res://addons/admob/gdscript/src/api/MobileAds.gd"):
		return
	ads = get_tree().root.get_node_or_null("Reklam")
	if ads != null:
		return
	var S = load("res://ads.gd")
	if S == null:
		return
	ads = S.new()
	ads.name = "Reklam"
	get_tree().root.add_child.call_deferred(ads)


func ads_ok() -> bool:
	return ads != null and ads.available()


## Reklamı gösterir, sonuna kadar izlenirse on_reward çağrılır.
## Reklam boyunca açık duran konuşma penceresi oyunu durdurur.
## next: reklamdan sonraki pencerenin düğmeleri (boşsa yalnızca "Tamam")
func watch_ad(on_reward: Callable, thanks: String, next: Array = []) -> void:
	if not ads_ok():
		open_dialog("Reklam", "Şu an gösterilecek reklam yok. Biraz sonra yeniden dene.", next if not next.is_empty() else [{"l": "Tamam"}])
		return
	open_dialog("Reklam", "Reklam açılıyor…", [{"l": "Kapat"}])
	ads.show_rewarded(_ad_done.bind(on_reward, thanks, next))


func _ad_done(ok: bool, on_reward: Callable, thanks: String, next: Array) -> void:
	ad_wait = maxf(ad_wait, AD_GAP)
	var opts: Array = next if not next.is_empty() else [{"l": "Tamam"}]
	if ok:
		on_reward.call()
		snd.play("satin", null, 0.0, 0.0)
		haptic(40)
		save_game()
		open_dialog("Teşekkürler!", thanks, opts)
	else:
		open_dialog("Reklam", "Reklam sonuna kadar izlenmedi, ödül verilmedi.", opts)


# ------------------------------------------------------------ molalarda reklam önerisi
const AD_GAP := 300.0        # iki reklam arasında en az 5 dakika
const GECIS_COIN := 50


func set_offer(w: String) -> void:
	offer = w
	offer_t = 0.7


## Mağaradan çıkınca ya da sabah olunca: boss ganimetini katlama ya da ödüllü geçiş reklamı
func _update_offer(dt: float) -> void:
	ad_wait = maxf(0.0, ad_wait - dt)
	if dialog != null and dialog.has("cd"):
		_tick_gecis(dt)
		return
	if offer == "" or dialog != null or shop != null or map_open or sleep_fx != null or trans != null or player.dying > 0.0:
		return
	offer_t -= dt
	if offer_t > 0.0:
		return
	offer = ""
	for e in enemies:
		if is_instance_valid(e) and e.dying < 0.0 and e.position.distance_to(player.position) < 260.0:
			return   # savaşın ortasında asla
	if boss_bonus > 0:
		var n := boss_bonus
		boss_bonus = 0
		if ads_ok():
			open_dialog("Boss ganimeti", "Muhafızın hazinesinden %d altın aldın. Reklam izlersen bir o kadar daha senin olur." % n,
				[{"l": "Reklam izle: +%d altın" % n, "f": watch_ad.bind(_add_coin.bind(n), "%d altın kazandın." % n)}, {"l": "Hayır, teşekkürler"}])
			return
	if ad_wait <= 0.0 and ads != null and ads.gecis_ready():
		_offer_gecis()


## AdMob kuralı: ödüllü geçiş reklamından önce ödülü söyleyen ve vazgeçme düğmesi olan tanıtım
func _offer_gecis() -> void:
	ad_wait = AD_GAP
	open_dialog("Mola ödülü", _gecis_text(5), [{"l": "Hemen izle", "f": _start_gecis}, {"l": "Geç"}])
	dialog["cd"] = 5.0


func _gecis_text(s: int) -> String:
	return I18N.t("Reklam %d saniye sonra başlıyor. Ödülün: %d altın." % [s, GECIS_COIN]) + "\n" + I18N.t("İstemiyorsan Geç'e bas.")


func _tick_gecis(dt: float) -> void:
	dialog["cd"] -= dt
	if dialog["cd"] <= 0.0:
		_start_gecis()
	else:
		dialog["text"] = _gecis_text(ceili(dialog["cd"]))


func _start_gecis() -> void:
	dialog = null
	if ads == null or not ads.gecis_ready():
		return
	open_dialog("Reklam", "Reklam açılıyor…", [{"l": "Kapat"}])
	ads.show_gecis(_ad_done.bind(_add_coin.bind(GECIS_COIN), "%d altın kazandın." % GECIS_COIN, []))


# ------------------------------------------------------------ eksiği reklamla tamamlama
const AD_MAT := {"wood": 15, "stone": 10}     # bir reklamın verdiği en çok malzeme


## Bir reklamın verdiği en çok altın
func ad_coin() -> int:
	return 60 + lvl * 10


## Çantada her malzemeden taşınabilecek en çok sayı
func bag_cap() -> int:
	return int(BAG_CAP[clampi(int(up["bag"]), 0, BAG_CAP.size() - 1)])


func bag_full(k: String) -> bool:
	return BAG_KEYS.has(k) and int(inv[k]) >= bag_cap()


## Çantaya koyar, sığanı döndürür (fazlası varsa eldekiler silinmez, yalnızca yenisi girmez)
func bag_add(k: String, n: int) -> int:
	var a := n
	if BAG_KEYS.has(k):
		a = clampi(bag_cap() - int(inv[k]), 0, n)
	inv[k] += a
	if a > 0 and hud != null:
		hud.picked(k)
	return a


func _say_full(k: String, at: Vector2) -> void:
	if real_time < full_t:
		return
	full_t = real_time + 1.6
	fx.text(at, "Çantan dolu", Color("ffb347"), true)
	snd.play("dolu", null, -2.0, 0.03)
	haptic(20)
	hud.picked(k)
	if not tips.done.has("full"):
		toast("Çantan dolu · Latif'ten büyüt")
		tips.done["full"] = true
		save_settings()


## +1 kalp. En fazla 6 kalp; zaten doluysa false.
func add_heart() -> bool:
	if max_hp >= MAX_HP:
		hp = max_hp
		return false
	max_hp = mini(MAX_HP, max_hp + 2)
	hp = max_hp
	return true


func _give(d: Dictionary) -> void:
	for k in d:
		inv[k] += int(d[k])


## {"wood": 3, "coin": 20} → "3 odun, 20 altın"
func _list(d: Dictionary) -> String:
	var parts := PackedStringArray()
	for k in d:
		var nm: String = "altın" if k == "coin" else ("balık" if str(k).begins_with("fish_") else str(ITEM_NAMES[k]))
		parts.append(str(int(d[k])) + " " + I18N.t(nm))
	return ", ".join(parts)


## "Eksiğin var" penceresi: need eksikler, give reklamın vereceği, back geri dönüş düğmesi
func _short_dialog(need: Dictionary, give: Dictionary, back: Dictionary) -> void:
	var g := _list(give)
	open_dialog("Eksiğin var", I18N.t("Eksik:") + " " + _list(need) + "\n" + I18N.t("Reklam izlersen kazanacağın:") + " " + g,
		[{"l": "Reklam izle ve al", "f": watch_ad.bind(_give.bind(give), I18N.t("Kazandın:") + " " + g, [back, {"l": "Kapat"}])}, back, {"l": "Kapat"}])


func _back_to_shop(tab: int) -> void:
	open_shop()
	shop["tab"] = tab


## Altın yetmedi: dükkânı kapatıp reklam öner. Reklam yoksa false döner.
func _short_coin(cost: int) -> bool:
	if not ads_ok():
		return false
	var miss := cost - int(inv["coin"])
	var tab := int(shop["tab"])
	close_shop()
	_short_dialog({"coin": miss}, {"coin": mini(miss, ad_coin())}, {"l": "Dükkâna dön", "f": _back_to_shop.bind(tab)})
	return true


func _short_house() -> void:
	var nx: Dictionary = HOUSE_LV[house_lv + 1]
	var need := {}
	var give := {}
	for k in ["wood", "stone", "coin"]:
		var m: int = int(nx[k]) - int(inv[k])
		if m > 0:
			need[k] = m
			give[k] = mini(m, ad_coin() if k == "coin" else int(AD_MAT[k]))
	if need.is_empty() or not ads_ok():
		_talk_home()
		return
	_short_dialog(need, give, {"l": "Eve dön", "f": _talk_home})


func _short_craft(i: int) -> void:
	var nd: Dictionary = RECIPES[i]["need"]
	var give := {}
	for k in nd:
		var m: int = int(nd[k]) - have(str(k))
		if m > 0:
			give["fish_sazan" if k == "fish" else k] = m
	close_shop()
	_short_dialog(give, give, {"l": "Masaya dön", "f": open_bag.bind(true, 1)})


## Odun ve taş görevlerinde Sabri'nin penceresine eklenen düğme
func _mat_opts(kind: String, goal: int) -> Array:
	if not AD_MAT.has(kind) or not ads_ok():
		return []
	var n: int = mini(goal - int(inv[kind]), int(AD_MAT[kind]))
	if n <= 0:
		return []
	var give := {kind: n}
	return [{"l": I18N.t("Reklam izle:") + " +" + _list(give), "f": watch_ad.bind(_give.bind(give), I18N.t("Kazandın:") + " " + _list(give), [{"l": "Sabri'ye dön", "f": _talk_arda}, {"l": "Kapat"}])}]


## Latif'in günlük hediyesi: gerçek takvimde günde üç kez
const GIFT_MAX := 3


func gift_left() -> int:
	return GIFT_MAX if gift_day != Time.get_date_string_from_system() else GIFT_MAX - gift_n


func gift_ready() -> bool:
	return gift_left() > 0


func gift_coin() -> int:
	return 40 + lvl * 5


func _take_gift(n: int) -> void:
	var today := Time.get_date_string_from_system()
	if gift_day != today:
		gift_day = today
		gift_n = 0
	gift_n += 1
	inv["coin"] += n
	inv["iksir"] += 1


func _add_coin(n: int) -> void:
	inv["coin"] += n


## Bütün statik çizimleri bir kez dokuya basar
func _bake() -> void:
	var pl := BK.plan()
	if pl.is_empty():
		BK.set_result(null)
		return
	var vp := SubViewport.new()
	vp.size = pl["size"]
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cv = BK.Canvas.new()
	cv.items = pl["items"]
	cv.sc = pl["sc"]
	vp.add_child(cv)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		BK.set_result(null)
		return
	img.generate_mipmaps()
	BK.set_result(ImageTexture.create_from_image(img))


func _build_layers() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	hud = HudS.new()
	hud.main = self
	layer.add_child(hud)
	var rl := CanvasLayer.new()
	rl.layer = 5
	add_child(rl)
	rain_node = Rain.new()
	rain_node.main = self
	rl.add_child(rain_node)
	var pl := CanvasLayer.new()
	pl.layer = 6
	add_child(pl)
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://post.gdshader")
	post_rect = ColorRect.new()
	post_rect.material = post_mat
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_rect.visible = false
	pl.add_child(post_rect)
	vign_mat = ShaderMaterial.new()
	vign_mat.shader = load("res://vignette.gdshader")
	vign_rect = ColorRect.new()
	vign_rect.material = vign_mat
	vign_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vign_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vign_rect.visible = false
	pl.add_child(vign_rect)


func _mat(path: String, amp: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("amp", amp)
	return m


func _build_scene() -> void:
	shader_mat = ShaderMaterial.new()
	shader_mat.shader = load("res://terrain.gdshader")
	sprite_mat = _mat("res://sprite.gdshader", 0.0)
	sway_mat = _mat("res://sprite.gdshader", 0.026)
	bush_mat = _mat("res://sprite.gdshader", 0.014)
	shadow_mat = _mat("res://shadow.gdshader", 0.0)
	shadow_sway_mat = _mat("res://shadow.gdshader", 0.026)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.55))
	light_tex = GradientTexture2D.new()
	light_tex.gradient = g
	light_tex.fill = GradientTexture2D.FILL_RADIAL
	light_tex.fill_from = Vector2(0.5, 0.5)
	light_tex.fill_to = Vector2(1.0, 0.5)
	light_tex.width = 128
	light_tex.height = 128

	live_mat = ShaderMaterial.new()
	live_mat.shader = load("res://zemin.gdshader")
	dry_mat = ShaderMaterial.new()
	dry_mat.shader = load("res://kuru.gdshader")
	dunya = Node2D.new()
	add_child(dunya)
	zemin = ZeminS.new()
	zemin.mat = shader_mat
	dunya.add_child(zemin)
	terrain_layer = Node2D.new()
	terrain_layer.z_index = -10
	dunya.add_child(terrain_layer)
	ground_fx = FxS.new()
	ground_fx.z_index = -5
	dunya.add_child(ground_fx)
	ysort = Node2D.new()
	ysort.y_sort_enabled = true
	ysort.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	dunya.add_child(ysort)
	fx = FxS.new()
	fx.z_index = 20
	dunya.add_child(fx)
	life = LifeS.new()
	life.main = self
	dunya.add_child(life)
	canvas_mod = CanvasModulate.new()
	dunya.add_child(canvas_mod)
	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	dunya.add_child(cam)
	cam.make_current()
	var gl := CanvasLayer.new()
	gl.layer = 1
	gl.follow_viewport_enabled = true
	dunya.add_child(gl)
	glow = LifeS.Glow.new()
	glow.life = life
	glow.tex = light_tex
	var am := CanvasItemMaterial.new()
	am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = am
	gl.add_child(glow)
	life.glow = glow

	# köy
	for i in world.houses.size():
		var h: Dictionary = world.houses[i]
		var v = _vprop("house", Vector2(h["X"], h["Y"] + h["Hp"]))
		v.idx = i
		_add_light(Vector2(h["X"] + h["Wp"] / 2.0, h["Y"] + h["wt"] + 24.0), 90.0, Color(1, 0.77, 0.43), 0.45, false)
		lights[lights.size() - 1]["win"] = true
		for wn in ART.house_wins(i):
			halos.append({"p": Vector2(h["X"] + wn.x + 12.0, h["Y"] + wn.y + 10.0), "r": 24.0, "c": Color(1, 0.7, 0.35, 0.35)})
	var ph: Dictionary = world.phouse
	phouse_node = _vprop("phouse", Vector2(ph["X"], ph["Y"] + ph["Hp"]))
	phouse_node.idx = house_lv
	_add_light(Vector2(ph["X"] + 48.0, ph["Y"] + 70.0), 90.0, Color(1, 0.77, 0.43), 0.42, false)
	lights[lights.size() - 1]["win"] = true
	for p in world.props:
		_vprop(p["k"], Vector2(p["x"], p["y"]))
		if p["k"] == "lamp":
			_add_light(Vector2(p["x"], p["y"] - 46.0), 115.0, Color(1, 0.8, 0.5), 0.5, false)
			halos.append({"p": Vector2(p["x"], p["y"] - 47.0), "r": 40.0, "c": Color(1, 0.78, 0.45, 0.38)})
	farm = FarmS.new()
	farm.main = self
	dunya.add_child(farm)
	farm.setup()
	fishing = FishS.new()
	fishing.main = self
	dunya.add_child(fishing)
	cave_node = CaveS.new()
	cave_node.position = world.cave
	ysort.add_child(cave_node)
	for sx in [-52.0, 52.0]:
		var tp: Vector2 = world.cave + Vector2(sx, -40.0)
		_add_light(tp + Vector2(0, 16), 120.0, Color(1, 0.65, 0.35), 0.75, true)
		halos.append({"p": tp, "r": 26.0, "c": Color(1, 0.6, 0.25, 0.6), "fire": true})
	_vprop("stall", Vector2(112, 52))
	_vprop("fire", WorldS.FIRE)
	_add_light(WorldS.FIRE + Vector2(0, -6), 210.0, Color(1, 0.62, 0.3), 0.62, true)
	halos.append({"p": WorldS.FIRE + Vector2(0, -10), "r": 78.0, "c": Color(1, 0.55, 0.2, 0.34), "fire": true})

	var arda = A.Npc.new()
	arda.id = "muhtar"
	arda.pal = CD.make_pal({"skin": "e9b98f", "hair": "eeeae2", "shirt": "6a4a9a", "pants": "4a3b5a", "boots": "3a2a1a", "beard": true})
	arda.position = world.npc_pos[0]
	ysort.add_child(arda)
	var tolga = A.Npc.new()
	tolga.id = "tuccar"
	tolga.pal = CD.make_pal({"skin": "d29c72", "hair": "3b2a1a", "shirt": "3f8f7c", "pants": "4a3b2a", "hat": "8a5a2e", "stache": true})
	tolga.position = world.npc_pos[1]
	ysort.add_child(tolga)
	npcs = [arda, tolga]

	player = A.Player.new()
	ysort.add_child(player)
	player_light = _add_light(Vector2.ZERO, 125.0, Color(1, 0.84, 0.63), 0.85, false)


func _vprop(kind: String, pos: Vector2):
	var v = VPropS.new()
	v.kind = kind
	v.position = pos
	v.mat_sprite = sprite_mat
	v.mat_shadow = shadow_mat
	ysort.add_child(v)
	village.append(v)
	return v


func _add_light(pos: Vector2, radius: float, col: Color, energy: float, is_fire: bool) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = light_tex
	l.texture_scale = radius / 64.0
	l.color = col
	l.energy = 0.0
	l.position = pos
	dunya.add_child(l)
	lights.append({"l": l, "e": energy, "fire": is_fire})
	return l


func _on_resize() -> void:
	hud.update_safe()
	var v := get_viewport_rect().size
	var z := clampf(minf(v.x, v.y) / 640.0, 1.0, 1.25)
	cam.zoom = Vector2(z, z)
	if zemin != null and live_mat != null and is_inside_tree():
		_apply_scale()


func to_screen(p: Vector2) -> Vector2:
	return dunya.get_viewport().get_canvas_transform() * p


# ============================================================ açılış
func start_play() -> void:
	state = "play"
	cam.position_smoothing_enabled = true
	cam.position = player.position + Vector2(0, -10)
	cam.reset_smoothing()
	if not has_save:
		get_tree().create_timer(0.8).timeout.connect(_talk_arda)
	elif news > 0:
		get_tree().create_timer(0.8).timeout.connect(_show_news)


## Eski kayıtla gelen oyuncuya bu sürümde değişenleri bir kez anlatır
func _show_news() -> void:
	if news == 0 or dialog != null or shop != null or in_dungeon:
		return
	var t := ""
	if news == 2:
		t = I18N.t("• Canavarlar güçlendi, yaban domuzu geldi.\n• Vurdukça yorulursun: çubuk bitince soluklan.\n• Malzemeler artık çantada. Latif'ten büyütebilirsin.\n• En fazla 6 kalp olur.") + "\n"
	news = 0
	t += I18N.t("• Muhtar Sabri'nin yeni ev görevi var.\n• Köye yeni yüzler geldi. Ömrüye'ye dikkat et, seni gözlüyor!\n• Oyun daha akıcı, telefon daha az ısınıyor.")
	if refund > 0:
		t += "\n\n" + I18N.t("Fazla kalplerin için %d altın geri verildi." % refund)
	open_dialog("Yenilikler", t, [{"l": "Tamam"}])
	dialog["wait"] = 5.0
	save_game()


func new_world() -> void:
	state = "loading"
	for p in [SAVE_PATH, SAVE_BAK, SAVE_TMP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	autostart = true
	get_tree().reload_current_scene()


func _exit_tree() -> void:
	for k in chunk_jobs:
		WorkerThreadPool.wait_for_task_completion(chunk_jobs[k]["id"])
	chunk_jobs.clear()
	if guide_task != -1:
		WorkerThreadPool.wait_for_task_completion(guide_task)
		guide_task = -1
	if map != null and map.task != -1:
		WorkerThreadPool.wait_for_task_completion(map.task)
		map.task = -1


# ============================================================ zaman, güneş ve ışık
func day_f() -> float:
	return fposmod(play_time / DAY, 1.0)


func day_num() -> int:
	return int(play_time / DAY) + 1


func sun_h() -> float:
	return sin(day_f() * TAU)


func darkness() -> float:
	if in_dungeon:
		return 0.8
	return clampf(-sun_h() * 1.5 + 0.15, 0.0, 1.0) * 0.8


func clock_text() -> String:
	var h := fposmod(day_f() * 24.0 + 6.0, 24.0)
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 6.0) * 10]


func ambient() -> Color:
	if in_dungeon:
		return Color(0.36, 0.33, 0.44) if gfx > 0 else Color(0.74, 0.72, 0.8)
	var s := sun_h()
	var day := Color(1, 1, 1)
	var gold := Color(1, 0.84, 0.66)
	var dusk := Color(0.745, 0.52, 0.66)
	var night := Color(0.2, 0.26, 0.5) if gfx > 0 else Color(0.42, 0.46, 0.66)
	var c := night
	if s > 0.35:
		c = day
	elif s > 0.08:
		c = gold.lerp(day, (s - 0.08) / 0.27)
	elif s > -0.12:
		c = dusk.lerp(gold, (s + 0.12) / 0.2)
	elif s > -0.42:
		c = night.lerp(dusk, (s + 0.42) / 0.3)
	return c.lerp(c * Color(0.7, 0.75, 0.86), rain)


func _update_sun() -> void:
	var f := day_f()
	var s := sun_h()
	var dayw := clampf(s * 3.0 + 0.2, 0.0, 1.0)
	var dir := Vector2(0.35, 0.6).normalized()
	var ln := 0.5
	if s > -0.05:
		dir = Vector2(lerpf(-1.0, 1.0, clampf(f / 0.5, 0.0, 1.0)), 0.55).normalized()
		ln = clampf(0.34 / maxf(s, 0.2), 0.3, 1.6)
	var st := (0.24 * dayw + 0.08 * (1.0 - dayw)) * (1.0 - rain * 0.7)
	for m in [shadow_mat, shadow_sway_mat]:
		m.set_shader_parameter("sv", dir * ln)
		m.set_shader_parameter("strength", st)
	shader_mat.set_shader_parameter("sun_dir", dir)
	shader_mat.set_shader_parameter("sun_h", maxf(s, 0.35) if s > -0.05 else 0.5)
	shader_mat.set_shader_parameter("day", dayw * (1.0 - rain * 0.6))
	live_mat.set_shader_parameter("day", dayw * (1.0 - rain * 0.6))
	dry_mat.set_shader_parameter("day", dayw * (1.0 - rain * 0.6))
	shader_mat.set_shader_parameter("cloud_off", Vector2(real_time * 0.004, real_time * 0.0025))
	shader_mat.set_shader_parameter("cloud_amt", 0.3 + rain * 0.7)
	shader_mat.set_shader_parameter("wet", wet)
	var sky := Color(0.55, 0.75, 0.95).lerp(Color(1.0, 0.7, 0.5), clampf(1.0 - s * 3.0, 0.0, 1.0) * dayw)
	shader_mat.set_shader_parameter("sky", Vector3(sky.r, sky.g, sky.b))
	var n := clampf(darkness() / 0.6, 0.0, 1.0)
	if post_rect.visible:
		post_mat.set_shader_parameter("night", n)
		var outd := 0.0 if in_dungeon else 1.0
		post_mat.set_shader_parameter("warm", clampf(1.0 - absf(s - 0.15) * 4.0, 0.0, 1.0) * (1.0 - rain) * outd)
		post_mat.set_shader_parameter("rays", clampf(1.0 - absf(s - 0.2) * 3.5, 0.0, 1.0) * (1.0 - rain) * outd)
		post_mat.set_shader_parameter("ray_dir", Vector2(-dir.x * 0.8, 0.6).normalized())
		post_mat.set_shader_parameter("rain", rain * outd)
	if vign_rect.visible:
		vign_mat.set_shader_parameter("night", n)


## Görünen zemin parçalarını boyatır. Saat birden atlayınca (uyku) hepsi yeniden boyanır.
func _update_zemin() -> void:
	if in_dungeon:
		return
	if absf(play_time - zemin_pt) > 4.0:
		zemin.all_dirty()
	zemin_pt = play_time
	var vs: Vector2 = get_viewport_rect().size / cam.zoom
	zemin.update(Rect2(cam.get_screen_center_position() - vs / 2.0, vs))


## Işığın sırası: yakın olan önce; ateş büyük olduğu için lambalardan önce gelir
func _light_d(d: Dictionary) -> float:
	return d["l"].position.distance_to(cam.position) - (260.0 if d["fire"] else 0.0)


func _update_lights() -> void:
	canvas_mod.color = ambient()
	_update_zemin()
	var n := clampf(darkness() / 0.6, 0.0, 1.0)
	# aynı anda en çok bu kadar ışık: en yakındakiler yanar, sınırdaki yavaşça söner.
	# Uzaktaki lamba ve pencereler parıltı halkasıyla yine ışıklı görünür.
	var cut := 800.0
	if not in_dungeon and n > 0.01:
		var lim: int = maxi(0, [0, 2, 6][gfx] - auto_lv)
		var ds: Array = []
		for d in lights:
			if d["l"] != player_light and not (gfx == 1 and d.get("win", false)):
				ds.append(_light_d(d))
		ds.sort()
		if ds.size() > lim:
			cut = minf(cut, ds[maxi(lim, 0)])
	var fl := sin(real_time * 13.0) * 0.08 + sin(real_time * 7.3) * 0.05
	for d in lights:
		var l: PointLight2D = d["l"]
		if d["fire"]:
			# gündüz dışarıdaki ateş ışıkları kapalı (görünmez ama telefonu yorar)
			l.energy = d["e"] * (0.25 + n) * (1.0 + fl) if (in_dungeon or n > 0.08) else 0.0
		else:
			l.energy = d["e"] * n
		l.visible = gfx > 0 and l.energy > 0.01 and (l == player_light or l.position.distance_squared_to(cam.position) < 640000.0)
		if gfx == 1 and d.get("win", false):
			l.visible = false
		if l != player_light and not in_dungeon and l.visible:
			l.energy *= clampf((cut - _light_d(d)) / 70.0, 0.0, 1.0)
			l.visible = l.energy > 0.01
	player_light.position = player.position + Vector2(0, -10)
	# köy meydanında zaten ışık çok: oyuncunun ışığı kısılır
	if not in_dungeon:
		var fd: float = player.position.distance_to(WorldS.FIRE)
		player_light.energy *= clampf((fd - 160.0) / 300.0, 0.4, 1.0)
	player_light.texture_scale = (210.0 if lantern else 125.0) / 64.0
	player.lantern = lantern
	for v in village:
		v.night = n


func _update_weather(dt: float) -> void:
	rain_t -= dt
	if rain_t <= 0.0:
		rain_target = 1.0 if randf() < 0.28 else 0.0
		rain_t = randf_range(60.0, 140.0) if rain_target > 0.0 else randf_range(120.0, 260.0)
	rain = move_toward(rain, rain_target, dt * 0.08)
	if rain > 0.5 and farm != null and not in_dungeon:
		farm.rain_water()
	wet = move_toward(wet, rain, dt * 0.05)
	if rain > 0.2 and not in_dungeon and randf() < dt * rain * 16.0:
		var p: Vector2 = player.position + Vector2(randf_range(-220, 220), randf_range(-300, 260))
		ground_fx.ring(p, randf_range(6.0, 10.0), Color(0.85, 0.92, 1.0), 0.45, 1.0)


# ============================================================ dünya akışı (arka planda)
func _update_chunks(all: bool, at = null) -> void:
	var vs := get_viewport_rect().size / cam.zoom
	var cp := cam.get_screen_center_position() if state != "loading" else cam.position
	if at != null:
		cp = at
	var c0 := Vector2i(floori((cp.x - vs.x / 2.0) / RCW), floori((cp.y - vs.y / 2.0) / RCW))
	var c1 := Vector2i(floori((cp.x + vs.x / 2.0) / RCW), floori((cp.y + vs.y / 2.0) / RCW))
	_pump_props()
	# biten işler
	var built := 0
	for k in chunk_jobs.keys():
		var j: Dictionary = chunk_jobs[k]
		if built < 1 and WorkerThreadPool.is_task_completed(j["id"]):
			WorkerThreadPool.wait_for_task_completion(j["id"])
			chunk_jobs.erase(k)
			if not chunks.has(k) and k.x >= c0.x - 2 and k.x <= c1.x + 2 and k.y >= c0.y - 2 and k.y <= c1.y + 2:
				_finish_chunk(k, j["img"], false)
				built += 1
	for cy in range(c0.y - 1, c1.y + 2):
		for cx in range(c0.x - 1, c1.x + 2):
			var k := Vector2i(cx, cy)
			var visible_now := cx >= c0.x and cx <= c1.x and cy >= c0.y and cy <= c1.y
			if chunks.has(k):
				if visible_now and not prop_q.is_empty():
					_rush_props(k)
				continue
			if visible_now or all:
				var img: Image = null
				if chunk_jobs.has(k):
					var j: Dictionary = chunk_jobs[k]
					WorkerThreadPool.wait_for_task_completion(j["id"])
					chunk_jobs.erase(k)
					img = j["img"]
				else:
					var job := {"c": k, "img": null}
					world.chunk_data(job)
					img = job["img"]
				_finish_chunk(k, img, true)
			elif not chunk_jobs.has(k) and chunk_jobs.size() < 4:
				var job := {"c": k, "img": null}
				job["id"] = WorkerThreadPool.add_task(Callable(world, "chunk_data").bind(job))
				chunk_jobs[k] = job
	for k in chunks.keys():
		if k.x < c0.x - 2 or k.x > c1.x + 2 or k.y < c0.y - 2 or k.y > c1.y + 2 or (chunks.size() > 40 and (k.x < c0.x - 1 or k.x > c1.x + 1 or k.y < c0.y - 1 or k.y > c1.y + 1)):
			_unload_chunk(k)


func _variant(o: int, tx: int, ty: int) -> int:
	var s: float = world.hash3(tx, ty, 11)
	match o:
		1:
			if world.biome(tx, ty) == 4:
				return 0 if s < 0.5 else (2 if s < 0.86 else 3)
			return 1 if s < 0.5 else (0 if s < 0.88 else 4)
		2:
			return 1 if world.tile_e(tx, ty) > 0.72 else 0
		3:
			return int(s * 3.0)
		7:
			return 0 if s < 0.5 else 1
	return 0


func _sprite_mat_for(kind: int) -> Material:
	if BK.tex() == null:
		return null
	if gfx > 0 and (kind == 1 or kind == 2 or kind == 8):
		return sway_mat
	if gfx > 0 and kind == 4:
		return bush_mat
	return sprite_mat


func _make_prop(kind: int, t: Vector2i, v: int):
	var p = PropS.new()
	if kind == 4:
		p.berries = world.has_berries(t.x, t.y)
	p.setup(kind, t, v)
	p.material = _sprite_mat_for(kind)
	p.shadow.material = shadow_sway_mat if (gfx > 0 and (kind == 1 or kind == 2 or kind == 8)) else shadow_mat
	ysort.add_child(p)
	return p


func _finish_chunk(k: Vector2i, img: Image, now: bool) -> void:
	var c = ChunkS.new()
	c.build(world, k, live_mat if img.get_meta("su", true) else dry_mat, img, [0.3, 0.45, 0.6][gfx], sprite_mat, zemin)
	terrain_layer.add_child(c)
	var plist: Array = []
	chunks[k] = {"node": c, "props": plist}
	if now:
		_chunk_props(k, plist, 0, 64)
	else:
		prop_q.append([k, plist, 0])      # henüz görünmüyor: karelere yayılır


## Parçanın [from, to) karolarındaki ağaç, kaya ve sandıkları kurar
func _chunk_props(k: Vector2i, plist: Array, from: int, to: int) -> void:
	for i in range(from, to):
		var tx := k.x * 8 + i % 8
		var ty := k.y * 8 + (i >> 3)
		var ro: int = world.raw_obj(tx, ty)
		if ro == 0 or ro == 5:
			continue
		var t := Vector2i(tx, ty)
		if world.removed.has(t):
			var ex: float = world.removed[t]
			if ex < play_time and Vector2(tx * 32 + 16, ty * 32 + 20).distance_to(player.position) > 90.0:
				world.removed.erase(t)
				world.obj_hp.erase(t)
			else:
				if ro == 1 or ro == 2 or ro == 8:
					plist.append(_make_prop(9, t, 0))
				continue
		var p = _make_prop(ro, t, _variant(ro, tx, ty))
		plist.append(p)
		prop_at[t] = p


func _pump_props() -> void:
	if prop_q.is_empty():
		return
	var q: Array = prop_q[0]
	var n := int(q[2])
	if chunks.has(q[0]) and is_same(chunks[q[0]]["props"], q[1]):
		_chunk_props(q[0], q[1], n, n + 8)
		q[2] = n + 8
		if n + 8 < 64:
			return
	prop_q.pop_front()


## Sıradaki parça beklenmeden görünür oldu: kalanını hemen kur
func _rush_props(k: Vector2i) -> void:
	for i in prop_q.size():
		var q: Array = prop_q[i]
		if q[0] == k:
			if is_same(chunks[k]["props"], q[1]):
				_chunk_props(k, q[1], int(q[2]), 64)
			prop_q.remove_at(i)
			return


func _unload_chunk(k: Vector2i) -> void:
	var rec: Dictionary = chunks[k]
	for p in rec["props"]:
		if is_instance_valid(p):
			if prop_at.get(p.tile) == p:
				prop_at.erase(p.tile)
			p.queue_free()
	zemin.drop(rec["node"].slot)
	rec["node"].queue_free()
	chunks.erase(k)


func _chunk_key(t: Vector2i) -> Vector2i:
	return Vector2i(floori(t.x / 8.0), floori(t.y / 8.0))


# ============================================================ girdi
func _input(event: InputEvent) -> void:
	if state == "loading":
		return
	if event is InputEventScreenTouch:
		hud.on_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		hud.on_drag(event.index, event.position)
	elif event is InputEventMouseButton and event.pressed and map_open:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			map_zoom = clampf(map_zoom * 1.15, 1.0, 8.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			map_zoom = clampf(map_zoom / 1.15, 1.0, 8.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event.physical_keycode)


func _key(k: int) -> void:
	if state == "title":
		if k == KEY_ENTER or k == KEY_SPACE:
			start_play()
		return
	if sleep_fx != null or trans != null:
		return
	if dialog != null:
		if dialog_wait() > 0.0:
			return
		var opts: Array = dialog["opts"]
		if k >= KEY_1 and k <= KEY_4 and k - KEY_1 < opts.size():
			choose(opts[k - KEY_1])
		elif (k == KEY_ENTER or k == KEY_E or k == KEY_ESCAPE) and opts.size() == 1:
			choose(opts[0])
		elif k == KEY_ESCAPE:
			dialog = null
		return
	if shop != null:
		if k == KEY_ESCAPE or k == KEY_E:
			close_shop()
		elif k >= KEY_1 and k < KEY_1 + (2 if shop.get("mode", "") == "bag" else 4):
			shop["tab"] = k - KEY_1
		return
	if map_open:
		if k == KEY_ESCAPE or k == KEY_M:
			map_open = false
		elif k == KEY_EQUAL or k == KEY_KP_ADD:
			map_zoom = clampf(map_zoom * 1.5, 1.0, 8.0)
		elif k == KEY_MINUS or k == KEY_KP_SUBTRACT:
			map_zoom = clampf(map_zoom / 1.5, 1.0, 8.0)
		return
	if k == KEY_ESCAPE or k == KEY_P:
		set_paused(not paused)
		return
	if paused:
		if k >= KEY_1 and k <= KEY_3:
			set_gfx(k - KEY_1)
		elif k == KEY_ENTER:
			set_paused(false)
		return
	if k == KEY_SPACE and fishing.active:
		fishing.tap()
		return
	if k == KEY_B or k == KEY_I:
		open_bag(false, 0)
		return
	if k == KEY_E:
		interact()
	elif k == KEY_Q:
		eat()
	elif k == KEY_M:
		open_map()


func open_dialog(title: String, text: String, opts: Array, npc_pal = null) -> void:
	dialog = {"title": title, "text": text, "opts": opts, "npc": npc_pal, "t0": real_time}
	_release_input()


func _release_input() -> void:
	attack_held = false
	hud.joy_id = -1
	hud.atk_id = -1


## Okunmadan kapanmaması gereken pencerede kalan süre (Yenilikler: 5 saniye)
func dialog_wait() -> float:
	if dialog == null or not dialog.has("wait"):
		return 0.0
	return maxf(0.0, float(dialog["wait"]) - (real_time - float(dialog["t0"])))


func choose(o: Dictionary) -> void:
	if o.get("disabled", false) or dialog_wait() > 0.0:
		return
	dialog = null
	if o.has("f"):
		var f: Callable = o["f"]
		f.call()


func haptic(ms: int) -> void:
	if vib_on:
		Input.vibrate_handheld(ms)


func toast(s: String) -> void:
	toast_text = s
	toast_t = 2.6


## Isınmayı azaltır: pil tasarrufunda ve hareketsiz ekranlarda saniyede 30 kare
func _frame_cap() -> void:
	# dükkân ve konuşma kartlarında düşürülmez: kart açılınca oyun takılıyor gibi görünüyordu
	# duraklatma ve haritada da açılırken ve dokunurken tam hız, dokunulmayınca 30
	var calm: bool = state == "title" or ((paused or map_open) and real_time - hud.touch_at > 1.5)
	var want := 30 if (battery or calm) else 60
	if Engine.max_fps != want:
		Engine.max_fps = want


func set_lang(l: String) -> void:
	lang = l
	I18N.set_lang(l)
	save_settings()


func set_battery(v: bool) -> void:
	battery = v
	save_settings()


## Android geri tuşu: açık olanı kapatır, oyundaysa duraklatır, açılış ekranında çıkar
func handle_back() -> void:
	if state == "title":
		if hud.title_confirm:
			hud.title_confirm = false
			return
		save_settings()
		get_tree().quit()
		return
	if state != "play" or sleep_fx != null or trans != null:
		return
	if paused:
		if hud.pause_page != "main":
			hud.pause_page = "about" if hud.pause_page == "lic" else "main"
		else:
			set_paused(false)
		return
	if map_open:
		map_open = false
		return
	if shop != null:
		close_shop()
		return
	if dialog != null:
		if dialog_wait() > 0.0:
			return
		var opts: Array = dialog["opts"]
		for o in opts:
			if not o.has("f"):
				dialog = null
				return
		return
	if fishing != null and fishing.active:
		fishing.cancel("Olta toplandı")
		return
	set_paused(true)


func open_privacy() -> void:
	OS.shell_open(PRIVACY_URL)


func open_map() -> void:
	if in_dungeon:
		toast("Mağarada büyük harita açılmaz")
		return
	if map == null or not map.ready:
		toast("Harita hazırlanıyor…")
		return
	map_open = true
	map_center = map.to_px(player.position)
	map.flush_fog()
	_release_input()
	haptic(8)


# ============================================================ ana döngü
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	last_dt = dt
	real_time += dt
	if state == "loading":
		return
	_frame_cap()
	_auto_quality()
	map.poll(world)
	if toast_t > 0.0:
		toast_t -= dt
	shake = maxf(0.0, shake - dt * 28.0)
	world.player_pos = player.position
	world.play_time = play_time
	if state == "title":
		var a := real_time * 0.07
		cam.position = Vector2(16, 70) + Vector2(cos(a) * 170.0, sin(a) * 110.0)
		_update_npcs()
		_update_chunks(false)
		_update_sun()
		_update_lights()
		fx.update(dt)
		ground_fx.update(dt)
		life.update(dt)
		koy.update(dt)
		if randf() < dt * 9.0:
			fx.ember(WorldS.FIRE + Vector2(randf_range(-5, 5), -10))
		return
	if paused:
		_camera()
		_update_lights()
		if save_t < 1.0:
			save_t -= dt
			if save_t <= 0.0:
				save_t = 12.0
				save_game()
		return
	fx.update(dt)
	ground_fx.update(dt)
	var dn := day_num()
	if dn != last_day:
		if last_day != -1 and farm != null:
			farm.new_day()
		last_day = dn
	if not in_dungeon:
		life.update(dt)
	if sleep_fx != null:
		_update_sleep(dt)
	elif trans != null:
		_update_trans(dt)
	elif dialog == null and shop == null and not map_open:
		if hit_stop > 0.0:
			hit_stop -= dt
		elif player.dying > 0.0:
			player.dying += dt
			if player.dying > 1.1:
				_death_dialog()
		else:
			_game_step(dt)
	if shop != null and shop["msg_t"] > 0.0:
		shop["msg_t"] -= dt
	_update_offer(dt)
	koy.update(dt)
	_update_npcs()
	_camera()
	if not in_dungeon:
		_update_chunks(false)
	_update_weather(dt)
	_update_sun()
	_update_lights()
	_update_guide(dt)
	if tips != null:
		tips.update(dt, dialog != null or shop != null or map_open or sleep_fx != null or trans != null)
	explore_t -= dt
	if explore_t <= 0.0 and not in_dungeon:
		explore_t = 0.25
		map.explore(player.position)
		if not map_open:
			fog_t -= 0.25
			if fog_t <= 0.0:
				fog_t = 3.0
				map.flush_fog()
	if map_open:
		map.flush_fog()
	save_t -= dt
	if save_t <= 0.0:
		save_t = 12.0
		save_game()


func _update_npcs() -> void:
	for n in npcs:
		var dv: Vector2 = player.position - n.position
		var near := dv.length() < 120.0 and dialog == null and state == "play"
		n.face = dv.angle() if state == "play" else PI / 2.0
		if n.id == "muhtar":
			n.wave = near
			n.badge = 0 if all_done() else (2 if quest_ready() else 1)
		else:
			n.wave = near and fmod(real_time, 3.5) < 1.2
			n.arm_a = -99.0 if near else PI / 2.0 - 0.9 + sin(real_time * 3.0) * 0.4


func _camera() -> void:
	cam.position = player.position + Vector2(0, -10)
	if shake > 0.0:
		cam.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	else:
		cam.offset = Vector2.ZERO


func _game_step(dt: float) -> void:
	play_time += dt
	rest_t = maxf(0.0, rest_t - dt)
	var p = player
	# hareket
	var mv := hud.joy_vec() as Vector2
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): mv.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): mv.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): mv.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): mv.y += 1.0
	mv = mv.limit_length(1.0)
	pow_t = maxf(0.0, pow_t - dt)
	if fishing.active:
		if mv.length() > 0.25 and fishing.total > 0.35:
			fishing.cancel("Olta toplandı")
		else:
			fishing.update(dt)
		mv = Vector2.ZERO
	var l := mv.length()
	p.moving = l > 0.1
	var tpos := Vector2i(floori(p.position.x / TILE), floori(p.position.y / TILE))
	var b := 3
	var in_water := false
	if in_dungeon:
		p.sub = false
	else:
		b = world.biome(tpos.x, tpos.y)
		in_water = world.elev(p.position.x / TILE, p.position.y / TILE) < WorldS.E_SHAL
		p.sub = in_water and not boat_owned
	p.boat = in_water and boat_owned and not in_dungeon
	var sp := 135.0 * (0.55 if p.sub else float(WorldS.BSPEED[b]))
	if p.boat:
		sp = 150.0
	sp *= 1.0 + up["spd"] * 0.08 + (0.2 if rest_t > 0.0 else 0.0)
	if tired > 0.0:
		sp *= 0.8
	if p.moving and p.atk <= 0.0:
		p.dir = mv.angle()
	var before: Vector2 = p.position
	if esc_on and not in_dungeon:
		p.position = p.position.move_toward(safe_p, 135.0 * dt)
		if p.position.distance_to(safe_p) < 0.5:
			esc_on = false
	else:
		_move_body(p, mv * sp * dt + kb * dt, 10.0)
	kb *= pow(0.0005, dt)
	# gerçekten yer değiştirmediyse yürüme animasyonu ve ayak sesi durur
	var moved: bool = p.position.distance_to(before) > l * sp * dt * 0.2
	_keep_safe(mv, l, moved, dt)
	p.moving = p.moving and moved
	if p.moving:
		p.walk += dt * 11.0 * l
	if l > 0.5 and not moved and not in_dungeon:
		push_t += dt
		if push_t > 0.6 and real_time > push_msg_t:
			push_msg_t = real_time + 5.0
			var ahead: Vector2 = p.position + mv.normalized() * 18.0
			if world.out_of_world(ahead.x, ahead.y):
				toast("Dünyanın sonu: ötesi uçsuz bucaksız okyanus")
			else:
				var ea: float = world.elev(ahead.x / TILE, ahead.y / TILE)
				if ea < WorldS.E_DEEP and not boat_owned:
					toast("Derin su · Latif'ten kayık alırsan geçebilirsin")
				elif ea > WorldS.E_MOUNT:
					toast("Sarp dağ · buradan tırmanılmaz")
	else:
		push_t = 0.0
	var st := int(p.walk / PI)
	if st != step_i:
		step_i = st
		if p.moving:
			if in_dungeon:
				fx.dust(p.position, Color(0.5, 0.48, 0.54, 0.45), 1)
				snd.step("tas")
			elif p.boat:
				ground_fx.ring(p.position - Vector2(cos(p.dir), sin(p.dir) * 0.6) * 20.0, 16.0, Color.WHITE, 0.7, 1.4)
				snd.play("adim_su", null, -12.0, 0.15)
			elif p.sub:
				ground_fx.ring(p.position + Vector2(0, -3), 14.0, Color.WHITE, 0.6, 1.4)
				snd.step("su")
			elif b == 2 or b == 5 or world.is_dirt_tile(tpos.x, tpos.y):
				fx.dust(p.position, Color(0.82, 0.75, 0.55, 0.7), 2)
				snd.step("kum")
			elif b == 8:
				fx.dust(p.position, Color(0.95, 0.97, 1.0, 0.8), 2)
				snd.step("kar")
			else:
				snd.step("cimen")
	# bölge bildirimi
	var in_village: bool = p.position.length() < WorldS.VILLAGE_R * TILE
	var zone := 100 if in_village else b
	if not in_dungeon:
		if zone != last_zone:
			if last_zone != -1:
				toast("Köy" if in_village else WorldS.BNAME[b])
			last_zone = zone
		if cq_kind() == "far":
			qc = maxf(qc, p.position.length() / TILE)
		elif cq_kind() == "go" and qc < 1.0:
			var gp: Vector2 = bounty_target()
			if p.position.distance_to(gp) < 70.0:
				qc = 1.0
				snd.play("gorev", null, -4.0, 0.0)
				hud.show_banner("HEDEFE ULAŞTIN", "Muhtar Sabri'ye dön")
	_shore_check(dt, b, in_water)
	ach_t -= dt
	if ach_t <= 0.0:
		ach_t = 1.0
		_ach_tick()
	# saldırı
	atk_cd -= dt
	p.atk = maxf(0.0, p.atk - dt)
	p.inv_t = maxf(0.0, p.inv_t - dt)
	p.kx = kb.x
	_update_stamina(dt)
	if (attack_held or Input.is_physical_key_pressed(KEY_SPACE)) and atk_cd <= 0.0 and tired <= 0.0 and not fishing.active:
		_start_attack()
	if hit_t > 0.0:
		hit_t -= dt
		if hit_t <= 0.0:
			_resolve_attack()
	# düşmanlar
	if not in_dungeon:
		spawn_t -= dt
		if spawn_t <= 0.0:
			spawn_t = 1.3
			_try_spawn()
	_update_enemies(dt, in_village)
	_update_items(dt)
	if in_dungeon and dungeon != null:
		dungeon.update(dt)
	# ateş ve bacalar
	if randf() < dt * 9.0 and p.position.distance_to(WorldS.FIRE) < 500.0:
		fx.ember(WorldS.FIRE + Vector2(randf_range(-5, 5), -10))
	if randf() < dt * 1.2 and p.position.length() < 700.0:
		var h: Dictionary = world.houses[randi() % world.houses.size()]
		fx.smoke(Vector2(h["X"] + h["Wp"] - 29.0, h["Y"] - 58.0))
	# böğürtlenler
	regrow_t -= dt
	if regrow_t <= 0.0:
		regrow_t = 1.0
		for r in bush_regrow.duplicate():
			if r["t"] <= play_time:
				if is_instance_valid(r["p"]):
					r["p"].set_berries(true)
				bush_regrow.erase(r)


func _blocked(x: float, y: float, r: float, boat: bool = false) -> bool:
	if in_dungeon and dungeon != null:
		return dungeon.blocked(x, y, r)
	return world.blocked(x, y, r, boat)


func _move_body(n: Node2D, d: Vector2, r: float) -> void:
	var steps := maxi(1, ceili(maxf(absf(d.x), absf(d.y)) / 6.0))
	var s := d / steps
	var bo: bool = n == player and boat_owned and not in_dungeon
	# Kurtarma: gövde zaten bir engelin içine taşmışsa (girintili kıyı, yeniden büyüyen ağaç,
	# kapanan kapı) normal çarpışma her yönü kapatır. O zaman içinden çıkmasına izin ver.
	if n == player and _blocked(n.position.x, n.position.y, r, bo):
		if in_dungeon:
			n.position += d
			return
		var s0: int = world.block_score(n.position.x, n.position.y, r, bo)
		for i in steps:
			var np: Vector2 = n.position + s
			if s0 == 0:
				n.position = np
				continue
			var s1: int = world.block_score(np.x, np.y, r, bo)
			if s1 < s0 or (s1 == s0 and s0 < 17):
				n.position = np
				s0 = s1
		return
	for i in steps:
		var ok := false
		if not _blocked(n.position.x + s.x, n.position.y, r, bo):
			n.position.x += s.x
			ok = absf(s.x) > 0.02
		if not _blocked(n.position.x, n.position.y + s.y, r, bo):
			n.position.y += s.y
			ok = ok or absf(s.y) > 0.02
		if not ok and n == player and not in_dungeon and s.length_squared() > 0.0001:
			_slide(n, s, r, bo)


## İki eksen de kapalıysa çapraz ve eğik yönleri dener; oyuncu eğri kayalıkların kenarından kayar
const SLIDE_A := [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2]


func _slide(n: Node2D, s: Vector2, r: float, bo: bool) -> void:
	for h in 2:
		for i in SLIDE_A.size():
			var a: float = SLIDE_A[i]
			var u: Vector2 = s.rotated(a) * cos(a) * (0.35 if h == 1 else 1.0)
			if not _blocked(n.position.x + u.x, n.position.y + u.y, r, bo):
				n.position += u
				return


## Son çare: oyuncu dar bir yarığa sıkışıp geri çıkamazsa en son rahat durduğu noktaya kayar.
## Yalnızca o noktaya doğru yürümek isterken çalışır; dağa doğru iterken bir şey yapmaz.
func _keep_safe(mv: Vector2, l: float, moved: bool, dt: float) -> void:
	if in_dungeon:
		safe_p = Vector2.INF
		esc_on = false
		stuck_t = 0.0
		return
	if esc_on:
		stuck_t = 0.0
		return
	var pos: Vector2 = player.position
	if moved:
		stuck_t = 0.0
		crumb_t -= dt
		if crumb_t <= 0.0 and not _blocked(pos.x, pos.y, 11.5, boat_owned):
			crumb_t = 0.1
			safe_p = pos
	elif l > 0.5:
		stuck_t += dt
		if stuck_t > 0.25 and safe_p.is_finite():
			var g: Vector2 = safe_p - pos
			if g.length() > 0.5 and g.length() < 96.0 and g.dot(mv) > 0.0:
				esc_on = true
	else:
		stuck_t = 0.0


## Su kenarına gelince neyin eksik olduğunu söyle
func _shore_check(dt: float, b: int, in_water: bool) -> void:
	shore_t -= dt
	if shore_t > 0.0:
		return
	shore_t = 0.4
	at_shore = not in_dungeon and (in_water or (b <= 3 and fishing.water_target() != Vector2.INF))
	if not at_shore:
		shore_on = false
		return
	if boat_owned or shore_on or toast_t > 0.0 or real_time < shore_msg_t:
		return
	shore_on = true
	shore_msg_t = real_time + 60.0
	toast(_shore_text())


func _shore_text() -> String:
	return "Kayığın ve oltan yok · Latif'in dükkânında var" if rod == 0 else "Kayığın yok · Latif'ten alabilirsin"


# ============================================================ düşmanlar
func _make_enemy(type: String, pos: Vector2):
	var T: Dictionary = ETYPES[type]
	var e = A.Enemy.new()
	e.type = type
	e.hp = enemy_hp(type)
	e.max_hp = e.hp
	e.r = T["r"]
	e.sp = T["sp"]
	e.atk = enemy_atk(type)
	e.cd = randf_range(0.8, 2.0)
	e.side = 1.0 if randf() < 0.5 else -1.0
	e.sight = T["sight"]
	e.t = randf() * 10.0
	e.position = pos
	ysort.add_child(e)
	enemies.append(e)
	return e


## Silahın vuruş gücü. Yavaş silahın sayısı büyük ama vuruşu seyrek: karşılaştırma için düzeltilir.
func _ref_dmg() -> float:
	var wp := _weapon()
	return maxf(1.0, float(dmg_val()) - (2.0 if pow_t > 0.0 else 0.0) - float(wp["dmg"]) * (1.0 - minf(1.0, 0.36 / float(wp["cd"]))))


## Düşmanın canı "kaç vuruşta ölür" diye hesaplanır. En iyi silah ve güçle ETYPES'taki "hits" kadar,
## zayıf silahla bunun en çok 1,6 katı. İlk seviyelerde daha az.
func enemy_hp(type: String, mul: float = 1.0) -> int:
	var T: Dictionary = ETYPES[type]
	var dv := _ref_dmg()
	var best := 6.0 + 8.0 + 3.0 + floorf((lvl - 1) / 2.0)
	var gear := clampf(dv / best, 0.0, 1.0)
	var soft := lerpf(0.62, 1.0, clampf((lvl - 1) / 5.0, 0.0, 1.0))
	var hits: float = float(T["hits"]) * (1.0 + 0.6 * (1.0 - gear)) * soft * mul
	return maxi(int(T["hp"]) if lvl < 3 and type != "boss" else 2, ceili(hits * dv))


## Düşmanın vuruşu seviyeyle yavaş artar (6 kalbe göre)
func enemy_atk(type: String) -> int:
	return int(ETYPES[type]["atk"]) + (1 if lvl >= 18 else 0) + (1 if lvl >= 40 else 0)


## Seçkin düşman: 2,2 kat can, daha iri, altın parıltılı, 3 kat ödül
func make_elite(e) -> void:
	e.elite = true
	e.hp = roundi(e.hp * 2.2)
	e.max_hp = e.hp
	e.coin_mul *= 3.0
	e.atk += 1


func _try_spawn() -> void:
	var night := darkness() > 0.35
	if enemies.size() >= (18 if night else 11):
		return
	var a := randf() * TAU
	var pos: Vector2 = player.position + Vector2(cos(a), sin(a)) * randf_range(380.0, 620.0)
	if pos.length() < (WorldS.VILLAGE_R + 3.0) * TILE:
		return
	var b: int = world.biome(floori(pos.x / TILE), floori(pos.y / TILE))
	if b <= 1 or b >= 7 or world.blocked(pos.x, pos.y, 14.0):
		return
	var type := "slime"
	if night and randf() < 0.55:
		type = "shadow"
	elif b == 6 and randf() < 0.65:
		type = "golem"
	elif (b == 3 or b == 4) and (lvl >= 3 or qi >= 5) and randf() < (0.4 if b == 4 else 0.22):
		type = "boar"
	var e = _make_enemy(type, pos)
	# uzak diyarlar biraz daha çetin, ödülü daha büyük
	var far := maxf(0.0, pos.length() / TILE - 25.0) / 80.0
	e.hp = roundi(e.hp * (1.0 + minf(0.35, far * 0.25)))
	e.coin_mul = (1.0 + far) * (1.0 + (lvl - 1) * 0.12)
	if lvl >= 4 and randf() < minf(0.3, 0.06 + lvl * 0.005):
		make_elite(e)
	e.max_hp = e.hp
	if type == "golem":
		fx.dust(pos, Color(0.63, 0.59, 0.51, 0.7), 6)


func _update_enemies(dt: float, in_village: bool) -> void:
	var dark := darkness()
	var dead: Array = []
	for e in enemies:
		if e.dying >= 0.0:
			e.dying += dt
			if e.dying > (2.2 if e.type == "boss" else 0.4):
				dead.append(e)
			continue
		e.spawn = minf(1.0, e.spawn + dt * 2.2)
		e.t += dt
		e.flash -= dt
		e.kb_n -= dt
		e.target = player.position
		if e.type == "boss":
			if dungeon != null:
				dungeon.boss_ai(e, dt)
			continue
		var dv: Vector2 = player.position - e.position
		var d := maxf(dv.length(), 0.001)
		if d > 1000.0 and not e.dung:
			dead.append(e)
			continue
		if e.type == "shadow" and dark < 0.2:
			e.fade -= dt * 0.8
			e.modulate.a = e.fade
			if e.fade <= 0.0:
				fx.burst(e.position, Color("8f52ff"), 8)
				dead.append(e)
				continue
		var dir := Vector2.ZERO
		if e.st != "" and in_village:
			e.st = ""
		if d < e.sight and not in_village:
			dir = dv / d
			if e.type == "bat":
				dir = dir.rotated(sin(e.t * 4.0 + e.wa * 3.0) * 0.85)
			elif e.type == "shadow" and d > 60.0:
				dir = dir.rotated(e.side * 0.75)   # yandan dolanır
			if _enemy_act(e, dt, dv, d):
				continue
			if e.cd <= 0.0 and d < float(MOVES[e.type]["min"]):
				dir = -dv / d      # hız almak için geri çekilir
		else:
			e.wt -= dt
			if e.wt <= 0.0:
				e.wa = randf() * TAU
				e.wt = randf_range(1.0, 3.0)
				e.idle = randf() < 0.4
			if not e.idle:
				dir = Vector2(cos(e.wa), sin(e.wa)) * 0.45
		var spd: float = e.sp
		if e.type == "slime":
			var ph := sin(e.t * 7.0)
			spd *= 1.5 if ph > 0.0 else 0.1
			if e.last_ph > 0.0 and ph <= 0.0 and d < 500.0:
				if e.sub:
					ground_fx.ring(e.position + Vector2(0, -2), 16.0, Color.WHITE, 0.5, 1.2)
				else:
					fx.dust(e.position, Color(0.47, 0.78, 0.43, 0.45), 2)
			e.last_ph = ph
		var step: Vector2 = (dir * spd + e.vel) * dt
		if e.type == "shadow" and not in_dungeon:
			e.position += step
		else:
			_move_body(e, step, e.r * 0.8)
		e.sub = e.type == "slime" and not in_dungeon and world.elev(e.position.x / TILE, e.position.y / TILE) < WorldS.E_SHAL
		e.vel *= pow(0.003, dt)
		var lim: float = (WorldS.VILLAGE_R + 1.0) * TILE
		if e.position.length() < lim:
			e.position = e.position.normalized() * lim
		if e.position.distance_to(player.position) < e.r + 10.0 and e.fade > 0.5 and e.spawn > 0.7:
			hurt_player(e.atk, e.position)
	for e in dead:
		enemies.erase(e)
		e.queue_free()


## Canavarların özel saldırıları: önce işaret verir (wind), sonra saldırır (go), sonra dinlenir (rest).
## Bu kare burada hareket ettirildiyse true döner.
const MOVES := {
	"slime": {"min": 34.0, "max": 150.0, "wind": 0.45, "go": 0.36, "rest": 0.35, "cd": 2.6},
	"shadow": {"min": 40.0, "max": 190.0, "wind": 0.38, "go": 0.30, "rest": 0.6, "cd": 2.4},
	"bat": {"min": 40.0, "max": 170.0, "wind": 0.32, "go": 0.36, "rest": 0.5, "cd": 2.0},
	"boar": {"min": 60.0, "max": 250.0, "wind": 0.7, "go": 0.85, "rest": 0.6, "cd": 2.8},
	"golem": {"min": 0.0, "max": 82.0, "wind": 0.9, "go": 0.12, "rest": 0.8, "cd": 2.6},
}


func _enemy_act(e, dt: float, dv: Vector2, d: float) -> bool:
	var A_: Dictionary = MOVES[e.type]
	if e.st == "":
		e.cd -= dt
		# çok yakınsa önce biraz geri çekilir; çekilemezse olduğu yerden saldırır
		if e.cd > 0.0 or (d < A_["min"] and e.cd > -1.2) or d > A_["max"] or e.spawn < 1.0 or player.dying > 0.0:
			return false
		e.st = "wind"
		e.st_t = A_["wind"]
		e.st_d = e.st_t
		e.aim = dv / d
		if e.type == "boar":
			snd.play("domuz", e.position, 0.0, 0.08)
		elif e.type == "golem":
			snd.play("golem_hazir", e.position, 0.0, 0.06)
	e.st_t -= dt
	var mv := Vector2.ZERO
	match e.st:
		"wind":
			if e.st_t > 0.18:
				e.aim = dv / d   # son anda yön kilitlenir: kaçılabilir
			if e.type == "boar" and randf() < dt * 14.0:
				fx.dust(e.position - e.aim * 12.0, Color(0.72, 0.62, 0.45, 0.8), 1)
			if e.st_t <= 0.0:
				e.st = "go"
				e.st_t = A_["go"]
				e.st_d = e.st_t
				match e.type:
					"slime": e.go = clampf(d + 14.0, 60.0, 155.0) / e.st_d
					"shadow": e.go = 430.0
					"bat": e.go = 380.0
					"boar":
						e.go = 335.0
						snd.play("kosu", e.position, 0.0, 0.08)
					"golem":
						e.go = 0.0
				if e.type == "shadow" or e.type == "slime":
					snd.play("atil", e.position, -3.0, 0.12)
		"go":
			mv = e.aim * e.go
			if e.type == "boar" and randf() < dt * 30.0:
				fx.dust(e.position, Color(0.78, 0.7, 0.52, 0.7), 1)
			if e.st_t <= 0.0:
				if e.type == "golem":
					_golem_slam(e)
				_enemy_rest(e, A_["rest"])
		"rest", "stun":
			if e.st_t <= 0.0:
				e.st = ""
				e.cd = A_["cd"] * randf_range(0.8, 1.35) * (0.75 if e.elite else 1.0)
				e.side = -e.side
	e.vel *= pow(0.003, dt)
	var step: Vector2 = (mv + e.vel) * dt
	var was: Vector2 = e.position
	if e.type == "shadow" and not in_dungeon:
		e.position += step
	else:
		_move_body(e, step, e.r * 0.8)
	if e.type == "boar" and e.st == "go" and was.distance_to(e.position) < step.length() * 0.35:
		# ağaca ya da duvara tosladı: sersemler, bu sırada daha çok hasar alır
		e.st = "stun"
		e.st_t = 1.6
		e.st_d = 1.6
		snd.play("tas_dusus", e.position, -4.0, 0.1)
		fx.sparks(e.position + e.aim * 14.0 + Vector2(0, -10), 8)
		shake = maxf(shake, 3.0)
	var lim: float = (WorldS.VILLAGE_R + 1.0) * TILE
	if e.position.length() < lim and not in_dungeon:
		e.position = e.position.normalized() * lim
	if e.type != "golem" and e.st != "stun" and e.position.distance_to(player.position) < e.r + 11.0 and e.fade > 0.5:
		var strong: int = 1 if e.type == "boar" and e.st == "go" else 0
		hurt_player(e.atk + strong, e.position)
	return true


func _enemy_rest(e, t: float) -> void:
	e.st = "rest"
	e.st_t = t
	e.st_d = t


const SLAM_R := 74.0


func _golem_slam(e) -> void:
	var p: Vector2 = e.position + Vector2(0, -2)
	snd.play("boss_vurus", p, -5.0, 0.1)
	ground_fx.ring(p, SLAM_R, Color(1, 0.8, 0.55), 0.45, 4.0)
	shake = maxf(shake, 6.0)
	for i in 8:
		var a := TAU * i / 8.0
		fx.dust(p + Vector2(cos(a), sin(a) * 0.6) * SLAM_R * 0.6, Color(0.63, 0.59, 0.51, 0.8), 1)
	var pd: Vector2 = (player.position - p) * Vector2(1.0, 1.42)   # yerdeki çember basık
	if pd.length() < SLAM_R:
		hurt_player(e.atk + 1, p)


func _nearest_enemy(rng: float):
	var best = null
	var bd := rng
	for e in enemies:
		if e.dying >= 0.0:
			continue
		var d: float = e.position.distance_to(player.position) - e.r
		if d < bd:
			bd = d
			best = e
	return best


func _nearest_harvest(rng: float) -> Dictionary:
	if in_dungeon:
		if dungeon == null:
			return {}
		return dungeon.nearest_pot(player.position, rng + 6.0)
	var best := {}
	var bd := rng
	var pt := Vector2i(floori(player.position.x / TILE), floori(player.position.y / TILE))
	for ty in range(pt.y - 2, pt.y + 3):
		for tx in range(pt.x - 2, pt.x + 3):
			var o: int = world.obj(tx, ty)
			if WorldS.OBJHP[o] == 0:
				continue
			var c := Vector2(tx * TILE + 16, ty * TILE + 20)
			var d: float = c.distance_to(player.position) - WorldS.OBJR[o]
			if d < bd:
				bd = d
				best = {"t": Vector2i(tx, ty), "o": o, "p": c}
	return best


func _weapon() -> Dictionary:
	return CD.WEAPONS[weapon_i]


func dmg_val() -> int:
	return int(_weapon()["dmg"]) + bonus + int(up["pow"]) + (2 if pow_t > 0.0 else 0) + floori((lvl - 1) / 2.0)


func _start_attack() -> void:
	var wp := _weapon()
	var p = player
	snd.play("savur", null, -2.0, 0.1)
	atk_cd = wp["cd"]
	sta_wait = 0.38
	p.wp = wp
	p.atk_dur = 0.32 if wp["type"] == "axe" else (0.22 if wp["type"] == "spear" else 0.25)
	p.atk = p.atk_dur
	hit_t = p.atk_dur * 0.38
	var en = _nearest_enemy(46.0 + wp["range"])
	var hv := {} if en != null else _nearest_harvest(34.0)
	sta -= STA_WORK if en == null else STA_FIGHT * (1.25 if wp["type"] == "axe" else 1.0)
	if sta <= 0.0:
		_get_tired()
	if not p.moving or hud.joy_id != -1:
		if en != null:
			p.dir = (en.position - p.position).angle()
		elif not hv.is_empty():
			p.dir = (hv["p"] - p.position).angle()


## Güç çubuğu bitti: karakter bırakır, soluklanana kadar vuramaz (düğmeye yeniden basmak gerekir)
func _get_tired() -> void:
	sta = 0.0
	tired = TIRED_T
	attack_held = false
	hud.atk_id = -1
	snd.play("yoruldu", null, 0.0, 0.04)
	fx.text(player.position + Vector2(0, -46), "Yoruldun!", Color("ffd25e"), true)
	haptic(35)


func _update_stamina(dt: float) -> void:
	player.tired = tired > 0.0
	if tired > 0.0:
		tired -= dt
		sta = lerpf(60.0, 0.0, clampf(tired / TIRED_T, 0.0, 1.0))
		return
	sta_wait -= dt
	if sta_wait <= 0.0:
		sta = minf(100.0, sta + 48.0 * dt)


func _resolve_attack() -> void:
	var wp := _weapon()
	var p = player
	var rng: float = wp["range"]
	var extra := maxf(0.0, rng - 24.0)
	var f: Vector2 = p.position + Vector2(cos(p.dir), sin(p.dir)) * rng
	var hit := false
	for e in enemies:
		if e.dying >= 0.0 or e.spawn < 0.5:
			continue
		var near: bool = e.position.distance_to(f) < e.r + 24.0
		if wp["type"] == "spear":
			near = near or WorldS.seg_dist(e.position.x, e.position.y, p.position.x, p.position.y, f.x, f.y) < e.r + 8.0
		if near:
			damage_enemy(e, dmg_val(), p.dir)
			hit = true
	if weapon_i == 5 and hit:
		fx.burst(f, Color("ff8a3a"), 8, 120.0)
	if not hit and in_dungeon:
		if dungeon != null:
			dungeon.hit_pots(f, extra)
		return
	if not hit:
		var hv := _nearest_harvest(34.0 + extra)
		if not hv.is_empty() and hv["p"].distance_to(f) < 36.0 + WorldS.OBJR[hv["o"]] + extra:
			_hit_object(hv["t"], hv["o"])


func damage_enemy(e, d: int, ang: float) -> void:
	if e.dying >= 0.0:
		return
	if e.st == "stun":
		d = ceili(d * 1.5)
	e.hp -= d
	e.flash = 0.14
	snd.play("vurus_tas" if e.type == "golem" or e.type == "boss" else "vurus", e.position, 0.0, 0.1)
	# geri itme: golem kıpırdamaz; arka arkaya vuruşta azalır, canavar uzakta tutulamaz
	var k: float = {"boss": 0.0, "golem": 0.0, "boar": 70.0, "slime": 200.0, "shadow": 170.0, "bat": 230.0}[e.type]
	if e.st == "go":
		k = 0.0
	if e.kb_n > 0.0:
		k *= 0.35
	e.kb_n = 0.9
	e.vel += Vector2(cos(ang), sin(ang)) * k
	var col := Color("7fe07a") if e.type == "slime" else (Color("b07cff") if e.type == "shadow" else Color("b9bbc0"))
	if e.type == "bat":
		col = Color("a58bc4")
	elif e.type == "boar":
		col = Color("a8754a")
	if e.type == "boss" and e.mode == "sleep" and dungeon != null:
		dungeon.wake_boss()
	fx.burst(e.position + Vector2(0, -8), col, 6)
	fx.sparks(e.position + Vector2(-cos(ang) * e.r * 0.5, -10), 6)
	fx.text(e.position + Vector2(0, -e.r - 22), "-" + str(d), Color.WHITE, true)
	shake = maxf(shake, 3.0)
	hit_stop = 0.045
	haptic(12)
	if e.hp <= 0:
		_kill_enemy(e)


func _kill_enemy(e) -> void:
	e.dying = 0.0
	if e.type == "boss":
		if dungeon != null:
			dungeon.boss_down(e)
		return
	var sn := "olum_golem"
	match e.type:
		"slime": sn = "olum_balcik"
		"shadow": sn = "olum_golge"
		"bat": sn = "yarasa"
		"boar": sn = "olum_domuz"
	snd.play(sn, e.position, 0.0, 0.06)
	var T: Dictionary = ETYPES[e.type]
	var col := Color("5ccf57") if e.type == "slime" else (Color("8f52ff") if e.type == "shadow" else Color("9a9ca1"))
	if e.type == "bat":
		col = Color("6a4a90")
	elif e.type == "boar":
		col = Color("7a4f30")
	fx.burst(e.position + Vector2(0, -8), col, 20, 150.0)
	ground_fx.ring(e.position + Vector2(0, -6), 40.0, Color(0.7, 0.47, 1.0) if e.type == "shadow" else Color.WHITE, 0.45, 3.0)
	hit_stop = 0.08
	haptic(25)
	var ck := cq_kind()
	if ck == e.type or (ck == "elite" and e.elite):
		qc += 1.0
	stats["kills"] += 1
	if e.elite:
		stats["elites"] += 1
	var exv := {"slime": 4, "shadow": 7, "golem": 14, "bat": 5, "boar": 9}
	var gx: float = float(exv.get(e.type, 4)) * (3.0 if e.elite else 1.0)
	if in_dungeon:
		gx *= 1.0 + (int(dg["depth"]) - 1) * 0.25
	add_xp(roundi(gx))
	var c := roundi(randf_range(T["c0"], T["c1"] + 0.99) * e.coin_mul)
	for i in c:
		_drop("coin", e.position, 1)
	if e.type == "slime" and randf() < 0.7:
		_drop("gel", e.position, 1)
	if e.type == "golem":
		for i in 3:
			_drop("stone", e.position, 1)
	if randf() < (0.22 if e.type == "boar" or e.type == "golem" else 0.08):
		_drop("heart", e.position, 1)


func hurt_player(d: int, from: Vector2) -> void:
	var p = player
	if p.inv_t > 0.0 or p.dying > 0.0:
		return
	hp -= d
	if fishing != null and fishing.active:
		fishing.cancel("Olta elinden kaydı!")
	p.inv_t = 1.0
	snd.play("hasar", null, 0.0, 0.06)
	shake = 8.0
	hit_stop = 0.06
	haptic(45)
	kb = (p.position - from).normalized() * 320.0
	fx.text(p.position + Vector2(0, -42), "-" + str(d), Color("ff5b6b"), true)
	fx.burst(p.position + Vector2(0, -12), Color("ff5b6b"), 8)
	hud.hurt_flash = 1.0
	if hp <= 0:
		hp = 0
		p.dying = 0.0001
		_release_input()
		haptic(300)


func _death_dialog() -> void:
	var lost := int(inv["coin"] / 2)
	var txt := I18N.t("Köylüler seni buldu ve kamp ateşinin yanına taşıdı.")
	if lost > 0:
		txt += "\n" + I18N.t("Cebinden %d altın düştü." % lost)
	var revive := func():
		if in_dungeon:
			_exit_dungeon_now()
		inv["coin"] -= lost
		boss_bonus = 0
		offer = ""
		hp = max_hp
		player.position = WorldS.SPAWN
		_update_chunks(true, WorldS.SPAWN)
		player.dying = 0.0
		player.inv_t = 1.5
		kb = Vector2.ZERO
		for e in enemies:
			e.queue_free()
		enemies.clear()
		cam.position = player.position
		cam.reset_smoothing()
		save_game()
	var opts: Array = [{"l": "Uyan", "f": revive}]
	if lost > 0 and ads_ok():
		var watch := func():
			revive.call()
			watch_ad(_add_coin.bind(lost), "%d altının geri geldi." % lost)
		opts.append({"l": "Reklam izle: %d altını geri al" % lost, "f": watch})
	open_dialog("Bayıldın!", txt, opts)


# ============================================================ toplama
func _hit_object(t: Vector2i, o: int) -> void:
	var mk := "stone" if o == 3 else ("berry" if o == 7 else "wood")
	if bag_full(mk):
		_say_full(mk, Vector2(t.x * TILE + 16, t.y * TILE - 6))
		return
	var dmg := 2 if (_weapon()["type"] == "axe" and (o == 1 or o == 2 or o == 8)) else 1
	var hp_left: int = int(world.obj_hp.get(t, WorldS.OBJHP[o])) - dmg
	var prop = prop_at.get(t)
	if prop != null and is_instance_valid(prop):
		prop.hit()
	haptic(10)
	var c := Vector2(t.x * TILE + 16, t.y * TILE + 12)
	snd.play("kazma" if o == 3 else ("toplama" if o == 7 else "balta"), c, 0.0, 0.1)
	if o == 3:
		bag_add("stone", 1)
		fx.text(c + Vector2(0, -16), "+1 Taş", Color("e4e6ea"))
		fx.burst(c + Vector2(0, 8), Color("a3a5aa"), 7)
		fx.sparks(c + Vector2(0, 4), 5)
		hud.fly("stone", to_screen(c))
	elif o == 7:
		fx.burst(c, Color("4f9a4a"), 6)
	else:
		bag_add("wood", 1)
		fx.text(c + Vector2(0, -34), "+1 Odun", Color("f3c98e"))
		fx.burst(c, Color("8a5a30"), 4)
		hud.fly("wood", to_screen(c + Vector2(0, -20)))
		for i in 4:
			fx.leaf(c + Vector2(randf_range(-14, 14), -30 + randf_range(-10, 10)))
	if hp_left > 0:
		world.obj_hp[t] = hp_left
		return
	world.obj_hp.erase(t)
	world.removed[t] = play_time + 240.0
	prop_at.erase(t)
	if guide.has("t") and guide["t"] == t:
		guide = {}
		guide_t = 0.0
	if o == 7:
		bag_add("berry", 1)
		fx.text(c + Vector2(0, -16), "+1 Kaktüs meyvesi", Color("ff6b81"))
	var rec = chunks.get(_chunk_key(t))
	if o == 1 or o == 2 or o == 8:
		var dir := 1 if c.x >= player.position.x else -1
		if prop != null and is_instance_valid(prop):
			if rec != null:
				rec["props"].erase(prop)
			var base: Vector2 = prop.position
			var impact := func():
				snd.play("agac", base, 0.0, 0.05)
				fx.dust(base + Vector2(dir * 36, 0), Color(0.78, 0.75, 0.63, 0.8), 8)
				for i in 8:
					fx.leaf(base + Vector2(dir * 36 + randf_range(-22, 22), -randf_range(0, 14)), Color("4aa53a") if randf() < 0.5 else Color("7cc45a"))
				shake = maxf(shake, 4.0)
				haptic(25)
			prop.fall(dir, impact)
		var stump = _make_prop(9, t, 0)
		if rec != null:
			rec["props"].append(stump)
	else:
		if prop != null and is_instance_valid(prop):
			if rec != null:
				rec["props"].erase(prop)
			prop.queue_free()
		fx.burst(c, Color("8d8f94") if o == 3 else Color("5aa548"), 16, 140.0)
		fx.dust(c + Vector2(0, 12), Color(0.78, 0.75, 0.63, 0.7), 6)
		shake = 3.0


func _drop(kind: String, pos: Vector2, val: int) -> void:
	var it = A.Item.new()
	it.kind = kind
	it.val = val
	it.position = pos
	var a := randf() * TAU
	it.vel = Vector2(cos(a), sin(a)) * randf_range(40.0, 120.0)
	ysort.add_child(it)
	items.append(it)


func _update_items(dt: float) -> void:
	var names := {"coin": "altın", "gel": "Jöle", "stone": "Taş", "heart": "kalp"}
	var mag := 70.0 + float(up["mag"]) * 60.0
	for it in items.duplicate():
		it.t += dt
		if bag_full(it.kind) and it.t < 60.0:
			# çanta dolu: yerde bekler, yer açılınca alınır
			it.position += it.vel * dt
			it.vel *= pow(0.02, dt)
			if it.t > 0.4 and it.position.distance_to(player.position) < 16.0:
				_say_full(it.kind, player.position + Vector2(0, -44))
			continue
		it.position += it.vel * dt
		it.vel *= pow(0.02, dt)
		var dv: Vector2 = player.position - it.position
		var d := dv.length()
		if it.t > 0.4 and d < mag and d > 0.01:
			it.position += dv / d * (260.0 + float(up["mag"]) * 80.0) * dt
		if (it.t > 0.4 and d < 14.0) or it.t > 60.0:
			if it.t <= 60.0:
				if it.kind == "heart":
					hp = mini(max_hp, hp + 2)
				else:
					bag_add(it.kind, it.val)
				if it.kind == "coin":
					snd.coin()
				elif it.kind == "heart":
					snd.play("ye", null, -2.0, 0.1)
				else:
					snd.play("toplama", null, -4.0, 0.1, 0.05)
				fx.text(player.position + Vector2(randf_range(-8, 8), -42), "+%d %s" % [it.val, names[it.kind]], Color("ffd34d") if it.kind == "coin" else (Color("ff7b8a") if it.kind == "heart" else Color("bff0a8")))
				fx.sparks(player.position + Vector2(0, -12), 3, Color("ffe680") if it.kind == "coin" else Color("d9ffd0"))
				hud.fly(it.kind, to_screen(player.position + Vector2(0, -14)))
			items.erase(it)
			it.queue_free()


func find_interact():
	if fishing != null and fishing.active:
		return {"kind": "fishing", "label": fishing.label()}
	if in_dungeon:
		if dungeon == null:
			return null
		return dungeon.find_interact(player.position)
	var best = null
	var bd := 74.0
	for n in npcs:
		var d: float = n.position.distance_to(player.position)
		if d < bd:
			bd = d
			best = {"kind": "npc", "n": n, "label": "Dükkân" if n.id == "tuccar" else "Konuş"}
	bd = minf(bd, 58.0)
	var dd := WorldS.DOOR.distance_to(player.position)
	if dd < minf(bd, 46.0):
		bd = dd
		best = {"kind": "home", "label": "Evin"}
	var cd: float = (world.cave + Vector2(0, 16)).distance_to(player.position)
	if cd < minf(bd, 52.0):
		bd = cd
		best = {"kind": "cave", "label": "Gir"}
	var pt := Vector2i(floori(player.position.x / TILE), floori(player.position.y / TILE))
	for ty in range(pt.y - 2, pt.y + 3):
		for tx in range(pt.x - 2, pt.x + 3):
			var o: int = world.obj(tx, ty)
			if o != 6 and not (o == 4 and world.has_berries(tx, ty)):
				continue
			var c := Vector2(tx * TILE + 16, ty * TILE + 20)
			var d := c.distance_to(player.position) - 6.0
			if d < bd:
				bd = d
				best = {"kind": "chest" if o == 6 else "bush", "t": Vector2i(tx, ty), "p": c, "label": "Aç" if o == 6 else "Topla"}
	var fi: int = farm.nearest(player.position, 30.0)
	if fi >= 0:
		var fd: float = farm.center(fi).distance_to(player.position)
		if best == null or fd < bd:
			best = {"kind": "plot", "i": fi, "label": farm.label(fi)}
	if best == null and koy != null:
		var kf = koy.nearest(player.position, 46.0)
		if kf != null:
			best = {"kind": "villager", "v": kf, "label": "Konuş"}
	if best == null and rod > 0 and state == "play":
		var wt: Vector2 = fishing.water_target()
		if wt != Vector2.INF:
			best = {"kind": "fish", "p": wt, "label": "Balık tut"}
	elif best == null and at_shore and not boat_owned and state == "play":
		best = {"kind": "noboat", "label": "Kayık yok"}
	return best


func interact() -> void:
	if dialog != null or shop != null or player.dying > 0.0:
		return
	var it = find_interact()
	if it == null:
		if atk_cd <= 0.0 and tired <= 0.0 and state == "play":
			_start_attack()
		return
	if it["kind"] == "npc":
		if it["n"].id == "muhtar":
			_talk_arda()
		else:
			open_shop()
		return
	if it["kind"] == "villager":
		koy.talk(it["v"])
		return
	if it["kind"] == "noboat":
		open_dialog("Kayığın yok", "Derin suya açılmak için kayık (120 altın), balık tutmak için olta (40 altın) gerekiyor. İkisini de Tüccar Latif satıyor.", [{"l": "Tamam"}])
		return
	if it["kind"] == "home":
		_talk_home()
		return
	if it["kind"] == "cave":
		_ask_cave()
		return
	if it["kind"] == "fishing":
		fishing.tap()
		return
	if it["kind"] == "fish":
		fishing.start(it["p"])
		return
	if it["kind"] == "plot":
		_plot_action(int(it["i"]))
		return
	if it["kind"] == "dg_exit":
		leave_dungeon()
		return
	if it["kind"] == "dg_chest":
		if dungeon != null:
			dungeon.open_chest(str(it["id"]))
		return
	if it["kind"] == "dg_door":
		if dungeon != null:
			dungeon.try_door()
		return
	var t: Vector2i = it["t"]
	var c: Vector2 = it["p"]
	var prop = prop_at.get(t)
	if it["kind"] == "bush":
		if bag_full("berry"):
			_say_full("berry", c + Vector2(0, -30))
			return
		world.picked[t] = play_time + 90.0
		var n := bag_add("berry", 2 + (1 if randf() < 0.4 else 0))
		fx.text(c + Vector2(0, -30), "+%d Böğürtlen" % n, Color("ff6b81"))
		fx.burst(c, Color("d8304a"), 6)
		hud.fly("berry", to_screen(c + Vector2(0, -14)))
		snd.play("toplama", null, 0.0, 0.1)
		haptic(10)
		if prop != null and is_instance_valid(prop):
			prop.set_berries(false)
			bush_regrow.append({"t": play_time + 90.0, "p": prop})
	else:
		world.removed[t] = 1e12
		prop_at.erase(t)
		if prop != null and is_instance_valid(prop):
			var rec = chunks.get(_chunk_key(t))
			if rec != null:
				rec["props"].erase(prop)
			prop.open_chest()
		snd.play("sandik")
		if cq_kind() == "chest":
			qc += 1.0
		add_xp(15)
		if guide.has("t") and guide["t"] == t:
			guide = {}
		var coins := randi_range(15, 35)
		for i in 8:
			_drop("coin", c + Vector2(0, -8), ceili(coins / 8.0))
		fx.burst(c, Color("ffd34d"), 26, 160.0)
		fx.sparks(c + Vector2(0, -6), 16)
		ground_fx.ring(c, 70.0, Color(1, 0.86, 0.35), 0.7, 4.0)
		shake = 6.0
		haptic(60)
		if randf() < 0.25:
			inv["iksir"] += 1
			fx.text(c + Vector2(0, -40), "+1 Şifa İksiri", Color("ff6b81"), true)
		else:
			fx.text(c + Vector2(0, -40), "Hazine!", Color("ffd34d"), true)
		save_game()


func eat() -> void:
	if dialog != null or shop != null or player.dying > 0.0:
		return
	if inv["berry"] <= 0:
		fx.text(player.position + Vector2(0, -40), "Böğürtlen yok", Color(0.87, 0.87, 0.87))
		return
	if hp >= max_hp:
		fx.text(player.position + Vector2(0, -40), "Canın dolu", Color(0.87, 0.87, 0.87))
		return
	inv["berry"] -= 1
	snd.play("ye", null, 0.0, 0.1)
	hp = mini(max_hp, hp + 2)
	fx.text(player.position + Vector2(0, -40), "+1 kalp", Color("ff7b8a"))
	fx.burst(player.position + Vector2(0, -14), Color("ff7b8a"), 8)
	ground_fx.ring(player.position + Vector2(0, -8), 30.0, Color(1, 0.47, 0.55), 0.5, 2.0)
	haptic(10)


# ============================================================ görevler
## Şu anki görev: önce hikâye, bitince bitmeyen köy ilanları
func cq() -> Dictionary:
	if qi < QUESTS.size():
		return QUESTS[qi]
	if all_done():
		return DONE_Q
	if bounty.is_empty():
		_new_bounty()
	return bounty


## 100 görevin hepsi bitti mi (12 hikâye + 88 ilan)
func all_done() -> bool:
	return qi >= QUESTS.size() and bn >= ProgS.BOUNTY_MAX


## Şu anki görevin sırası (1-100)
func quest_no() -> int:
	if all_done():
		return ProgS.TOTAL_Q
	return mini(qi, QUESTS.size()) + bn + 1


func quest_total() -> int:
	return ProgS.TOTAL_Q


const DONE_Q := {"t": "Serbest Oyun", "kind": "done", "goal": 1, "d": "Bütün görevler tamamlandı."}


func cq_kind() -> String:
	return str(cq()["kind"])


func _new_bounty() -> void:
	bounty = ProgS.bounty(bn, lvl, bag_cap())
	qc = 0.0
	if bounty["kind"] == "go":
		_pick_go(4411 + bn * 131)


## "Uzak Diyar" ilanının hedef noktası. Uygun yer çıkmazsa mağaranın önü (oraya hep yol var).
func _pick_go(s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var tp: Vector2 = world.cave + Vector2(0, 60)
	for i in 60:
		var a := rng.randf() * TAU
		var dist := minf(90.0 + bn * 10.0, 320.0) * TILE * rng.randf_range(0.8, 1.0)
		var q := Vector2(cos(a), sin(a)) * dist
		if not world.blocked(q.x, q.y, 14.0) and not world.out_of_world(q.x, q.y):
			tp = q
			break
	bounty["p"] = [tp.x, tp.y]


## Hedef dağların arasında kalmışsa oyuncu Sabri'den başka yer isteyebilir
func _move_go() -> void:
	if cq_kind() != "go" or quest_ready():
		return
	_pick_go(randi())
	guide = {}
	guide_t = 0.0
	toast("Haritada yeni yer işaretlendi")
	save_game()


func bounty_target() -> Vector2:
	var b := cq()
	if not b.has("p"):
		return Vector2.INF
	var a: Array = b["p"]
	return Vector2(float(a[0]), float(a[1]))


## Köy seviyesi: her 3 ilanda bir artar; ödülleri büyütür
func village_lv() -> int:
	return 1 + floori(bn / 3.0)


func q_cur() -> int:
	match cq_kind():
		"wood": return int(inv["wood"])
		"stone": return int(inv["stone"])
		"house": return int(house_lv >= 2)
		"boss":
			if qi < QUESTS.size():
				return 1 if int(dg["kills"]) >= 1 else 0
			return int(qc)
	return int(qc)


func quest_ready() -> bool:
	if all_done():
		return false
	return q_cur() >= int(cq()["goal"])


# ============================================================ seviye, başarımlar
func add_xp(n: int) -> void:
	if n <= 0 or lvl >= ProgS.MAX_LVL:
		return
	xp += n
	while lvl < ProgS.MAX_LVL and xp >= ProgS.need(lvl):
		xp -= ProgS.need(lvl)
		lvl += 1
		var gain := "+1 hasar"
		if lvl % 5 == 0:
			inv["iksir"] += 1
			gain = "+1 Şifa İksiri"
		elif lvl % 2 == 0:
			gain = "Can doldu"
		hp = max_hp
		hud.show_banner("SEVİYE %d!" % lvl, gain)
		snd.play("gorev", null, 0.0, 0.0)
		fx.burst(player.position + Vector2(0, -24), Color("9ff7ff"), 30, 170.0)
		ground_fx.ring(player.position, 80.0, Color(0.6, 0.95, 1.0), 0.8, 4.0)
		haptic(60)
	if lvl >= ProgS.MAX_LVL:
		xp = 0


func on_boss_killed() -> void:
	stats["boss"] += 1
	add_xp(250 * int(dg["depth"]))
	if qi >= QUESTS.size() and cq_kind() == "boss":
		qc += 1.0


func _ach_ok(id: String) -> bool:
	match id:
		"first": return int(stats["kills"]) >= 1
		"hunter": return int(stats["kills"]) >= 100
		"legend": return int(stats["kills"]) >= 1000
		"elite": return int(stats["elites"]) >= 10
		"lumber": return int(stats["wood"]) >= 100
		"miner": return int(stats["stone"]) >= 100
		"story": return qi >= QUESTS.size()
		"boss": return int(dg["kills"]) >= 1
		"depth5": return int(dg["depth"]) >= 5
		"depth10": return int(dg["depth"]) >= 10
		"fish1": return int(stats["fish"]) >= 1
		"goldfish": return int(stats["gold_fish"]) >= 1
		"fish50": return int(stats["fish"]) >= 50
		"farmer": return int(stats["harvest"]) >= 30
		"chef": return int(stats["crafts"]) >= 10
		"mansion": return house_lv >= 3
		"rich": return int(inv["coin"]) >= 1000
		"sailor": return boat_owned
		"lvl10": return lvl >= 10
		"lvl30": return lvl >= 30
		"lvl60": return lvl >= 60
		"bounty10": return int(stats["bounties"]) >= 10
		"bounty50": return int(stats["bounties"]) >= 50
		"all100": return all_done()
		"days30": return day_num() >= 30
	return false


func _ach_tick() -> void:
	# toplanan odun ve taşı say (yalnızca artışlar)
	for k in ["wood", "stone"]:
		var v: int = inv[k]
		var pv: int = inv_prev.get(k, v)
		if v > pv:
			stats[k] += v - pv
		inv_prev[k] = v
	for A_ in ProgS.ACH:
		var id: String = A_["id"]
		if not ach.has(id) and _ach_ok(id):
			ach[id] = true
			inv["coin"] += 25
			hud.ach_show(str(A_["n"]))
			snd.play("anahtar", null, -2.0, 0.0)
			haptic(40)
			save_game()


func ach_count() -> int:
	return ach.size()


func _reward(i: int) -> String:
	match i:
		0:
			inv["coin"] += 25
			return "25 altın"
		1:
			inv["coin"] += 30
			return "30 altın"
		2:
			bonus += 1
			return "+1 güç (kalıcı hasar)"
		3:
			inv["coin"] += 50
			inv["iksir"] += 1
			return "50 altın, 1 Şifa İksiri"
		4:
			if add_heart():
				return "+1 kalp"
			inv["coin"] += 60
			return "60 altın"
		5:
			inv["coin"] += 40
			return "40 altın"
		6:
			lantern = true
			return "Fener (geceleri geniş ışık)"
		7:
			bonus += 1
			inv["coin"] += 60
			return "60 altın, +1 güç"
		8:
			inv["coin"] += 120
			inv["iksir"] += 1
			return "120 altın, 1 Şifa İksiri"
		9:
			inv["coin"] += 150
			return "150 altın"
		10:
			inv["coin"] += 60
			inv["seed_kabak"] += 3
			return "60 altın, 3 balkabağı tohumu"
	inv["coin"] += 150
	inv["iksir"] += 2
	return "150 altın, 2 Şifa İksiri"


func _talk_arda() -> void:
	var n := "Muhtar Sabri"
	var pal = npcs[0].pal
	if qi >= QUESTS.size():
		_talk_bounty(n, pal)
		return
	var q: Dictionary = QUESTS[qi]
	var goal := int(q["goal"])
	if quest_ready():
		if q["kind"] == "wood":
			inv["wood"] -= goal
		elif q["kind"] == "stone":
			inv["stone"] -= goal
		var c0 := int(inv["coin"])
		var r := _reward(qi)
		var won := int(inv["coin"]) - c0
		add_xp(80 + qi * 30)
		qi += 1
		qc = 0.0
		guide = {}
		guide_t = 0.0
		fx.burst(player.position + Vector2(0, -20), Color("ffd34d"), 24, 140.0)
		ground_fx.ring(player.position + Vector2(0, -10), 60.0, Color(1, 0.86, 0.35), 0.7, 3.0)
		haptic(60)
		hud.show_banner("GÖREV TAMAMLANDI", q["t"])
		snd.play("gorev", null, 0.0, 0.0)
		save_game()
		if qi >= QUESTS.size():
			hud.show_banner("HİKÂYE TAMAMLANDI", "Yeşil Diyar kurtuldu!")
			open_dialog(n, I18N.t("Harika iş! Son görevi de tamamladın.") + "\n\n" + I18N.t("Ödülün:") + " " + I18N.t(r) + "\n\n" + I18N.t(ENDING), _quest_opts("İlan Panosu'nu göster", won), pal)
			return
		open_dialog(n, I18N.t("Harika iş! \"%s\" görevini tamamladın.").replace("%s", I18N.t(str(q["t"]))) + "\n\n" + I18N.t("Ödülün:") + " " + I18N.t(r), _quest_opts("Sıradaki görev", won), pal)
	else:
		open_dialog(I18N.t(n) + " · " + I18N.t(str(q["t"])), I18N.t(str(q["d"])) + "\n\n" + I18N.t("İlerleme: %d / %d" % [mini(q_cur(), goal), goal]), [{"l": "Tamam"}] + _mat_opts(str(q["kind"]), goal), pal)


const ENDING := "Kadim Muhafız yenildi, tarlalar bereketli, köy güvende. Diyarı sen kurtardın!\n\nAma macera burada bitmiyor: köy büyüdükçe yeni işler çıkacak, mağara derinleştikçe yaratıklar güçlenecek. İlan Panosu artık açık; her işin ödülü bir öncekinden büyük. Panodaki 88 ilanı bitiren, diyarın efsanesi olur."


const FINALE := "İnanılmaz! Yüz görevin hepsini bitirdin. Köyün şarkılarında artık senin adın geçiyor; Yeşil Diyar'ın efsanesi sensin.\n\nDiyar hâlâ senin: dilediğin kadar gezebilir, avlanabilir, mağaranın derinliklerine inebilir ve kalan başarımları tamamlayabilirsin."


func _final_stats() -> String:
	return I18N.t("Seviye %d  •  Gün %d  •  %d düşman  •  %d balık  •  Başarım %d/%d" % [lvl, day_num(), int(stats["kills"]), int(stats["fish"]), ach_count(), ACHL.size()])


## Altın veren hikâye görevlerinde ödülü ikiye katlama
func _quest_opts(label: String, won: int) -> Array:
	var go := {"l": label, "f": _talk_arda}
	var opts: Array = [go]
	if won > 0 and ads_ok():
		opts.append({"l": "Reklam izle: +%d altın" % won, "f": watch_ad.bind(_add_coin.bind(won), "%d altın kazandın." % won, [go])})
	return opts


## İlan ödülünden sonra: istersen reklam izleyip altını ikiye katla
func _bounty_opts(coin: int) -> Array:
	var opts: Array = [{"l": "Tamam"}]
	if ads_ok():
		opts.append({"l": "Reklam izle: +%d altın" % coin, "f": watch_ad.bind(_add_coin.bind(coin), "İlan ödülün ikiye katlandı: +%d altın." % coin)})
	return opts


func _talk_bounty(n: String, pal) -> void:
	var head := I18N.t(n) + " · " + I18N.t("İlan Panosu") + " · " + I18N.t("Köy seviyesi %d" % village_lv())
	if all_done():
		open_dialog(head, I18N.t("Bütün ilanlar tamamlandı. Köy sana minnettar!") + "\n\n" + _final_stats(), [{"l": "Tamam"}], pal)
		return
	var b := cq()
	var goal := int(b["goal"])
	if quest_ready():
		if b["kind"] == "wood":
			inv["wood"] -= goal
		elif b["kind"] == "stone":
			inv["stone"] -= goal
		var coin := roundi(int(b["coin"]) * (1.0 + 0.1 * (village_lv() - 1)))
		inv["coin"] += coin
		add_xp(int(b["xp"]))
		stats["bounties"] += 1
		var old_v := village_lv()
		bn += 1
		bounty = {}
		qc = 0.0
		guide = {}
		guide_t = 0.0
		hud.show_banner("İLAN TAMAMLANDI", str(b["t"]))
		snd.play("gorev", null, 0.0, 0.0)
		fx.burst(player.position + Vector2(0, -20), Color("ffd34d"), 24, 140.0)
		haptic(60)
		var txt := I18N.t("Eline sağlık! Ödülün: %d altın, %d XP." % [coin, int(b["xp"])])
		if village_lv() > old_v:
			txt += "\n\n" + I18N.t("Köy büyüdü! Köy seviyesi %d: ilan ödülleri arttı." % village_lv())
		if all_done():
			# 100. görev bitti: oyunun büyük sonu
			hud.show_banner("100 GÖREV TAMAMLANDI", "Diyarın efsanesi oldun!")
			fx.burst(player.position + Vector2(0, -30), Color("9ff7ff"), 40, 200.0)
			ground_fx.ring(player.position + Vector2(0, -10), 90.0, Color(1, 0.86, 0.35), 1.0, 4.0)
			_ach_tick()
			save_game()
			open_dialog(head, txt + "\n\n" + I18N.t(FINALE) + "\n\n" + _final_stats(), _bounty_opts(coin), pal)
			return
		var nb := cq()
		txt += "\n\n" + I18N.t("Sıradaki ilan:") + " " + I18N.t(str(nb["t"])) + "\n" + I18N.t(str(nb["d"]))
		save_game()
		open_dialog(head, txt, _bounty_opts(coin), pal)
	else:
		var txt2 := I18N.t(str(b["d"])) + "\n\n" + I18N.t("İlerleme: %d / %d" % [mini(q_cur(), goal), goal]) + "\n" + I18N.t("Ödül: %d altın, %d XP" % [roundi(int(b["coin"]) * (1.0 + 0.1 * (village_lv() - 1))), int(b["xp"])])
		var bo: Array = [{"l": "Tamam"}] + _mat_opts(str(b["kind"]), goal)
		if b["kind"] == "go":
			bo.append({"l": "Başka bir yer işaretle", "f": _move_go})
		open_dialog(head, I18N.t(str(b["t"])) + "\n" + txt2, bo, pal)


## Görev hedefini bul (uzak aramalar arka planda yapılır)
func _update_guide(dt: float) -> void:
	if guide_task != -1 and WorkerThreadPool.is_task_completed(guide_task):
		WorkerThreadPool.wait_for_task_completion(guide_task)
		guide_task = -1
		var p: Vector2 = guide_job["out"]["p"]
		var hint: String = guide_job["hint"]
		if p != Vector2.INF:
			guide = {"p": p, "h": guide_job["h"], "hint": "", "k": guide_job["key"], "t": Vector2i(floori(p.x / TILE), floori((p.y - 22.0) / TILE))}
			if guide_job["biome"] >= 0:
				guide.erase("t")
		else:
			guide = {"hint": hint, "k": guide_job["key"]}
	if guide.has("e"):
		var e = guide["e"]
		if is_instance_valid(e) and e.dying < 0.0:
			guide["p"] = e.position
		else:
			guide = {}
			guide_t = 0.0
	guide_t -= dt
	if not guide_on:
		guide = {}
		return
	if in_dungeon:
		if guide_t <= 0.0:
			guide_t = 0.3
			guide = dungeon.objective() if dungeon != null else {}
		return
	if guide_t > 0.0:
		return
	guide_t = 0.7
	var q: Dictionary = cq()
	if all_done():
		guide = {}
		return
	if quest_ready():
		guide = {"p": npcs[0].position, "h": 62.0, "hint": "Muhtar Sabri'ye dön"}
		return
	match q["kind"]:
		"wood":
			_search([1, 2, 8], 40, 74.0, "Ormana git", -1)
		"stone":
			_search([3], 60, 32.0, "Tepelere git", -1)
		"chest":
			_search([6], 90, 36.0, "Uzaklara keşfe çık", -1)
		"go":
			guide = {"p": bounty_target(), "h": 0.0, "hint": ""}
		"slime", "shadow", "golem", "boar", "elite":
			var best = null
			var bd := 1e9
			for e in enemies:
				if (e.type == q["kind"] or (q["kind"] == "elite" and e.elite)) and e.dying < 0.0:
					var d: float = e.position.distance_to(player.position)
					if d < bd:
						bd = d
						best = e
			if best != null:
				guide = {"p": best.position, "h": 56.0 if q["kind"] == "golem" else 34.0, "e": best, "hint": ""}
			elif q["kind"] == "golem":
				_search([], 90, 8.0, "Golemler tepelerde yaşar", 6)
			elif q["kind"] == "shadow":
				guide = {"hint": "Köy dışında karanlıkta dolaş" if darkness() > 0.35 else "Gece olunca ortaya çıkarlar"}
			else:
				guide = {"hint": "Köyden dışarı çık" if player.position.length() < 14.0 * TILE else "Çayırlarda dolaş"}
		"boss":
			guide = {"p": world.cave + Vector2(0, 12), "h": 88.0, "hint": ""}
		"home":
			guide = {"p": WorldS.DOOR, "h": 40.0, "hint": "Evine git ve uyu"}
		"house":
			var nx: Dictionary = HOUSE_LV[2]
			if int(inv["wood"]) < int(nx["wood"]):
				_search([1, 2, 8], 40, 74.0, "Ormana git", -1)
			elif int(inv["stone"]) < int(nx["stone"]):
				_search([3], 60, 32.0, "Tepelere git", -1)
			elif int(inv["coin"]) < int(nx["coin"]):
				guide = {"hint": "Canavar yenip altın topla"}
			else:
				guide = {"p": WorldS.DOOR, "h": 40.0, "hint": "Evinin kapısına git"}
		"fish":
			if rod <= 0:
				guide = {"p": npcs[1].position, "h": 62.0, "hint": ""}
			else:
				_search([], 60, 0.0, "Su kenarına git", 1)
		"harvest":
			guide = {"p": (farm.center(2) + farm.center(3)) / 2.0, "h": 10.0, "hint": ""}
		"far":
			var pp: Vector2 = player.position
			var a: float = pp.angle() if pp.length() > 3.0 * TILE else float(player.dir)
			var R := (float(q["goal"]) + 2.0) * TILE
			guide = {"p": Vector2(cos(a), sin(a)) * R, "h": 0.0, "hint": "Ufka doğru yürü"}


func _search(types: Array, r: int, h: float, hint: String, biome: int) -> void:
	var pp: Vector2 = player.position
	var key := "%s/%d" % [str(types), biome]
	if guide.has("t"):
		if not world.removed.has(guide["t"]) and guide.get("p", Vector2.INF).distance_to(pp) < r * TILE:
			return
	elif str(guide.get("k", "")) == key:
		# sonuç hâlâ geçerli: ancak yeterince yol gidince yeniden ara (boşuna işlemci ve pil harcamasın)
		var gap := 10.0 * TILE
		if guide.has("p"):
			gap = clampf(guide["p"].distance_to(pp) * 0.35, 5.0 * TILE, 25.0 * TILE)
		if pp.distance_to(guide_from) < gap:
			return
	if guide_task != -1:
		return
	guide_from = pp
	guide_n += 1
	guide_job = {"t": Vector2i(floori(pp.x / TILE), floori(pp.y / TILE)), "types": types, "r": r, "key": key,
		"removed": world.removed.duplicate(), "biome": biome, "h": h, "hint": hint, "out": {"done": false, "p": Vector2.INF}}
	guide_task = WorkerThreadPool.add_task(Callable(world, "search").bind(guide_job))


# ============================================================ dükkân
func open_shop() -> void:
	shop = {"tab": 0, "t0": real_time, "msg": "", "msg_t": 0.0, "msg_c": Color("6ff08a")}
	_release_input()
	haptic(8)


func close_shop() -> void:
	shop = null
	save_t = minf(save_t, 0.6)


func _shop_msg(t: String, c: Color) -> void:
	shop["msg"] = t
	shop["msg_t"] = 1.8
	shop["msg_c"] = c


func _pay(cost: int) -> bool:
	if inv["coin"] < cost:
		if _short_coin(cost):
			return false
		_shop_msg("Yeterli altının yok", Color("ff7b8a"))
		snd.play("tik", null, 0.0, 0.0)
		haptic(30)
		return false
	inv["coin"] -= cost
	snd.play("satin", null, 0.0, 0.03)
	haptic(20)
	fx.sparks(player.position + Vector2(0, -14), 12, Color("ffe680"))
	ground_fx.ring(player.position + Vector2(0, -8), 40.0, Color(1, 0.86, 0.35), 0.6, 3.0)
	return true


func shop_action(a: Dictionary) -> void:
	match a["act"]:
		"tab":
			shop["tab"] = a["i"]
		"close":
			close_shop()
			return
		"equip":
			weapon_i = a["i"]
			player.wp = _weapon()
			_shop_msg(I18N.t(str(_weapon()["name"])) + I18N.t(" kuşanıldı"), Color("6ff08a"))
		"buyw":
			var i: int = a["i"]
			if _pay(int(CD.WEAPONS[i]["price"])):
				owned[i] = true
				weapon_i = i
				player.wp = _weapon()
				_shop_msg(I18N.t(str(CD.WEAPONS[i]["name"])) + I18N.t(" alındı!"), Color("6ff08a"))
		"up":
			var u: Dictionary = UPGRADES[a["i"]]
			var k: String = u["key"]
			var costs: Array = u["costs"]
			var lv: int = up[k]
			if lv < costs.size() and _pay(int(costs[lv])):
				up[k] = lv + 1
				if k == "hp":
					add_heart()
				_shop_msg(I18N.t(str(u["name"])) + I18N.t(" geliştirildi!"), Color("6ff08a"))
		"potion":
			if hp >= max_hp:
				_shop_msg("Canın zaten dolu", Color("ffd25e"))
			elif _pay(15):
				hp = max_hp
				_shop_msg("Can doldu!", Color("6ff08a"))
		"berries":
			if bag_full("berry"):
				_shop_msg("Çantan dolu", Color("ffb347"))
			elif _pay(10):
				bag_add("berry", 5)
				_shop_msg("5 böğürtlen alındı", Color("6ff08a"))
		"gift":
			if gift_ready() and ads_ok():
				var gn := gift_coin()
				close_shop()
				watch_ad(_take_gift.bind(gn), "Günün hediyesi: %d altın ve 1 Şifa İksiri." % gn, [{"l": "Dükkâna dön", "f": _back_to_shop.bind(2)}, {"l": "Kapat"}])
			return
		"lantern":
			if _pay(80):
				lantern = true
				_shop_msg("Fener alındı!", Color("6ff08a"))
		"boat":
			if not boat_owned and _pay(120):
				boat_owned = true
				_shop_msg("Kayık senin! Suya yürü, kendiliğinden binersin", Color("6ff08a"))
		"rod":
			if rod == 0 and _pay(40):
				rod = 1
				_shop_msg("Olta alındı! Su kenarına git", Color("6ff08a"))
		"seed":
			var sid: String = a["id"]
			if _pay(int(a["cost"])):
				inv["seed_" + sid] += int(a["n"])
				_shop_msg("%d %s tohumu alındı" % [int(a["n"]), str(FarmS.CROPS[sid]["n"])], Color("6ff08a"))
		"sellfish":
			var gf := 0
			for f in FishS.ORDER:
				var fk: String = "fish_" + str(f)
				gf += int(inv[fk]) * int(FishS.FISH[f]["price"])
				inv[fk] = 0
			if gf > 0:
				inv["coin"] += gf
				snd.play("satin", null, 0.0, 0.03)
				_shop_msg("+%d altın" % gf, Color("ffd25e"))
		"sellcrop":
			var gc := 0
			for c in FarmS.CORDER:
				var ck: String = c
				gc += int(inv[ck]) * int(FarmS.CROPS[ck]["price"])
				inv[ck] = 0
			if gc > 0:
				inv["coin"] += gc
				snd.play("satin", null, 0.0, 0.03)
				_shop_msg("+%d altın" % gc, Color("ffd25e"))
		"use":
			use_item(str(a["id"]))
		"eatberry":
			if hp >= max_hp:
				_shop_msg("Canın zaten dolu", Color("ffd25e"))
			elif inv["berry"] > 0:
				inv["berry"] -= 1
				hp = mini(max_hp, hp + 2)
				snd.play("ye", null, 0.0, 0.1)
				haptic(10)
				_shop_msg("+1 kalp", Color("ff7b8a"))
		"fishnow":
			close_shop()
			fishing.probe_t = 0.0
			var wt: Vector2 = fishing.water_target()
			if in_dungeon or wt == Vector2.INF:
				toast("Önce su kenarına git")
			else:
				fishing.start(wt)
		"craft":
			craft(int(a["i"]))
		"sell":
			if inv["gel"] <= 0:
				_shop_msg("Satacak jölen yok", Color("ffd25e"))
			else:
				var g: int = inv["gel"] * 3
				inv["coin"] += g
				inv["gel"] = 0
				_shop_msg("+%d altın" % g, Color("ffd25e"))
				haptic(20)


# ============================================================ ev ve uyku
func can_sleep() -> bool:
	# ilk uyku bir görev: yeni oyuncu akşamı beklemesin
	if cq_kind() == "home" and qc < 1.0:
		return true
	var h := fposmod(day_f() * 24.0 + 6.0, 24.0)
	return h >= 17.0 or h < 5.0


func _talk_home() -> void:
	var L: Dictionary = HOUSE_LV[house_lv]
	var perks := ["Uyuyunca canın dolar, sabah olur.", "Bahçen her sabah 3 böğürtlen verir.", "Her sabah 20 altın kira; dinç uyanırsın (+%20 hız)."]
	var text := I18N.t(str(L["desc"])) + "\n"
	for i in house_lv:
		text += "\n• " + I18N.t(perks[i])
	var ok := can_sleep()
	var opts: Array = [{"l": "Uyu (sabaha kadar)" if ok else "Uyu (akşam 17:00'den sonra)", "disabled": not ok, "f": start_sleep}]
	if house_lv < 3:
		var nx: Dictionary = HOUSE_LV[house_lv + 1]
		var can: bool = inv["wood"] >= nx["wood"] and inv["stone"] >= nx["stone"] and inv["coin"] >= nx["coin"]
		opts.append({"l": "%s yap (%d odun, %d taş, %d altın)" % [nx["name"], nx["wood"], nx["stone"], nx["coin"]], "disabled": not can and not ads_ok(), "f": upgrade_house if can else _short_house})
		if int(nx["wood"]) > bag_cap() or int(nx["stone"]) > bag_cap():
			text += "\n\n" + I18N.t("Bu kadar malzeme çantana sığmaz. Latif'ten daha büyüğünü al.")
	opts.append({"l": "Çalışma masası (yemek, iksir, olta)", "f": open_bag.bind(true, 1)})
	opts.append({"l": "Kapat"})
	open_dialog(I18N.t("Evin") + " · " + I18N.t(str(L["name"])), text, opts)


func upgrade_house() -> void:
	if house_lv >= 3:
		return
	var nx: Dictionary = HOUSE_LV[house_lv + 1]
	if inv["wood"] < nx["wood"] or inv["stone"] < nx["stone"] or inv["coin"] < nx["coin"]:
		return
	inv["wood"] -= nx["wood"]
	inv["stone"] -= nx["stone"]
	inv["coin"] -= nx["coin"]
	house_lv += 1
	phouse_node.set_level(house_lv)
	var ph: Dictionary = world.phouse
	var c := Vector2(ph["X"] + 48.0, ph["Y"] + 60.0)
	for i in 16:
		fx.dust(Vector2(c.x + randf_range(-60, 60), ph["Y"] + ph["Hp"] + randf_range(-6, 6)), Color(0.86, 0.78, 0.63, 0.8), 1)
	fx.burst(c, Color("ffd34d"), 30, 180.0)
	fx.sparks(c + Vector2(0, -20), 20)
	shake = 7.0
	haptic(80)
	hud.show_banner("EVİN GELİŞTİ", str(nx["name"]))
	snd.play("ev", null, 0.0, 0.0)
	save_game()


func start_sleep() -> void:
	sleep_fx = {"t": 0.0, "done": false, "gains": [], "first": cq_kind() == "home"}
	snd.play("uyku", null, 0.0, 0.0)
	_release_input()
	haptic(10)


func _update_sleep(dt: float) -> void:
	sleep_fx["t"] += dt
	if not sleep_fx["done"] and sleep_fx["t"] >= 0.9:
		sleep_fx["done"] = true
		_do_sleep()
	if sleep_fx["t"] >= 3.3:
		if not sleep_fx["first"]:
			set_offer("gecis")
		sleep_fx = null
		toast("Günaydın! · Gün %d" % day_num())


func _do_sleep() -> void:
	var f := day_f()
	play_time += ((1.0 - f) + 0.015) * DAY
	hp = max_hp
	if cq_kind() == "home":
		qc = 1.0
		guide_t = 0.0
	for e in enemies:
		e.queue_free()
	enemies.clear()
	player.position = WorldS.DOOR + Vector2(0, 12)
	player.dir = PI / 2.0
	cam.position = player.position + Vector2(0, -10)
	cam.reset_smoothing()
	rain = 0.0
	rain_target = 0.0
	wet = 0.0
	rain_t = randf_range(100.0, 200.0)
	var gains: Array = []
	if house_lv >= 2:
		bag_add("berry", 3)
		gains.append("+3 böğürtlen")
	if house_lv >= 3:
		inv["coin"] += 20
		rest_t = 90.0
		gains.append("+20 altın")
		gains.append("Dinç: +%20 hız")
	sleep_fx["gains"] = gains
	save_game()


# ============================================================ kayıt
func save_game() -> void:
	if state == "loading" or player == null:
		return
	_prune_removed()
	var rem: Array = []
	for k in world.removed:
		rem.append([k.x, k.y, world.removed[k]])
	var fogz: String = map.fog_text()
	var sp: Vector2 = world.cave + Vector2(0, 40) if in_dungeon else player.position
	var d := {"v": 2, "rev": 103, "seed": world.seed_val, "time": play_time, "inv": inv, "hp": hp, "max_hp": max_hp, "bonus": bonus,
		"weapon": weapon_i, "owned": owned, "up": up, "lantern": lantern, "house": house_lv, "rest": rest_t,
		"rod": rod, "farm": farm.save_data(), "boat": boat_owned, "koy": koy.save_data() if koy != null else koy_save,
		"xp": xp, "lvl": lvl, "bn": bn, "bounty": bounty, "stats": stats, "ach": ach.keys(), "gift": gift_day, "giftn": gift_n,
		"qi": qi, "qc": qc, "x": sp.x, "y": sp.y, "removed": rem, "fog": fogz, "fogN": MapS.N, "dg": dg}
	_write_save(JSON.stringify(d).to_utf8_buffer())


## Büyümüş ağaç ve kayaların "kesildi" kaydını siler (yalnızca ekranda olmayan bölgelerde)
func _prune_removed() -> void:
	var old: Array = []
	for k in world.removed:
		if world.removed[k] < play_time:
			var ck := _chunk_key(k)
			if not chunks.has(ck) and not chunk_jobs.has(ck):
				old.append(k)
	for k in old:
		world.removed.erase(k)
		world.obj_hp.erase(k)


## Kayıt önce ayrı bir dosyaya yazılır, tam yazıldıysa asıl dosyanın yerine geçer; önceki kayıt
## yedek olarak durur. Telefon tam o anda kapansa bile sağlam bir kayıt kalır.
func _write_save(buf: PackedByteArray) -> void:
	var f := FileAccess.open(SAVE_TMP, FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(buf)
	f.close()
	f = FileAccess.open(SAVE_TMP, FileAccess.READ)
	if f == null:
		return
	var n := f.get_length()
	f.close()
	if n != buf.size():
		return   # yer kalmamış olabilir: eski kayda dokunma
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.rename_absolute(SAVE_PATH, SAVE_BAK)
	if DirAccess.rename_absolute(SAVE_TMP, SAVE_PATH) != OK:
		f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if f != null:
			f.store_buffer(buf)
			f.close()


func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var js := JSON.new()
	if js.parse(f.get_as_text()) != OK:
		return {}
	var d = js.data
	if typeof(d) != TYPE_DICTIONARY or not d.has("seed"):
		return {}
	return d


## Asıl kayıt bozuksa yedeği kullan
func _best_save() -> Dictionary:
	var d := _read_save(SAVE_PATH)
	return d if not d.is_empty() else _read_save(SAVE_BAK)


func _load() -> Dictionary:
	var d := _best_save()
	if not d.is_empty():
		world.setup(int(d["seed"]))
	return d


func _fog_from_save(d: Dictionary) -> PackedByteArray:
	var s: String = d.get("fog", "")
	if s == "" or int(d.get("fogN", 0)) != MapS.N:
		return PackedByteArray()
	var raw := Marshalls.base64_to_raw(s)
	if raw.is_empty():
		return PackedByteArray()
	return raw.decompress(MapS.N * MapS.N, FileAccess.COMPRESSION_DEFLATE)


func _apply_save(d: Dictionary) -> void:
	play_time = float(d.get("time", play_time))
	var sinv: Dictionary = d.get("inv", {})
	for k in inv:
		inv[k] = int(sinv.get(k, 0))
	var rev := int(d.get("rev", 0))
	news = 2 if rev < 102 else int(rev < 103)
	max_hp = clampi(int(d.get("max_hp", 4)), 4, MAX_HP)
	hp = clampi(int(d.get("hp", max_hp)), 1, max_hp)
	bonus = int(d.get("bonus", 0))
	var ow: Array = d.get("owned", [])
	for i in mini(ow.size(), owned.size()):
		owned[i] = bool(ow[i])
	owned[0] = true
	weapon_i = clampi(int(d.get("weapon", 0)), 0, CD.WEAPONS.size() - 1)
	if not owned[weapon_i]:
		owned[weapon_i] = true
	var su: Dictionary = d.get("up", {})
	for k in up:
		up[k] = int(su.get(k, 0))
	# 1.0.2: kalp en fazla 6. Fazladan kalbe verilen altın geri ödenir.
	var hl := int(up["hp"])
	if hl > 2:
		var old_costs := [40, 80, 140, 220, 330, 480, 680, 950]
		for i in range(2, mini(hl, old_costs.size())):
			refund += int(old_costs[i])
		up["hp"] = 2
		inv["coin"] += refund
	up["bag"] = clampi(int(up["bag"]), 0, BAG_CAP.size() - 1)
	lantern = bool(d.get("lantern", false))
	rod = clampi(int(d.get("rod", 0)), 0, 2)
	boat_owned = bool(d.get("boat", false))
	var kd = d.get("koy", {})
	koy_save = kd if typeof(kd) == TYPE_DICTIONARY else {}
	lvl = clampi(int(d.get("lvl", 1)), 1, ProgS.MAX_LVL)
	xp = maxi(0, int(d.get("xp", 0)))
	gift_day = str(d.get("gift", ""))
	gift_n = maxi(0, int(d.get("giftn", 1)))
	ad_wait = AD_GAP
	bn = maxi(0, int(d.get("bn", 0)))
	var sb = d.get("bounty", {})
	if typeof(sb) == TYPE_DICTIONARY and sb.has("kind"):
		bounty = sb
		# eski ilan çantaya sığmayacak kadar malzeme istiyorsa küçültülür
		if (sb["kind"] == "wood" or sb["kind"] == "stone") and int(sb.get("goal", 0)) > bag_cap():
			bounty = {}
	var sst = d.get("stats", {})
	if typeof(sst) == TYPE_DICTIONARY:
		for k in stats:
			stats[k] = int(sst.get(k, 0))
	var sa = d.get("ach", [])
	if typeof(sa) == TYPE_ARRAY:
		for id in sa:
			ach[str(id)] = true
	inv_prev = {"wood": inv["wood"], "stone": inv["stone"]}
	var sf = d.get("farm", [])
	if typeof(sf) == TYPE_ARRAY:
		farm.load_data(sf)
	house_lv = clampi(int(d.get("house", 1)), 1, 3)
	phouse_node.set_level(house_lv)
	rest_t = float(d.get("rest", 0.0))
	qi = int(d.get("qi", 0))
	if rev < 103 and qi >= 1:
		# 1.0.3: araya iki ev görevi girdi; eski oyuncu kaldığı görevden devam eder
		qi += 1 if qi == 1 else 2
	qi = clampi(qi, 0, QUESTS.size())
	qc = float(d.get("qc", 0.0))
	player.wp = _weapon()
	player.position = Vector2(float(d.get("x", 16.0)), float(d.get("y", 120.0)))
	for r in d.get("removed", []):
		world.removed[Vector2i(int(r[0]), int(r[1]))] = float(r[2])
	var sdg = d.get("dg", {})
	if typeof(sdg) == TYPE_DICTIONARY:
		for k in ["key", "door", "boss", "chest"]:
			dg[k] = bool(sdg.get(k, false))
		dg["kills"] = int(sdg.get("kills", 1 if dg["boss"] else 0))
		dg["depth"] = maxi(1, int(sdg.get("depth", 2 if dg["boss"] else 1)))
	world.play_time = play_time


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if player != null and state == "play":
			save_game()
			if what != NOTIFICATION_WM_CLOSE_REQUEST:
				set_paused(true)


# ============================================================ balık, tarla, çanta, üretim
func on_fish_caught(f: String) -> void:
	if cq_kind() == "fish":
		qc += 1.0
	stats["fish"] += 1
	if f == "altin":
		stats["gold_fish"] += 1
	add_xp(30 if f == "altin" else 6)
	save_game()


func _plot_action(i: int) -> void:
	match farm.label(i):
		"Ek":
			var have_s: Array = []
			for c in FarmS.CORDER:
				if int(inv["seed_" + str(c)]) > 0:
					have_s.append(str(c))
			if have_s.is_empty():
				toast("Tohumun yok · Latif'ten al")
				return
			if have_s.size() == 1:
				farm.plant(i, have_s[0])
				return
			var opts: Array = []
			for c in have_s:
				var cc: String = c
				opts.append({"l": "%s (%d tohum, %d günde)" % [str(FarmS.CROPS[cc]["n"]), int(inv["seed_" + cc]), int(FarmS.CROPS[cc]["days"])], "f": Callable(farm, "plant").bind(i, cc)})
			opts.append({"l": "Vazgeç"})
			open_dialog("Ne ekelim?", "Bir tohum seç. Her gün sularsan bir gün büyür; yağmur da sular.", opts)
		"Sula":
			farm.water(i)
		"Topla":
			if bag_full(str(farm.plots[i]["c"])):
				_say_full(str(farm.plots[i]["c"]), player.position + Vector2(0, -44))
				return
			var n: int = farm.harvest(i)
			if cq_kind() == "harvest":
				qc += float(n)
			stats["harvest"] += n
			add_xp(3 * n)
			save_game()
		_:
			toast("Sulandı · yarın büyüyecek")


func open_bag(home: bool, tab: int) -> void:
	if dialog != null or shop != null or state != "play" or trans != null or sleep_fx != null:
		return
	shop = {"mode": "bag", "tab": tab, "home": home, "t0": real_time, "msg": "", "msg_t": 0.0, "msg_c": Color("6ff08a")}
	_release_input()
	haptic(8)


## Elde kaç tane var ("fish" bütün balıklar)
func have(k: String) -> int:
	if k == "fish":
		var n := 0
		for f in FishS.ORDER:
			n += int(inv["fish_" + str(f)])
		return n
	return int(inv.get(k, 0))


func can_craft(i: int) -> bool:
	var R: Dictionary = RECIPES[i]
	var nd: Dictionary = R["need"]
	for k in nd:
		if have(str(k)) < int(nd[k]):
			return false
	return true


func craft(i: int) -> void:
	var R: Dictionary = RECIPES[i]
	var id: String = R["id"]
	if not shop.get("home", false):
		_shop_msg("Üretim evindeki masada yapılır", Color("ffd25e"))
		return
	if id == "olta2" and rod < 1:
		_shop_msg("Önce Latif'ten olta al", Color("ffd25e"))
		return
	if id == "olta2" and rod >= 2:
		return
	if not can_craft(i) and ads_ok():
		_short_craft(i)
		return
	if not can_craft(i):
		_shop_msg("Malzeme eksik", Color("ff7b8a"))
		snd.play("tik", null, 0.0, 0.0)
		haptic(30)
		return
	var nd: Dictionary = R["need"]
	for k in nd:
		var key: String = k
		var n: int = nd[k]
		if key == "fish":
			for f in FishS.ORDER:
				var fk: String = "fish_" + str(f)
				var take: int = mini(n, int(inv[fk]))
				inv[fk] -= take
				n -= take
				if n <= 0:
					break
		else:
			inv[key] -= n
	if id == "olta2":
		rod = 2
	else:
		inv[id] += 1
	snd.play("uretim", null, 0.0, 0.05)
	haptic(25)
	stats["crafts"] += 1
	add_xp(5)
	_shop_msg("%s yapıldı!" % str(R["n"]), Color("6ff08a"))
	save_game()


func use_item(id: String) -> void:
	if int(inv.get(id, 0)) <= 0:
		return
	if (id == "iksir" or id == "izgara") and hp >= max_hp:
		_shop_msg("Canın zaten dolu", Color("ffd25e"))
		return
	match id:
		"iksir":
			hp = max_hp
		"izgara":
			hp = mini(max_hp, hp + 4)
		"corba":
			hp = max_hp
			rest_t = maxf(rest_t, 90.0)
		"turta":
			pow_t = 120.0
	inv[id] -= 1
	snd.play("ye", null, 0.0, 0.1)
	haptic(12)
	fx.burst(player.position + Vector2(0, -14), Color("ff7b8a") if id != "turta" else Color("ffb347"), 10)
	var msg := "Afiyet olsun!"
	if id == "turta":
		msg = "+2 hasar, 2 dakika"
	elif id == "corba":
		msg = "Can doldu, hız arttı"
	_shop_msg(msg, Color("6ff08a"))


# ============================================================ Kadim Mağara (zindan)
func _ask_cave() -> void:
	var txt := "Kayaların arasından soğuk bir rüzgâr esiyor. Derinlerden ağır bir homurtu geliyor…\n\nİçeride kapıları kilitlenen odalar ve diken tuzakları var. Canın azalırsa böğürtlen ye."
	if int(dg["depth"]) > 1:
		txt = I18N.t("Mağaranın %d. katına inen yol açık. Her kat bir öncekinden daha tehlikeli; ödüller de daha büyük." % int(dg["depth"]))
	var go: Array = [{"l": "Gir", "f": enter_dungeon}, {"l": "Vazgeç"}]
	var opts := go.duplicate()
	if ads_ok():
		opts.insert(1, {"l": "Reklam izle: 1 Şifa İksiri", "f": watch_ad.bind(_give.bind({"iksir": 1}), "1 Şifa İksiri kazandın. Mağarada zorlanınca çantandan kullan.", go)})
	open_dialog("Kadim Mağara", txt, opts)


## Karararak geçiş: ekran kararınca f çağrılır
func start_trans(f: Callable) -> void:
	trans = {"t": 0.0, "f": f, "done": false}
	_release_input()


func _update_trans(dt: float) -> void:
	trans["t"] += dt
	if not trans["done"] and trans["t"] >= 0.42:
		trans["done"] = true
		var f: Callable = trans["f"]
		f.call()
	if trans["t"] >= 1.05:
		trans = null


func enter_dungeon() -> void:
	if in_dungeon or trans != null:
		return
	snd.play("portal", null, -5.0, 0.0)
	start_trans(_do_enter)


func _do_enter() -> void:
	_clear_actors()
	if dg["boss"]:
		# önceki kat bitti: yeni, daha derin kat için kapılar ve sandıklar yeniden kapalı
		for k in ["key", "door", "boss", "chest"]:
			dg[k] = false
	in_dungeon = true
	boss_bonus = 0
	offer = ""
	terrain_layer.visible = false
	life.visible = false
	life.birds.clear()
	life.flies.clear()
	life.leaves.clear()
	life.fish.clear()
	dungeon = DungeonS.new()
	dungeon.main = self
	dungeon.build()
	dunya.add_child(dungeon)
	player.position = dungeon.start_pos()
	player.dir = -PI / 2.0
	_snap_cam()
	toast("Kadim Mağara")
	save_game()


func leave_dungeon() -> void:
	if not in_dungeon or trans != null:
		return
	snd.play("portal", null, -3.0, 0.0)
	start_trans(_do_leave)


func _do_leave() -> void:
	_exit_dungeon_now()
	set_offer("gecis")
	player.position = world.cave + Vector2(0, 40)
	player.dir = PI / 2.0
	_snap_cam()
	_update_chunks(true, player.position)
	save_game()


func _exit_dungeon_now() -> void:
	_clear_actors()
	if dungeon != null:
		dungeon.teardown()
		dungeon = null
	in_dungeon = false
	terrain_layer.visible = true
	life.visible = true
	shake = 0.0
	last_zone = -1
	guide = {}
	guide_t = 0.0


func _clear_actors() -> void:
	if fishing != null:
		fishing.cancel("")
	for e in enemies:
		e.queue_free()
	enemies.clear()
	for it in items:
		it.queue_free()
	items.clear()
	kb = Vector2.ZERO
	hit_t = 0.0


func _snap_cam() -> void:
	cam.position = player.position + Vector2(0, -10)
	cam.reset_smoothing()


# ============================================================ duraklatma ve ayarlar
func set_paused(v: bool) -> void:
	if v and (dialog != null or shop != null or map_open or sleep_fx != null or trans != null or player.dying > 0.0 or state != "play"):
		return
	paused = v
	if v:
		paused_at = real_time
		hud.wake()
		hud.pause_page = "main"
		save_t = minf(save_t, 0.6)   # kayıt menü açıldıktan hemen sonra: açılış takılmasın
	_release_input()


func set_gfx(level: int) -> void:
	gfx = clampi(level, 0, 2)
	apply_gfx()
	save_settings()


## Dünyanın çizim çözünürlüğü: Düşük grafikte ve FPS düşük kalınca azalır, yazılar hep keskin kalır
func _apply_scale() -> void:
	var sc: float = (0.72 if gfx == 0 else 1.0) * float([1.0, 0.72, 0.6][auto_lv])
	sc = maxf(sc, 0.58)
	var full := sc > 0.99
	if not full:
		if dunya_vp == null:
			dunya_vp = SubViewport.new()
			dunya_vp.disable_3d = true
			dunya_vp.gui_disable_input = true
			dunya_vp.size_2d_override_stretch = true
			dunya_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(dunya_vp)
			var cl := CanvasLayer.new()
			cl.layer = -10
			add_child(cl)
			dunya_rect = TextureRect.new()
			dunya_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dunya_rect.texture = dunya_vp.get_texture()
			dunya_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			dunya_rect.stretch_mode = TextureRect.STRETCH_SCALE
			dunya_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			cl.add_child(dunya_rect)
		var v := get_viewport_rect().size
		var px := Vector2(get_window().size)
		dunya_vp.size = Vector2i(maxi(64, roundi(px.x * sc)), maxi(64, roundi(px.y * sc)))
		dunya_vp.size_2d_override = Vector2i(roundi(v.x), roundi(v.y))
	if dunya_rect != null:
		dunya_rect.visible = not full
	dunya_sc = sc
	var host: Node = self if full else dunya_vp
	if dunya.get_parent() != host:
		dunya.get_parent().remove_child(dunya)
		host.add_child(dunya)
		if full:
			move_child(dunya, 0)
		cam.make_current()
		cam.reset_smoothing()
		zemin.all_dirty()


## Üç saniyede bir bakar: FPS düşük kalırsa çözünürlüğü biraz azaltır, uzun süre iyiyse geri verir
func _auto_quality() -> void:
	var now := Time.get_ticks_msec()
	var calm: bool = state != "play" or paused or map_open or dialog != null or shop != null or trans != null or sleep_fx != null or (ads != null and ads.showing)
	if not auto_on or calm or auto_t == 0 or now - auto_t > 6000:
		auto_t = now
		auto_n = 0
		return
	auto_n += 1
	if now - auto_t < 3000:
		return
	var sec := (now - auto_t) / 1000.0
	var fps := auto_n / sec
	auto_t = now
	auto_n = 0
	var want := 30.0 if battery else 60.0
	if fps < want * 0.83:
		auto_low += 1
		auto_ok = 0.0
		if auto_low >= 2 and auto_lv < 2:
			auto_low = 0
			auto_lv += 1
			_apply_auto()
	else:
		auto_low = 0
		auto_ok = auto_ok + sec if fps > want * 0.95 else 0.0
		if auto_lv > 0 and auto_ok > auto_need:
			auto_ok = 0.0
			auto_need = minf(auto_need * 2.0, 600.0)     # sık sık gidip gelmesin
			auto_lv -= 1
			_apply_auto()


func _apply_auto() -> void:
	post_rect.visible = gfx == 2 and auto_lv == 0
	_apply_scale()


func apply_gfx() -> void:
	get_viewport().msaa_2d = Viewport.MSAA_DISABLED
	if shader_mat == null:
		return
	shader_mat.set_shader_parameter("quality", gfx)
	live_mat.set_shader_parameter("quality", gfx)
	dry_mat.set_shader_parameter("quality", gfx)
	zemin.set_res(384 if gfx == 0 else 512)
	zemin.all_dirty()
	_apply_scale()
	fx.mul = [0.4, 0.7, 1.0][gfx]
	ground_fx.mul = fx.mul
	post_rect.visible = gfx == 2 and auto_lv == 0
	vign_rect.visible = false
	for k in chunks:
		for p in chunks[k]["props"]:
			if is_instance_valid(p) and not p.opened:
				p.material = _sprite_mat_for(p.kind)
				p.shadow.material = shadow_sway_mat if (gfx > 0 and (p.kind == 1 or p.kind == 2 or p.kind == 8)) else shadow_mat


func save_settings() -> void:
	var f := FileAccess.open(SET_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"gfx": gfx, "vib": vib_on, "fps": show_fps, "guide": guide_on, "mus": music_vol, "sfx": sfx_vol,
			"bat": battery, "lang": lang,
			"tips": tips.save_list() if tips != null else tips_saved}))


func _load_settings() -> void:
	if not FileAccess.file_exists(SET_PATH):
		return
	var f := FileAccess.open(SET_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	gfx = clampi(int(d.get("gfx", 1)), 0, 2)
	vib_on = bool(d.get("vib", true))
	show_fps = bool(d.get("fps", false))
	guide_on = bool(d.get("guide", true))
	battery = bool(d.get("bat", false))
	lang = str(d.get("lang", ""))
	if lang != "tr" and lang != "en":
		lang = "tr" if OS.get_locale_language() == "tr" else "en"
	I18N.set_lang(lang)
	music_vol = clampf(float(d.get("mus", 0.7)), 0.0, 1.0)
	sfx_vol = clampf(float(d.get("sfx", 0.85)), 0.0, 1.0)
	tips_saved = d.get("tips", [])


func set_music_vol(v: float) -> void:
	music_vol = clampf(v, 0.0, 1.0)
	snd.apply_volumes()
	save_settings()


func set_sfx_vol(v: float) -> void:
	sfx_vol = clampf(v, 0.0, 1.0)
	snd.apply_volumes()
	snd.ui()
	save_settings()


# ============================================================ yağmur (ekran katmanı)
class Rain:
	extends Node2D
	## Damlalar her karede yeniden çizilmez: üç katman bir kez çizilir, sonra yalnızca kaydırılır.
	const SLANT := 0.18
	var main
	var size := Vector2.ZERO
	var mul := -1.0
	var layers: Array = []

	func _ready() -> void:
		visible = false
		for i in 3:
			var l := Layer.new()
			l.i = i
			layers.append(l)
			add_child(l)

	func _process(_dt: float) -> void:
		visible = main.rain > 0.02 and main.state != "loading" and main.fx != null and not main.in_dungeon
		if not visible:
			return
		var v := get_viewport_rect().size
		if v != size or main.fx.mul != mul:
			size = v
			mul = main.fx.mul
			for l in layers:
				l.queue_redraw()
		var r: float = main.rain
		var th := size.y + 40.0
		for l in layers:
			var s := fposmod(main.real_time * (920.0 + 210.0 * l.i), th)
			l.position = Vector2(s * SLANT, s - 20.0)
			l.modulate.a = 0.42 * r * clampf(r * 3.0 - l.i, 0.0, 1.0)

	class Layer:
		extends Node2D
		const SL := 0.18   # SLANT ile aynı
		var i := 0

		func _draw() -> void:
			var P = get_parent()
			var th: float = P.size.y + 40.0
			var ex: float = th * SL
			var w: float = P.size.x + ex * 2.0
			var n := int(57.0 * (0.5 + P.mul * 0.5) * w / maxf(P.size.x, 1.0))
			var pts := PackedVector2Array()
			for k in n:
				var h1 := fposmod(sin((k + i * 211) * 12.9898) * 43758.5453, 1.0)
				var h2 := fposmod(sin((k + i * 211) * 78.233) * 12345.678, 1.0)
				var p := Vector2(h1 * w - ex, h2 * th)
				var d := Vector2(SL, 1.0) * (12.0 + h2 * 10.0)
				pts.append(p)
				pts.append(p - d)
				# bir ekran boyu yukarıdaki eşi: kayarken boşluk kalmaz
				var q := p - Vector2(ex, th)
				pts.append(q)
				pts.append(q - d)
			if pts.size() > 0:
				draw_multiline(pts, Color(0.8, 0.86, 0.95), 1.2)
