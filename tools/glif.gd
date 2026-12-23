extends SceneTree
# Web'de sistem yazı tipi yok: arayüz metinlerindeki her karakter varsayılan yazı tipinde var mı?
# Ayrıca oyun sonu ipuçları her düşman türünü kapsıyor mu? Kullanım: godot --headless -s tools/glif.gd
func _init() -> void:
	var f: Font = ThemeDB.fallback_font
	var texts: Array = []
	for path in ["res://main.gd", "res://view/hud.gd", "res://logic/data.gd", "res://logic/market.gd", "res://view/market_ekrani.gd", "res://view/ceviri.gd", "res://view/fx.gd"]:
		var src := FileAccess.get_file_as_string(path)
		var rx := RegEx.new()
		rx.compile("\"([^\"\\\\]|\\\\.)*\"")
		for m in rx.search_all(src):
			texts.append(m.get_string())
	var missing := {}
	for t in texts:
		for i in t.length():
			var c: int = t.unicode_at(i)
			if c >= 32 and not f.has_char(c):
				missing[String.chr(c)] = true
	print("GLIF yazi_tipi=%s metin=%d eksik=%s" % [f.get_font_name(), texts.size(), str(missing.keys())])
	var H = load("res://view/hud.gd")
	var D = load("res://logic/data.gd")
	var lack := []
	for k in (D.ENEMIES.keys() + ["mermi"]):
		if not H.TIPS.has(k):
			lack.append(k)
	print("IPUCU eksik_tur=%s" % str(lack))
	quit()
