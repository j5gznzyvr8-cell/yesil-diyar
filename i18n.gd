extends RefCounted
## Dil katmanı. Oyundaki bütün yazılar Türkçe yazılır; İngilizce seçiliyse ekrana çizilmeden
## hemen önce lang_en.gd sözlüğünden çevrilir. Sayı içeren yazılar için sayılar "#" yapılarak
## aranır ("Gün 12" → "Gün #" → "Day #" → "Day 12"). Sonuçlar önbellekte tutulur.

const EnS = preload("res://lang_en.gd")

static var lang := "tr"
static var cache := {}
static var rx: RegEx


static func set_lang(l: String) -> void:
	lang = "en" if l == "en" else "tr"
	cache.clear()


static func t(s: String) -> String:
	if lang == "tr" or s == "":
		return s
	if cache.has(s):
		return cache[s]
	var out := s
	var D: Dictionary = EnS.EN
	if D.has(s):
		out = D[s]
	else:
		if rx == null:
			rx = RegEx.new()
			rx.compile("\\d+")
		var ms := rx.search_all(s)
		if ms.size() > 0:
			var key := rx.sub(s, "#", true)
			if D.has(key):
				var tpl: String = D[key]
				var parts := tpl.split("#")
				var res := parts[0]
				for i in range(1, parts.size()):
					var num: String = ms[i - 1].get_string() if i - 1 < ms.size() else ""
					res += num + parts[i]
				out = res
	if cache.size() > 4000:
		cache.clear()
	cache[s] = out
	return out
