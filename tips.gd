extends Node
## Öğretici: yeni oyuncuya sırayla kısa ipuçları gösterir (her biri bir kez).
## Koşulları kendisi izler; balonu hud.gd çizer. Görülenler ayarlarla birlikte saklanır.

## t metin, to işaret edilen yer (joy, act, atk, eat, bag, map, quest ya da boş), d en uzun süre
const TIPS := {
	"move": {"t": "Ekranın sol yarısına basılı tut ve sürükle: yürürsün.", "to": "joy", "d": 16.0},
	"act": {"t": "Yeşil düğme: konuş, aç, topla, gir. Yakınında bir şey olunca yazısı değişir.", "to": "act", "d": 10.0},
	"attack": {"t": "Kırmızı düğme: vur. Ağaçtan odun, kayadan taş toplarsın. Çok vurursan yorulursun.", "to": "atk", "d": 14.0},
	"quest": {"t": "Sol üstte görevin yazar. Sarı ok seni hedefe götürür.", "to": "quest", "d": 8.0},
	"map": {"t": "Mini haritaya dokun: büyük harita açılır.", "to": "map", "d": 9.0},
	"bag": {"t": "Çanta: topladığın her şey burada. Dolunca Latif'ten büyüğünü al.", "to": "bag", "d": 8.0},
	"eat": {"t": "Canın azaldı! Ye düğmesiyle böğürtlen ye.", "to": "eat", "d": 8.0},
	"night": {"t": "Gece oldu: mor gölgeler çıkar. Akşam evinde uyuyabilirsin.", "to": "", "d": 8.0},
	"dungeon": {"t": "Bir odaya girince parmaklıklar iner; hepsini yenince açılır. Küpleri kır!", "to": "", "d": 8.0},
	"boss": {"t": "Yerdeki kırmızı çemberlerden uzak dur: saldırı oraya iner.", "to": "", "d": 6.0},
	"fish": {"t": "Olta aldın! Su kenarına git, yeşil düğme \"Balık tut\" olur.", "to": "act", "d": 9.0},
	"farm": {"t": "Tohum aldın! Evinin sağındaki tarlaya ek ve her gün sula.", "to": "", "d": 9.0},
	"danger": {"t": "Canavarın önünde kırmızı iz görürsen kaç: saldırı oraya geliyor!", "to": "", "d": 7.0},
	"boat": {"t": "Kayığın var! Suya doğru yürü, kendiliğinden binersin; derin sulara açılabilirsin.", "to": "", "d": 9.0},
}
const BASIC := ["move", "act", "attack", "quest", "map", "bag"]

var main
var done := {}
var cur := ""
var t := 0.0
var wait := 2.5
var start_pos := Vector2.ZERO
var wood0 := 0
var played := 0.0


func setup(saved, veteran: bool) -> void:
	if typeof(saved) == TYPE_ARRAY:
		for id in saved:
			done[str(id)] = true
	if veteran:
		for id in BASIC:
			done[id] = true


func save_list() -> Array:
	return done.keys()


func text() -> String:
	return str(TIPS[cur]["t"]) if cur != "" else ""


func target() -> String:
	return str(TIPS[cur]["to"]) if cur != "" else ""


func dismiss() -> void:
	if cur != "":
		_finish()


func _finish() -> void:
	done[cur] = true
	cur = ""
	wait = 1.2
	main.save_settings()


func update(dt: float, overlay: bool) -> void:
	if main.state != "play" or main.player == null:
		return
	if cur != "":
		if _met(cur):
			_finish()
			return
		if not overlay:
			t += dt
			if t > float(TIPS[cur]["d"]):
				_finish()
		return
	if overlay:
		return
	played += dt
	wait -= dt
	if wait > 0.0:
		return
	var nx := _next()
	if nx != "":
		cur = nx
		t = 0.0
		start_pos = main.player.position
		wood0 = int(main.inv["wood"]) + int(main.inv["stone"])


func _has(id: String) -> bool:
	return done.has(id)


func _next() -> String:
	var M = main
	if M.in_dungeon:
		if not _has("boss") and M.dungeon != null and M.dungeon.boss_state == "fight":
			return "boss"
		if not _has("dungeon"):
			return "dungeon"
		return ""
	if not _has("move"):
		return "move"
	if not _has("act") and M.find_interact() != null:
		return "act"
	if not _has("attack"):
		return "attack"
	if not _has("quest") and M.qi < M.QL.size():
		return "quest"
	if not _has("map") and played > 20.0:
		return "map"
	if not _has("eat") and M.hp * 2 <= M.max_hp and int(M.inv["berry"]) > 0:
		return "eat"
	if not _has("danger"):
		for e in M.enemies:
			if e.st == "wind" and e.position.distance_to(M.player.position) < 220.0:
				return "danger"
	if not _has("night") and M.darkness() > 0.35:
		return "night"
	if not _has("bag") and played > 60.0:
		return "bag"
	if not _has("boat") and M.boat_owned:
		return "boat"
	if not _has("fish") and M.rod > 0:
		return "fish"
	if not _has("farm") and int(M.inv["seed_havuc"]) + int(M.inv["seed_misir"]) + int(M.inv["seed_kabak"]) > 0:
		return "farm"
	return ""


## İpucu kendiliğinden tamamlandı mı?
func _met(id: String) -> bool:
	var M = main
	match id:
		"move":
			return M.player.position.distance_to(start_pos) > 140.0
		"act":
			return t > 1.0 and (M.dialog != null or M.shop != null)
		"attack":
			return int(M.inv["wood"]) + int(M.inv["stone"]) > wood0
		"map":
			return M.map_open
		"bag":
			return M.shop != null and M.shop.get("mode", "") == "bag"
		"eat":
			return M.hp * 2 > M.max_hp or int(M.inv["berry"]) <= 0
		"boss":
			return M.dungeon == null or M.dungeon.boss_state != "fight"
	return false
