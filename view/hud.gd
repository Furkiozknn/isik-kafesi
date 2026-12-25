extends Control
## Arayüz: yan paneller (skor, çarpan, rekor, dalga | can, atılma, savuşturma, güçler) ve ortadaki ekranlar
## (menü, duraklatma, güç seçimi, oyun sonu). Düğmeler odaklanabilir: klavye/oyun kolu ile gezilir.

const D = preload("res://logic/data.gd")
const P = preload("res://view/palet.gd")
const Market = preload("res://logic/market.gd")
const CEP_ADI := {"patla": "Işık patlaması (F)", "yavas": "Yavaş an (Q)", "zar": "Güç zarı", "son": "Son kıvılcım"}

const DOKUN_ALT := 402.0          # dokunmatikte Savuştur düğmesinin üstü: güç adları buraya sığar

const CYAN := P.OYUNCU
const GOLD := P.ALTIN
const DIM := P.YAZI_SOLUK
const RED := P.HASAR

## Oyun sonunda son darbeye göre tek satırlık ders (haksız ölüm hissini azaltır)
const TIPS := {
	"mermi": "Son darbe: Nişancı mermisi.\nSavuştur (sağ tık, K, B) mermiyi geri yollar.",
	"avci": "Son darbe: Avcı.\nKalabalıkta atıl (Boşluk): atılırken dokunulmazsın.",
	"mizrak": "Son darbe: Mızrak hücumu.\nNişan alırken son anda kilitlenir; o an yana atıl.",
	"nisanci": "Son darbe: Nişancı.\nYakında zayıftır; önce onu temizle.",
	"bolunen": "Son darbe: Bölünen.\nÖlünce hızlı kırıntılara ayrılır; vurunca geri çekil.",
	"kirinti": "Son darbe: Kırıntı.\nÇok hızlıdır; geniş kesikle toplu vur.",
	"kalkan": "Son darbe: Kalkan.\nÖnden vuruş işlemez; üç vuruşluk kombonun sonu kalkanı kırar.",
	"cekirdek": "Son darbe: Çekirdek (patron).\nAteş halkasında boşluk var; atılarak içinden geç.",
	"kizgin": "Son darbe: Kızgın duvar.\nKenar önce yanıp söner; o an uzaklaş, düşmanı oraya vur.",
	"koc": "Son darbe: Koç (patron).\nÇizgiden çekil; duvara çarpınca yorulur, o an vur.",
}
## İlk 3 koşuda sırayla gösterilen ipuçları: [başlangıç sn, bitiş sn, metin]
const FIRST_TIPS := [
	[2.0, 8.0, "Vur: sol tık, J ya da X. Üst üste üç vuruşun sonuncusu güçlüdür."],
	[10.0, 16.0, "Atıl: Boşluk ya da Shift. Atılırken hiçbir şey sana dokunamaz."],
	[18.0, 24.0, "Savuştur: sağ tık ya da K. Mermiyi tam zamanında karşılarsan geri döner."],
	[27.0, 33.0, "Öldürdükçe çarpan artar; 3 saniye öldürmezsen erimeye başlar."],
	[36.0, 43.0, "Düşmanı duvara doğru vur: kafese çarpan bir can daha yitirir ve sersemler."],
]

var main
var ui_theme: Theme
var score_l: Label
var mult_l: Label
var best_l: Label
var wave_l: Label
var left_l: Label
var ups_l: Label
var banner: Label
var banner_t := 0.0
var cage_l: Label
var menu: PanelContainer
var pause_p: PanelContainer
var up_p: PanelContainer
var _kilit := 0.0             # yeni açılan panel bu süre basılmaz
var up_title: Label
var up_buttons: Array = []
var over_p: PanelContainer
var over_l: Label
var over_t: Label
var mode_l: Label
var again_b: Button
var sound_b: Button
var easy_b: Button
var hint_l: Label
var market: Control                   # market ekranı
var play_b: Button
var market_b: Button
var over_market_b: Button
var zar_b: Button
var cep_b: Label
var cep_l: Label
var lv: VBoxContainer
var rv: VBoxContainer
var can_l: Label
var dash_l: Label
var parry_l: Label
var _small := false             # pencere 1280x720'nin %75'inden küçük
var _mult_shown := 1.0
var _score_shown := 0.0
var _hurt_flash := 0.0
var _fade := 0.0


func fade_in() -> void:
	_fade = 1.0


func setup(p_main) -> void:
	main = p_main
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_theme = _make_theme()
	theme = ui_theme
	_build_panels()
	_build_overlays()
	market = preload("res://view/market_ekrani.gd").new()
	add_child(market)
	market.kur(main, self)
	get_tree().root.size_changed.connect(_apply_text_scale)
	_apply_text_scale()


## Küçük pencerede (ör. 640x360) küçük yazılar en az ~11 ekran pikseli olacak kadar büyür (en çok 1,6 kat).
## 1280x720 ve üstünde değişmez. Taban boyut her düğümde "fs" olarak saklanır.
func _apply_text_scale() -> void:
	var win := Vector2(get_tree().root.size)
	var s := minf(win.x / 1280.0, win.y / 720.0)
	if s <= 0.0:
		return
	var stack: Array = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if not (n is Label or n is Button):
			continue
		var c := n as Control
		if not c.has_meta("fs"):
			var base := 18 if n is Label else 20
			if c.has_theme_font_size_override("font_size"):
				base = c.get_theme_font_size("font_size")
			c.set_meta("fs", base)
		var b := int(c.get_meta("fs"))
		if b >= 24:
			continue
		c.add_theme_font_size_override("font_size", int(maxf(b, minf(b * 1.6, ceilf(11.0 / s)))))
	# küçük pencerede menü sıkışır: aralıklar daralır
	_small = s < 0.75
	var mv: VBoxContainer = menu.get_child(0)
	mv.add_theme_constant_override("separation", 5 if _small else 10)
	for ch in mv.get_children():
		if ch is Button:
			ch.custom_minimum_size.y = 36 if _small else 44
	_side_visibility()
	if menu.visible:
		_place(menu)


## Küçük pencerede menü yan panellere taşar: menü açıkken yan paneller gizlenir.
func _side_visibility() -> void:
	var show := not (_small and menu.visible)
	lv.visible = show
	rv.visible = show
	queue_redraw()


## Etiketin alt kenarı (HUD koordinatı): çubuklar büyüyen yazının altına yerleşsin.
func _below(box: VBoxContainer, l: Label) -> float:
	return box.position.y + l.position.y + l.size.y


func _box(bg: Color, border: Color, bw: int, radius: int = 6, pad: float = 14.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(bw)
	b.set_corner_radius_all(radius)
	b.content_margin_left = pad
	b.content_margin_right = pad
	b.content_margin_top = pad * 0.6
	b.content_margin_bottom = pad * 0.6
	return b


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	t.set_color("font_color", "Label", P.YAZI)
	t.set_color("font_outline_color", "Label", P.GOLGE)
	t.set_constant("outline_size", "Label", 4)
	var panel := _box(P.PANEL, P.PANEL_KENAR, 2, 10, 24.0)
	panel.shadow_color = Color(P.KAFES, 0.25)   # kenarda yumuşak mor hale
	panel.shadow_size = 14
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("normal", "Button", _box(P.DUGME, Color(P.KAFES, 0.7), 2))
	t.set_stylebox("hover", "Button", _box(P.DUGME_UST, CYAN, 2))
	t.set_stylebox("focus", "Button", _box(P.DUGME_UST, P.OYUNCU_CEKIRDEK, 3))
	t.set_stylebox("pressed", "Button", _box(P.DUGME_UST, CYAN, 3))
	t.set_stylebox("disabled", "Button", _box(P.DUGME, Color(P.KAFES, 0.25), 2))
	t.set_color("font_disabled_color", "Button", P.YAZI_SOLUK)
	t.set_color("font_color", "Button", P.YAZI)
	t.set_color("font_hover_color", "Button", P.OYUNCU_CEKIRDEK)
	t.set_color("font_focus_color", "Button", P.OYUNCU_CEKIRDEK)
	t.set_font_size("font_size", "Button", 20)
	return t


func _label(text: String, size_: int, col: Color = P.YAZI) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", col)
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(260, 44)
	b.pressed.connect(cb)
	b.pressed.connect(func() -> void:
		if main.audio != null:
			main.audio.play("ui"))
	return b


func _build_panels() -> void:
	lv = VBoxContainer.new()
	lv.position = Vector2(34, 44)
	lv.add_theme_constant_override("separation", 2)
	add_child(lv)
	mode_l = _label("IŞIK KAFESİ", 16, DIM)
	lv.add_child(mode_l)
	lv.add_child(_spacer(18))
	lv.add_child(_label("SKOR", 16, DIM))
	score_l = _label("0", 44, P.OYUNCU_CEKIRDEK)
	lv.add_child(score_l)
	mult_l = _label("x1.0", 26, GOLD)
	lv.add_child(mult_l)
	lv.add_child(_spacer(26))
	best_l = _label("", 16, DIM)
	lv.add_child(best_l)
	lv.add_child(_spacer(26))
	lv.add_child(_label("DALGA", 16, DIM))
	wave_l = _label("1", 40, CYAN)
	lv.add_child(wave_l)
	left_l = _label("", 16, DIM)
	lv.add_child(left_l)

	rv = VBoxContainer.new()
	rv.position = Vector2(988, 44)
	rv.add_theme_constant_override("separation", 2)
	add_child(rv)
	can_l = _label("CAN", 16, DIM)
	rv.add_child(can_l)
	rv.add_child(_spacer(40))
	dash_l = _label("ATILMA", 16, DIM)
	rv.add_child(dash_l)
	rv.add_child(_spacer(22))
	parry_l = _label("SAVUŞTURMA", 16, DIM)
	rv.add_child(parry_l)
	rv.add_child(_spacer(30))
	rv.add_child(_label("GÜÇLER", 16, DIM))
	ups_l = _label("", 15, P.YAZI)
	rv.add_child(ups_l)
	cep_b = _label("CEP IŞIKLARI", 16, DIM)
	rv.add_child(cep_b)
	cep_l = _label("", 15, P.YAZI)
	rv.add_child(cep_l)

	hint_l = _label("", 14, DIM)
	hint_l.position = Vector2(0, 690)
	hint_l.size = Vector2(1280, 24)
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint_l)
	banner = _label("", 40, P.YAZI)
	banner.add_theme_constant_override("outline_size", 8)
	banner.position = Vector2(320, 110)
	banner.size = Vector2(640, 60)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.modulate.a = 0.0
	add_child(banner)
	cage_l = _label("", 20, GOLD)
	cage_l.add_theme_constant_override("outline_size", 8)
	cage_l.position = Vector2(320, 166)
	cage_l.size = Vector2(640, 60)
	cage_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cage_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cage_l.modulate.a = 0.0
	add_child(cage_l)


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(10, h)
	return c


func _center_panel(w: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(w, 0)
	p.visible = false
	add_child(p)
	return p


func _place(p: PanelContainer) -> void:
	p.reset_size()
	p.position = Vector2((1280.0 - p.size.x) * 0.5, (720.0 - p.size.y) * 0.5)


func _build_overlays() -> void:
	# ana menü
	menu = _center_panel(520)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_child(v)
	var title := _label("IŞIK KAFESİ", 52, P.OYUNCU_CEKIRDEK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(P.OYUNCU, 0.55))
	title.add_theme_constant_override("outline_size", 10)
	v.add_child(title)
	var sub := _label("Kare bir ışık kafesi. Her yönden gelirler.", 16, DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(_spacer(10))
	play_b = _button("Oyna", func() -> void: main.oyna_tek())
	market_b = _button("Market", func() -> void: main.market_ac())
	var ust := HBoxContainer.new()
	ust.alignment = BoxContainer.ALIGNMENT_CENTER
	ust.add_theme_constant_override("separation", 10)
	ust.add_child(play_b)
	ust.add_child(market_b)
	v.add_child(ust)
	var daily := _button("Günlük koşu (bugün herkese aynı)", func() -> void: main.start_game(false, "gunluk"))
	daily.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(daily)
	var duel_b := _button("Düello (2 kişi sırayla, aynı kafes)", func() -> void: main.start_duel())
	duel_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(duel_b)
	var demo := _button("İzle (kendi kendine oynar)", func() -> void: main.start_game(true))
	demo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(demo)
	var hik := _button("Hikâye", func() -> void: main.hikaye())
	easy_b = _button("Zorluk: Normal", func() -> void:
		main.toggle_easy()
		_refresh_sound())
	easy_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(easy_b)
	sound_b = _button("Ses: Açık", func() -> void:
		main.toggle_sound()
		_refresh_sound())
	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_CENTER
	alt.add_theme_constant_override("separation", 10)
	alt.add_child(hik)
	alt.add_child(sound_b)
	v.add_child(alt)
	var quit_b := _button("Çıkış", func() -> void: main.get_tree().quit())
	quit_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit_b.visible = not OS.has_feature("web") and not OS.has_feature("android")  # tarayıcıda sekme oyunun içinden kapatılamaz; Android'de çıkış geri tuşunda
	v.add_child(quit_b)
	v.add_child(_spacer(6))
	var help := _label("Hareket: WASD / ok tuşları / sol çubuk\nVur: Sol tık · J · X        Atıl: Boşluk · Shift · A\nSavuştur: Sağ tık · K · B     Nişan: fare · sağ çubuk     Duraklat: Esc · P\nÜçüncü vuruş kalkanı kırar.\nDuvara çarpan düşman ek hasar alır.", 14, DIM)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(help)

	# duraklatma
	pause_p = _center_panel(400)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	pause_p.add_child(pv)
	var pt := _label("DURAKLATILDI", 34, CYAN)
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(pt)
	var cont := _button("Devam", func() -> void: main.set_state("play"))
	cont.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pv.add_child(cont)
	var tomenu := _button("Ana menü", func() -> void: main.birak())
	tomenu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pv.add_child(tomenu)

	# güç seçimi
	up_p = _center_panel(600)
	var uv := VBoxContainer.new()
	uv.add_theme_constant_override("separation", 10)
	up_p.add_child(uv)
	up_title = _label("", 26, GOLD)
	up_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	uv.add_child(up_title)
	var sub2 := _label("Bir güç seç (1 · 2 · 3 ya da tıkla)", 15, DIM)
	sub2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	uv.add_child(sub2)
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(540, 76)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(main.pick_upgrade.bind(i))
		uv.add_child(b)
		up_buttons.append(b)
	zar_b = _button("Güç zarı: kartları yeniden çek (R)", func() -> void: main.zar_at())
	zar_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	uv.add_child(zar_b)

	# oyun sonu
	over_p = _center_panel(460)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 12)
	over_p.add_child(ov)
	over_t = _label("KAFES KAPANDI", 36, RED)
	var ot := over_t
	ot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov.add_child(ot)
	over_l = _label("", 20)
	over_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov.add_child(over_l)
	again_b = _button("Yeniden (R)", func() -> void: main.duel_next())
	var again := again_b
	over_market_b = _button("Market", func() -> void: main.market_ac())
	var alt2 := HBoxContainer.new()
	alt2.alignment = BoxContainer.ALIGNMENT_CENTER
	alt2.add_theme_constant_override("separation", 10)
	alt2.add_child(again)
	alt2.add_child(over_market_b)
	ov.add_child(alt2)
	var m2 := _button("Ana menü (Esc)", func() -> void: main.set_state("menu"))
	m2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ov.add_child(m2)


func _refresh_sound() -> void:
	sound_b.text = "Ses: Açık" if bool(main.save.get("sound", true)) else "Ses: Kapalı"
	easy_b.text = "Zorluk: Rahat (+3 can, yarım puan)" if bool(main.save.get("easy", false)) else "Zorluk: Normal"
	market_b.text = "Market: %d kıvılcım" % int(main.save.get("kivilcim", 0))


## Dövüşün son vuruşu ya da atılması, o anda açılan panelde kart ya da "Yeniden" seçmesin.
func _input(ev: InputEvent) -> void:
	if _kilit > 0.0 and (up_p.visible or over_p.visible) and ev.is_pressed() and (ev is InputEventMouseButton or ev.is_action("ui_accept")):
		get_viewport().set_input_as_handled()


func state_changed(s: String) -> void:
	menu.visible = s == "menu"
	pause_p.visible = s == "pause"
	over_p.visible = s == "over"
	market.visible = s == "market"
	if market.visible:
		market.yenile()
		market.odakla()
	up_p.visible = s == "play" and main.sim.phase == "upgrade" and main.bot == null
	_refresh_sound()
	_side_visibility()
	if menu.visible:
		_place(menu)
		play_b.grab_focus()
	if pause_p.visible:
		_place(pause_p)
		pause_p.get_child(0).get_child(1).grab_focus()
	if over_p.visible:
		var sim = main.sim
		var t := "Skor: %d\nDalga: %d   ·   Öldürülen: %d\nRekor%s: %d" % [sim.score, sim.wave, sim.kills, " (Rahat)" if sim.easy else "", main.best_score()]
		if main.new_best:
			t = "YENİ REKOR!\n" + t
		if not main.odul.is_empty():
			t += "\n+%d kıvılcım" % main.odul.k + ("  ·  +%d prizma" % main.odul.p if main.odul.p > 0 else "")
		over_market_b.visible = main.mode != "duello"
		over_t.text = "KAFES KAPANDI"
		over_t.add_theme_color_override("font_color", RED)
		again_b.text = "Yeniden (R)"
		if main.mode == "gunluk":
			t += "\nGünlük rekor (%s): %d%s" % [main.daily_date, int(main.save.get("gunluk_best", 0)), "  · YENİ!" if main.new_daily else ""]
		elif main.mode == "duello":
			var d: Dictionary = main.duel
			if not d.done:
				over_t.text = "1. OYUNCU: %d" % d.scores[0]
				over_t.add_theme_color_override("font_color", CYAN)
				t = "Dalga %d · Öldürülen %d\n\nSıra 2. oyuncuda: aynı tohum, aynı zorluk.\nKlavyeyi ya da kolu ver." % [sim.wave, sim.kills]
				again_b.text = "2. oyuncu başlasın (Enter)"
			else:
				var a: int = d.scores[0]
				var b: int = d.scores[1]
				over_t.text = "BERABERE" if a == b else ("1. OYUNCU KAZANDI" if a > b else "2. OYUNCU KAZANDI")
				over_t.add_theme_color_override("font_color", GOLD)
				t = "1. oyuncu: %d  (dalga %d)\n2. oyuncu: %d  (dalga %d)" % [a, d.waves[0], b, d.waves[1]]
				again_b.text = "Rövanş (Enter)"
		var tip := String(TIPS.get(sim.last_hurt, ""))
		if tip != "" and not (main.mode == "duello" and main.duel.done):
			t += "\n\n" + tip
		if main.mode != "duello":
			var l: Array = main.save.get("liste_rahat" if sim.easy else "liste", [])
			if l.size() > 1:
				t += "\n\nEN İYİ KOŞULAR"
				for i in l.size():
					t += "\n%s%d.  %d  ·  dalga %d  ·  %s%s" % ["> " if i == main.sira else "", i + 1, l[i][0], l[i][1], l[i][2], " <" if i == main.sira else ""]
		over_l.text = t
		_place(over_p)
		again_b.grab_focus()
		_kilit = 0.4
	if up_p.visible:
		_kilit = 0.4
		_fill_upgrades()
	hint_l.text = "İzleme modu: herhangi bir tuş menüye döner" if (s == "play" and main.bot != null) else ""


func _fill_upgrades() -> void:
	var sim = main.sim
	up_title.text = "DALGA %d TEMİZLENDİ" % sim.wave
	for i in 3:
		var b: Button = up_buttons[i]
		if i < sim.offer.size():
			var k: String = sim.offer[i]
			if D.REPEATABLE.has(k):
				var r: Dictionary = D.REPEATABLE[k]
				b.text = "%d.  %s\n      %s" % [i + 1, r.name, r.desc]
			else:
				var u: Dictionary = D.UPGRADES[k]
				var lv: int = sim.lvl(k)
				b.text = "%d.  %s  (%d/%d)\n      %s" % [i + 1, u.name, lv + 1, int(u.max), u.desc]
			b.visible = true
		else:
			b.visible = false
	if sim.offer.is_empty():
		up_buttons[0].visible = true
		up_buttons[0].text = "Tüm güçler en üst düzeyde: devam"
	zar_b.visible = sim.cep.has("zar") and not sim.offer.is_empty()
	_place(up_p)
	up_buttons[0].grab_focus()


func on_event(e: Dictionary) -> void:
	match e.type:
		"wave_start":
			var boss: bool = int(e.wave) % D.BOSS_EVERY == 0
			if not boss:
				_banner("DALGA %d" % e.wave, CYAN)
			_cage_text(e.cage)
		"boss":
			_banner("KOÇ GELİYOR" if str(e.get("kind", "")) == "koc" else "ÇEKİRDEK GELİYOR", GOLD)
		"wave_clear":
			if main.bot == null:
				state_changed(main.state)
		"hurt":
			_hurt_flash = 1.0


## Kafes desenini duyurur: ilk görülüşlerde açıklamasıyla (tek desen), sonra yalnız adlarıyla.
func _cage_text(cage: Array) -> void:
	var names := PackedStringArray()
	for k in cage:
		names.append(D.CAGES[k].name)
	cage_l.text = " + ".join(names)
	if cage.size() == 1:
		cage_l.text += "\n" + D.CAGES[cage[0]].desc
		banner_t = 3.0


func _banner(t: String, col: Color) -> void:
	banner.text = t
	banner.add_theme_color_override("font_color", col)
	banner_t = 1.6


func _process(dt: float) -> void:
	_kilit = maxf(0.0, _kilit - dt)
	var sim = main.sim
	if sim == null:
		return
	_score_shown = move_toward(_score_shown, float(sim.score), maxf(60.0, absf(float(sim.score) - _score_shown) * 8.0) * dt)
	if sim.score < int(_score_shown):
		_score_shown = float(sim.score)
	score_l.text = str(int(_score_shown))
	match main.mode:
		"gunluk":
			mode_l.text = "GÜNLÜK KOŞU"
			mode_l.add_theme_color_override("font_color", GOLD)
		"duello":
			mode_l.text = "DÜELLO · %d. OYUNCU" % main.duel.turn
			mode_l.add_theme_color_override("font_color", GOLD)
		_:
			mode_l.text = "IŞIK KAFESİ"
			mode_l.add_theme_color_override("font_color", DIM)
	_mult_shown = lerpf(_mult_shown, sim.mult, 1.0 - exp(-10.0 * dt))
	mult_l.text = "x%.1f" % _mult_shown
	mult_l.add_theme_font_size_override("font_size", int(24 + 10 * clampf((_mult_shown - 1.0) / 4.0, 0.0, 1.0)))
	best_l.text = ("REKOR (RAHAT)  %d" if sim.easy else "REKOR  %d") % main.best_score()
	wave_l.text = str(sim.wave)
	left_l.text = "kalan: %d" % (sim.enemies.size() + _budget_left_estimate(sim))
	var lines := PackedStringArray()
	for k in D.UPGRADE_ORDER + D.EK_KARTLAR:
		if sim.lvl(k) > 0:
			lines.append("%s %s" % [D.UPGRADES[k].name, "+".repeat(sim.lvl(k))])
	ups_l.text = "\n".join(lines) if not lines.is_empty() else "-"
	_sikistir(lines.size())
	var cep := PackedStringArray()
	for k in CEP_ADI:
		if sim.cep.has(k) and not (main.dokun.aktif and k in ["patla", "yavas"]):      # dokunmatikte düğmesi zaten görünüyor
			cep.append(CEP_ADI[k])
	var yer := lv if main.dokun.aktif else rv      # dokunmatikte sağın altı düğmelerin: solda, kalan sayısının altında
	if cep_b.get_parent() != yer:
		cep_b.reparent(yer, false)
		cep_l.reparent(yer, false)
	cep_b.visible = not cep.is_empty()
	cep_l.visible = cep_b.visible
	cep_l.text = "\n".join(cep)
	if banner_t > 0.0:
		banner_t -= dt
		banner.modulate.a = clampf(banner_t / 0.4, 0.0, 1.0) if banner_t < 0.4 else minf(banner.modulate.a + dt * 6.0, 1.0)
	else:
		banner.modulate.a = 0.0
	cage_l.modulate.a = banner.modulate.a
	# ilk koşularda ipucu (izleme ve düello dışında)
	if main.state == "play" and main.bot == null and main.mode != "duello" and int(main.save.get("runs", 0)) < 3 and hint_l.visible:
		var tip_txt := ""
		for ft in FIRST_TIPS:
			if sim.time >= float(ft[0]) and sim.time < float(ft[1]):
				tip_txt = String(ft[2])
		hint_l.text = tip_txt
		hint_l.add_theme_color_override("font_color", GOLD if tip_txt != "" else DIM)
	_hurt_flash = maxf(_hurt_flash - dt * 2.0, 0.0)
	_fade = maxf(_fade - dt * 2.5, 0.0)
	queue_redraw()


## Güç adları dokunmatikte düğmenin üstünde biter: altıdan çoksa satırlar sıklaşır, sekizden çoksa yazı küçülür.
func _sikistir(n: int) -> void:
	var dar: bool = main.dokun.aktif and n > 6
	var boy := 15 if not dar else 14 if n <= 8 else 13
	var ara := 3
	if dar:
		ara = mini(3, int((DOKUN_ALT - rv.position.y - ups_l.position.y) / n - ups_l.get_theme_font("font").get_height(boy)))
	if ups_l.get_theme_font_size("font_size") != boy or ups_l.get_theme_constant("line_spacing") != ara:
		ups_l.add_theme_font_size_override("font_size", boy)
		ups_l.add_theme_constant_override("line_spacing", ara)


func _budget_left_estimate(sim) -> int:
	return int(ceil(float(sim.budget) / 1.8))


func _draw() -> void:
	var sim = main.sim
	if sim == null:
		return
	if not lv.visible:
		if _fade > 0.0:
			draw_rect(Rect2(-200, -200, 1680, 1120), Color(0.0, 0.0, 0.02, _fade))
		return
	var bottom := maxf(lv.position.y + lv.size.y, rv.position.y + rv.size.y)
	_side_panel(Rect2(18, 30, 252, maxf(392.0, bottom - 12.0)))
	_side_panel(Rect2(972, 30, 290, maxf(392.0, bottom - 12.0)))
	# can elmasları
	var x0 := 992.0
	var y0 := _below(rv, can_l) + 10.0
	var ara := minf(30.0, 236.0 / maxf(1.0, float(sim.max_hp - 1)))   # dokuzdan çok can da panele sığar
	for i in sim.max_hp:
		var c := Vector2(x0 + 14.0 + float(i) * ara, y0)
		var pts := PackedVector2Array([c + Vector2(0, -11), c + Vector2(10, 0), c + Vector2(0, 11), c + Vector2(-10, 0), c + Vector2(0, -11)])
		if i < sim.hp:
			draw_colored_polygon(pts, Color(P.HASAR, 0.85))
			draw_polyline(pts, P.HASAR.lerp(Color.WHITE, 0.45), 2.0)
		else:
			draw_polyline(pts, Color(P.HASAR, 0.35), 2.0)
	if _fade > 0.0:
		draw_rect(Rect2(-200, -200, 1680, 1120), Color(0.0, 0.0, 0.02, _fade))
	if _hurt_flash > 0.0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(P.HASAR, _hurt_flash * 0.12))
	# bekleme çubukları
	var dash_k: float = 1.0 - sim.dash_cd / sim.dash_cooldown()
	_bar(Vector2(992, _below(rv, dash_l) + 2.0), dash_k, CYAN)
	var parry_k: float = 1.0 - sim.parry_cd / D.PARRY_COOLDOWN
	_bar(Vector2(992, _below(rv, parry_l) + 2.0), parry_k, P.SAVUSTURMA)
	# çarpan erime çubuğu
	var hold_k: float = clampf(sim.mult_hold / D.MULT_HOLD, 0.0, 1.0) if sim.mult > 1.01 else 0.0
	_bar(Vector2(38, _below(lv, mult_l) + 2.0), hold_k, GOLD, 160.0)


func _side_panel(r: Rect2) -> void:
	draw_rect(r, Color(P.PANEL, 0.55))
	draw_rect(r, Color(P.PANEL_KENAR, 0.35), false, 1.0)
	draw_line(r.position + Vector2(12, 0), r.position + Vector2(64, 0), Color(P.KAFES, 0.9), 2.0)


func _bar(p: Vector2, k: float, col: Color, w: float = 230.0) -> void:
	draw_rect(Rect2(p, Vector2(w, 8)), Color(col, 0.15))
	draw_rect(Rect2(p, Vector2(w * clampf(k, 0.0, 1.0), 8)), Color(col, 0.9 if k >= 1.0 else 0.55))
