extends RefCounted
## Uzun ilerleme: seviye eğrisi, bitmeyen köy ilanları ve başarım listesi.

const MAX_LVL := 60
## Toplam görev: 12 hikâye görevi + 88 ilan = 100
const TOTAL_Q := 100
const BOUNTY_MAX := 88

## Başarımlar: id, n ad, d açıklama (koşullar main.gd içindeki _ach_ok'ta)
const ACH := [
	{"id": "first", "n": "İlk Av", "d": "İlk düşmanını yen"},
	{"id": "hunter", "n": "Avcı", "d": "100 düşman yen"},
	{"id": "legend", "n": "Efsanevi Avcı", "d": "1000 düşman yen"},
	{"id": "elite", "n": "Seçkin Avcı", "d": "10 seçkin düşman yen"},
	{"id": "lumber", "n": "Oduncu", "d": "Toplam 100 odun topla"},
	{"id": "miner", "n": "Madenci", "d": "Toplam 100 taş topla"},
	{"id": "story", "n": "Diyarın Kahramanı", "d": "Muhtar Sabri'nin 12 görevini bitir"},
	{"id": "boss", "n": "Muhafız Avcısı", "d": "Kadim Muhafız'ı yen"},
	{"id": "depth5", "n": "Derinlere", "d": "Mağaranın 5. katına in"},
	{"id": "depth10", "n": "Dipsiz Mağara", "d": "Mağaranın 10. katına in"},
	{"id": "fish1", "n": "İlk Balık", "d": "İlk balığını tut"},
	{"id": "goldfish", "n": "Altın Avcısı", "d": "Altın Balık tut"},
	{"id": "fish50", "n": "Usta Balıkçı", "d": "Toplam 50 balık tut"},
	{"id": "farmer", "n": "Çiftçi", "d": "Toplam 30 ürün hasat et"},
	{"id": "chef", "n": "Aşçı", "d": "Çalışma masasında 10 şey yap"},
	{"id": "mansion", "n": "Konak Sahibi", "d": "Evini en üst seviyeye geliştir"},
	{"id": "rich", "n": "Zengin", "d": "Aynı anda 1000 altının olsun"},
	{"id": "sailor", "n": "Denizci", "d": "Bir kayık al"},
	{"id": "lvl10", "n": "Tecrübeli", "d": "10. seviyeye ulaş"},
	{"id": "lvl30", "n": "Usta Savaşçı", "d": "30. seviyeye ulaş"},
	{"id": "lvl60", "n": "Efsane", "d": "60. seviyeye ulaş"},
	{"id": "bounty10", "n": "Köyün Gururu", "d": "10 köy ilanını tamamla"},
	{"id": "bounty50", "n": "Diyarın Bekçisi", "d": "50 köy ilanını tamamla"},
	{"id": "all100", "n": "Yaşayan Efsane", "d": "100 görevin hepsini bitir"},
	{"id": "days30", "n": "Yerleşik", "d": "30 gün geçir"},
]


## Bir sonraki seviye için gereken XP
static func need(l: int) -> int:
	return int(40.0 * pow(float(l), 1.45))


## n. köy ilanı (aynı n her zaman aynı ilanı verir). "go" ilanında hedef noktayı main.gd ekler.
static func bounty(n: int, lvl: int, cap: int = 9999) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9137 + n * 7919
	var kinds: Array = ["slime", "golem", "shadow", "wood", "stone", "fish", "harvest", "go", "boar"]
	if lvl >= 8:
		kinds.append("elite")
	var k: String = kinds[rng.randi() % kinds.size()]
	if n % 5 == 4:
		k = "boss"
	var g := 1
	var t := ""
	var d := ""
	match k:
		"slime":
			g = mini(6 + n, 60)
			t = "İlan: Balçık Avı"
			d = "Balçıklar yine tarlalara dadandı. %d balçık yen." % g
		"boar":
			g = mini(3 + n / 3, 25)
			t = "İlan: Domuz Sürüsü"
			d = "Yaban domuzları ekinleri eziyor. %d yaban domuzu yen." % g
		"golem":
			g = mini(3 + n / 3, 25)
			t = "İlan: Taş Devler"
			d = "Tepelerdeki golemler yolları kapatıyor. %d taş golem yen." % g
		"shadow":
			g = mini(4 + n / 2, 40)
			t = "İlan: Gece Nöbeti"
			d = "Gölgeler köye yaklaşıyor. Gece dışarı çık ve %d gölge yen." % g
		"wood":
			g = mini(mini(12 + 2 * n, 150), cap)
			t = "İlan: Kış Hazırlığı"
			d = "Köyün kış için oduna ihtiyacı var. %d odun getir." % g
		"stone":
			g = mini(mini(10 + 2 * n, 120), cap)
			t = "İlan: Yeni Duvarlar"
			d = "Köyün duvarlarını onarmak için %d taş getir." % g
		"fish":
			g = mini(3 + n / 3, 25)
			t = "İlan: Balık Şöleni"
			d = "Akşam şöleni için %d balık tut." % g
		"harvest":
			g = mini(4 + n / 2, 40)
			t = "İlan: Bereket"
			d = "Köy ambarı boşaldı. Tarlandan %d ürün hasat et." % g
		"elite":
			g = mini(1 + n / 6, 12)
			t = "İlan: Seçkin Yaratıklar"
			d = "Parlayan, güçlü yaratıklar görüldü. %d seçkin düşman yen." % g
		"go":
			g = 1
			t = "İlan: Uzak Diyar"
			d = "Haritada işaretli uzak yere git, sonra bana dön."
		"boss":
			g = 1
			t = "İlan: Mağaranın Derinlikleri"
			d = "Kadim Mağara'ya in ve Muhafız'ı bir kez daha yen."
	var coin := 30 + n * 10
	var xpv := 60 + n * 20
	if n == BOUNTY_MAX - 1:
		# 100. görev: büyük final
		k = "boss"
		g = 1
		t = "İlan: Diyarın Efsanesi"
		d = "Bu, diyarın son görevi! Kadim Mağara'nın derinliklerine in ve Muhafız'ı son kez yen."
		coin = 2000
		xpv = 6000
	return {"t": t, "kind": k, "goal": g, "d": d, "coin": coin, "xp": xpv, "n": n}
