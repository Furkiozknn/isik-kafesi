extends Control
## Market ekranı: kaydırılan ürün kartları. Kurallar logic/market.gd içinde; burada yalnız görünüm ve düğmeler var.
## Kartlar bir kez kurulur, alışverişte yalnız yazıları yenilenir (odak ve kaydırma yeri korunur).

const Market = preload("res://logic/market.gd")
const P = preload("res://view/palet.gd")

const PRIZMA := Color("#c9a4ff")
const EKSIK := Color("#ffb27a")            # kilit ve eksik nedeni
const KADEME_RENK := {"s": Color("#8b86b8"), "n": Color("#4b8df0"), "a": Color("#ffd84a"), "e": Color("#c86bff")}
const KADEME_NOT := {"s": "erken açılır", "n": "seviye atladıkça açılır", "a": "en gösterişlileri", "e": "parayla alınmaz, başarıyla açılır"}
const PARA := {"k": "kıvılcım", "p": "prizma"}

var main
var hud
var panel: PanelContainer
var liste: ScrollContainer
var kivilcim_l: Label
var prizma_l: Label
var seviye_l: Label
var sonraki_l: Label
var cubuk: ProgressBar
var kapat_b: Button
var kartlar := {}                          # kimlik -> {ad, durum, neden, al, sec, ikon, kilitli}


func kur(p_main, p_hud) -> void:
	main = p_main
	hud = p_hud
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	panel = PanelContainer.new()
	panel.position = Vector2(50, 20)
	panel.custom_minimum_size = Vector2(1180, 680)
	panel.size = panel.custom_minimum_size
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(_baslik())
	liste = ScrollContainer.new()
	liste.size_flags_vertical = Control.SIZE_EXPAND_FILL
	liste.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	liste.follow_focus = true
	liste.scroll_deadzone = 14
	v.add_child(liste)
	var ic := VBoxContainer.new()
	ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.add_theme_constant_override("separation", 8)
	liste.add_child(ic)
	ic.add_child(_kademeler())
	for g: Dictionary in Market.GRUPLAR:
		ic.add_child(hud._label(g.ad, 24, P.OYUNCU))
		if g["not"] != "":
			ic.add_child(_satir(g["not"], 15, P.YAZI_SOLUK))
		var izgara := GridContainer.new()
		izgara.columns = 3
		izgara.add_theme_constant_override("h_separation", 12)
		izgara.add_theme_constant_override("v_separation", 12)
		ic.add_child(izgara)
		for u: Dictionary in Market.URUNLER:
			if u.grup == g.id:
				izgara.add_child(_kart(u))
		ic.add_child(hud._spacer(8))
	ic.add_child(_satir("Her öldürme 1, geçtiğin her dalga 2 kıvılcım verir; Rahat modda yarısı.", 15, P.YAZI_SOLUK))
	ic.add_child(_satir("Yendiğin her patron 1, 5. dalgadan sonra kırdığın rekor 1 prizma verir. Düelloda kazanç yoktur.", 15, P.YAZI_SOLUK))


func _baslik() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.add_child(hud._label("MARKET", 32, P.OYUNCU_CEKIRDEK))
	kivilcim_l = hud._label("", 20, P.ALTIN)
	h.add_child(kivilcim_l)
	prizma_l = hud._label("", 20, PRIZMA)
	h.add_child(prizma_l)
	seviye_l = hud._label("", 20, P.OYUNCU)
	h.add_child(seviye_l)
	cubuk = ProgressBar.new()
	cubuk.show_percentage = false
	cubuk.max_value = 1.0
	cubuk.step = 0.001
	cubuk.custom_minimum_size = Vector2(60, 10)
	cubuk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cubuk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cubuk.add_theme_stylebox_override("background", _duz(Color(P.OYUNCU, 0.16)))
	cubuk.add_theme_stylebox_override("fill", _duz(P.OYUNCU))
	h.add_child(cubuk)
	sonraki_l = hud._label("", 15, P.YAZI_SOLUK)
	h.add_child(sonraki_l)
	kapat_b = hud._button("Kapat (Esc)", func() -> void: main.market_kapat())
	kapat_b.custom_minimum_size = Vector2(140, 44)
	h.add_child(kapat_b)
	return h


## Kademe açıklaması: dört rozet ve ne demek oldukları.
func _kademeler() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for kd: String in Market.KADEME:
		h.add_child(_rozet(kd))
		h.add_child(hud._label(KADEME_NOT[kd], 15, P.YAZI_SOLUK))
		var ara := Control.new()
		ara.custom_minimum_size = Vector2(10, 0)
		h.add_child(ara)
	return h


func _rozet(kd: String) -> PanelContainer:
	var k := PanelContainer.new()
	var c: Color = KADEME_RENK[kd]
	var b := _duz(c if kd != "s" else Color("#3a3560"))
	b.content_margin_left = 8.0
	b.content_margin_right = 8.0
	b.content_margin_top = 1.0
	b.content_margin_bottom = 1.0
	k.add_theme_stylebox_override("panel", b)
	k.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label = hud._label(Market.KADEME[kd], 14, P.YAZI if kd == "s" else P.GOLGE)
	l.add_theme_constant_override("outline_size", 0)
	k.add_child(l)
	return k


func _duz(c: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(4)
	return b


func _satir(metin: String, boy: int, renk: Color) -> Label:
	var l: Label = hud._label(metin, boy, renk)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _kart(u: Dictionary) -> PanelContainer:
	var k := PanelContainer.new()
	k.custom_minimum_size = Vector2(350, 0)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.mouse_filter = Control.MOUSE_FILTER_PASS          # parmakla kaydırma listeye geçsin
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	k.add_child(v)
	var ust := HBoxContainer.new()
	ust.add_theme_constant_override("separation", 12)
	v.add_child(ust)
	var ikon := Control.new()
	ikon.custom_minimum_size = Vector2(46, 46)
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ikon.draw.connect(_ikon_ciz.bind(ikon, u))
	ust.add_child(ikon)
	var yazi := VBoxContainer.new()
	yazi.add_theme_constant_override("separation", 0)
	yazi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ust.add_child(yazi)
	var ad: Label = hud._label(u.ad, 19)
	yazi.add_child(ad)
	var durum: Label = hud._label("", 14, P.YAZI_SOLUK)
	yazi.add_child(durum)
	ust.add_child(_rozet(u.get("kd", "s")))
	v.add_child(_satir(u.acik, 15, P.YAZI))
	var bosluk := Control.new()                             # düğmeler aynı satırda dipte dursun
	bosluk.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bosluk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(bosluk)
	var neden := _satir("", 15, EKSIK)
	v.add_child(neden)
	var al: Button = _dugme(func() -> void: _bas(u))
	v.add_child(al)
	var sec: Button = null
	if u.tur == "stok":
		sec = _dugme(func() -> void:
			Market.ac_kapa(main.save, u.id)
			_degisti("ui"))
		v.add_child(sec)
	kartlar[u.id] = {"kok": k, "ad": ad, "durum": durum, "neden": neden, "al": al, "sec": sec, "ikon": ikon, "kilitli": false}
	return k


func _dugme(cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 40)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(cb)
	return b


func _bas(u: Dictionary) -> void:
	if Market.durum(main.save, u.id).dolu:
		if Market.tak(main.save, u.id):
			_degisti("ui")
	elif Market.al(main.save, u.id):
		_degisti("upgrade")


func _degisti(ses: String) -> void:
	if main.audio != null:
		main.audio.play(ses)
	main.kaydet()
	main.renkler()
	yenile()


func fiyat_yazi(f: Dictionary) -> String:
	var s := PackedStringArray()
	for p in f:
		s.append("%d %s" % [int(f[p]), PARA[p]])
	return " + ".join(s)


func yenile() -> void:
	var d: Dictionary = main.save
	var sv := Market.seviye(d)
	var alt := Market.esik(sv)
	var ust := Market.esik(sv + 1)
	kivilcim_l.text = "%d kıvılcım" % int(d.kivilcim)
	prizma_l.text = "%d prizma" % int(d.prizma)
	seviye_l.text = "Parlaklık %d" % sv
	cubuk.value = float(int(d.toplam) - alt) / float(ust - alt)
	sonraki_l.text = "sonrakine %d" % (ust - int(d.toplam))
	for u: Dictionary in Market.URUNLER:
		var k: Dictionary = kartlar[u.id]
		var s := Market.durum(d, u.id)
		k.kilitli = s.kilit or s.kosul > 0
		k.ad.add_theme_color_override("font_color", P.YAZI_SOLUK if k.kilitli else P.YAZI)
		match str(u.tur):
			"kademe": k.durum.text = "Kademe %d/%d" % [s.n, s.max]
			"stok": k.durum.text = "Stok %d/%d" % [s.n, s.max]
			_: k.durum.text = "Senin" if s.n > 0 else "Bir kez alınır"
		var neden := ""
		if s.kilit:
			neden = "Parlaklık %d gerekir, seninki %d" % [s.gerek, sv]
		elif s.kosul > 0:
			neden = "%d. dalgaya ulaşman gerekir" % s.kosul
		elif not s.dolu and not s.eksik.is_empty():
			neden = "Eksik: " + fiyat_yazi(s.eksik)
		k.neden.text = neden
		k.neden.visible = neden != ""
		var takili: bool = u.has("yer") and d.market.tak.get(u.yer, "") == u.id
		if not s.dolu:
			k.al.text = fiyat_yazi(s.fiyat) if not s.fiyat.is_empty() else ("Kilitli" if k.kilitli else "Al")
			k.al.disabled = not s.alinir
		elif u.has("yer"):
			k.al.text = "Kullanılıyor" if takili else "Kullan"
			k.al.disabled = false
		else:
			k.al.text = "Stok dolu" if u.tur == "stok" else "Tamamlandı"
			k.al.disabled = true
		if k.sec != null:
			k.sec.visible = s.n > 0
			k.sec.text = "Sıradaki koşuda: kapalı" if d.market.kapali.has(u.id) else "Sıradaki koşuda: açık"
		var kd: String = u.get("kd", "s")
		var cer: Color = KADEME_RENK[kd]
		var kutu: StyleBoxFlat = hud._box(P.DUGME_UST if takili else P.DUGME, Color(cer, 0.55 if k.kilitli else 1.0), {"s": 1, "n": 2, "a": 3, "e": 3}[kd], 8, 14.0)
		if kd == "e":                                       # efsane: altın dış halka
			kutu.shadow_color = Color(P.ALTIN, 0.75)
			kutu.shadow_size = 3
		k.kok.add_theme_stylebox_override("panel", kutu)
		k.ikon.queue_redraw()


func odakla() -> void:
	liste.scroll_vertical = 0
	kapat_b.grab_focus()


func _draw() -> void:
	draw_rect(Rect2(-400, -400, 2080, 1520), Color(P.GOLGE, 0.82))


# ------------------------------------------------------------------ simgeler (46x46, çizgi)

func _ikon_ciz(c: Control, u: Dictionary) -> void:
	var m := Vector2(23, 23)
	var col := Color(str(u.renk)) if u.has("renk") else P.OYUNCU
	if kartlar[u.id].kilitli:
		col = Color(col, 0.4)
	var par := Color(col, col.a * 0.22)
	match str(u.id):
		"menzil":
			for r in [10.0, 15.0, 20.0]:
				c.draw_arc(Vector2(8, 23), r + 4.0, -0.9, 0.9, 16, Color(col, col.a * (0.4 + r * 0.03)), 2.5, true)
		"sogut":
			for i in 3:
				var a := Vector2.from_angle(PI * i / 3.0) * 18.0
				c.draw_line(m - a, m + a, col, 2.5, true)
				for s in [-1.0, 1.0]:
					for y in [-0.5, 0.5]:
						c.draw_line(m + a * s * 0.62, m + a * s * 0.62 + (a * s).normalized().rotated(y) * 8.0, col, 2.0, true)
		"hucre":
			_kapali(c, [Vector2(23, 4), Vector2(39, 23), Vector2(23, 42), Vector2(7, 23)], col, par)
			c.draw_line(Vector2(16, 23), Vector2(30, 23), col, 3.0)
			c.draw_line(Vector2(23, 16), Vector2(23, 30), col, 3.0)
		"patla":
			var y := []
			for i in 16:
				y.append(m + Vector2.from_angle(TAU * i / 16.0) * (20.0 if i % 2 == 0 else 10.0))
			_kapali(c, y, col, par)
		"yavas":
			c.draw_circle(m, 18.0, par)
			c.draw_arc(m, 18.0, 0.0, TAU, 32, col, 2.5, true)
			c.draw_line(m, m + Vector2(0, -12), col, 2.5, true)
			c.draw_line(m, m + Vector2(8, 5), col, 2.5, true)
		"zar":
			_kapali(c, [Vector2(7, 7), Vector2(39, 7), Vector2(39, 39), Vector2(7, 39)], col, par)
			for q in [Vector2(15, 15), Vector2(31, 15), m, Vector2(15, 31), Vector2(31, 31)]:
				c.draw_circle(q, 3.2, col)
		"son":
			_kapali(c, [Vector2(24, 3), Vector2(34, 17), Vector2(36, 29), Vector2(23, 43), Vector2(10, 30), Vector2(13, 20), Vector2(19, 24)], col, par)
			c.draw_circle(Vector2(23, 32), 4.0, col)
		"yanki":
			c.draw_circle(m, 5.0, col)
			for r in [11.0, 17.0, 22.0]:
				c.draw_arc(m, r, 0.0, TAU, 32, Color(col, col.a * (1.1 - r * 0.035)), 2.2, true)
		"diken":
			c.draw_circle(m, 10.0, par)
			c.draw_arc(m, 10.0, 0.0, TAU, 24, col, 2.5, true)
			for i in 8:
				var a2 := Vector2.from_angle(TAU * i / 8.0)
				c.draw_line(m + a2 * 11.0, m + a2 * 21.0, col, 2.5, true)
		_:
			if u.get("yer", "") == "kafes":
				_kapali(c, [Vector2(6, 6), Vector2(40, 6), Vector2(40, 40), Vector2(6, 40)], col, Color(col, col.a * 0.12))
				c.draw_arc(m, 7.0, 0.0, TAU, 6, col, 2.0, true)
			else:
				c.draw_circle(m, 20.0, par)
				c.draw_arc(m, 14.0, 0.0, TAU, 32, col, 3.0, true)
				_kapali(c, [Vector2(32, 23), Vector2(18, 16), Vector2(22, 23), Vector2(18, 30)], P.OYUNCU_CEKIRDEK if col.a > 0.9 else col, Color(0, 0, 0, 0))
	if kartlar[u.id].kilitli:                               # asma kilit
		c.draw_rect(Rect2(25, 29, 19, 15), P.DUGME)
		c.draw_rect(Rect2(27, 31, 15, 12), EKSIK)
		c.draw_arc(Vector2(34.5, 31), 5.0, PI, TAU, 12, EKSIK, 2.5, true)


func _kapali(c: Control, n: Array, col: Color, dolgu: Color) -> void:
	var p := PackedVector2Array(n)
	if dolgu.a > 0.0:
		c.draw_colored_polygon(p, dolgu)
	p.append(p[0])
	c.draw_polyline(p, col, 2.5, true)
