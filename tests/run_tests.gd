extends SceneTree
## Penceresiz mantık testleri:  godot --headless --path . --script res://tests/run_tests.gd

const Sim = preload("res://logic/sim.gd")
const D = preload("res://logic/data.gd")
const Bot = preload("res://logic/bot.gd")
const Save = preload("res://logic/save.gd")
const Market = preload("res://logic/market.gd")

var passed := 0
var failed := 0
const NO := {"move": Vector2.ZERO, "aim": Vector2.RIGHT}


func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  BASARISIZ: ", what)


func _init() -> void:
	var tests := ["test_geometri", "test_hareket", "test_atilma", "test_kesik", "test_kombo", "test_kalkan", "test_hasar",
		"test_savus_mermi", "test_savus_mizrak", "test_bolunen", "test_dusman_davranis", "test_dalga", "test_dogus_yonu",
		"test_skor", "test_guclendirme", "test_merhamet", "test_savus_sayim", "test_rekor", "test_bot_uzun", "test_derleme", "test_koc", "test_carpma", "test_kafes", "test_market", "test_market_donanim", "test_market_cep", "test_market_ceviri"]
	for t in tests:
		var before := failed
		var t0 := Time.get_ticks_msec()
		if call(t) != true:
			failed += 1
			print("  BASARISIZ: test yarida kesildi (betik hatasi)")
		print(("GECTI  " if failed == before else "KALDI  ") + t + "  (%d ms)" % (Time.get_ticks_msec() - t0))
	print("SONUC: %d gecti, %d kaldi" % [passed, failed])
	quit(1 if failed > 0 else 0)


## Bos bir sahne: dusman yok, yonetmen beklemede.
func empty_sim():
	var s = Sim.create(5)
	s.enemies.clear()
	s.budget = 999                 # dalga bitmesin
	s.spawn_t = 1.0e9              # ama kimse dogmasin
	s.events.clear()
	return s


func steps(s, n: int, input: Dictionary = NO) -> void:
	for i in n:
		s.step(D.STEP, input)


func has_event(s, type: String) -> bool:
	for e in s.events:
		if e.type == type:
			return true
	return false


func test_geometri() -> bool:
	ok(Sim.circles_overlap(Vector2.ZERO, 5.0, Vector2(9, 0), 5.0), "daireler kesisir")
	ok(not Sim.circles_overlap(Vector2.ZERO, 5.0, Vector2(11, 0), 5.0), "daireler ayri")
	ok(Sim.in_arc(Vector2.ZERO, 0.0, 110.0, 60.0, Vector2(50, 0), 8.0), "onde yay icinde")
	ok(not Sim.in_arc(Vector2.ZERO, 0.0, 110.0, 60.0, Vector2(-50, 0), 8.0), "arkada yay disinda")
	ok(not Sim.in_arc(Vector2.ZERO, 0.0, 110.0, 60.0, Vector2(90, 0), 8.0), "menzil disi")
	ok(Sim.in_arc(Vector2.ZERO, 0.0, 110.0, 60.0, Vector2(30, 40), 8.0), "yay kenarina yaricap payi")
	ok(near(Sim.angle_diff(PI - 0.1, -PI + 0.1), 0.2), "aci farki sarmalanir")
	return true


func near(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


func test_hareket() -> bool:
	var s = empty_sim()
	steps(s, 30, {"move": Vector2.RIGHT, "aim": Vector2.RIGHT})
	ok(s.p_pos.x > 100.0, "saga gitti: %.1f" % s.p_pos.x)
	ok(near(s.p_vel.length(), D.P_SPEED, 1.0), "tam hiza 0.5 sn'de ulasti")
	steps(s, 120, {"move": Vector2.RIGHT, "aim": Vector2.RIGHT})
	ok(s.p_pos.x <= D.HALF - D.P_RADIUS + 0.01, "arenadan cikmaz")
	steps(s, 20)
	ok(s.p_vel.length() < 10.0, "birakinca durur (agirlik ama kayma yok)")
	return true


func test_atilma() -> bool:
	var s = empty_sim()
	s.step(D.STEP, {"move": Vector2.UP, "aim": Vector2.RIGHT, "dash": true})
	ok(s.dash_t > 0.0 and s.invuln > 0.0, "atilma basladi, dokunulmaz")
	ok(has_event(s, "dash"), "atilma olayi")
	steps(s, 8, {"move": Vector2.UP, "aim": Vector2.RIGHT})
	ok(s.p_pos.y < -90.0, "atilma hizli: %.1f" % s.p_pos.y)
	var y: float = s.p_pos.y
	s.step(D.STEP, {"move": Vector2.UP, "aim": Vector2.RIGHT, "dash": true})
	ok(s.dash_t <= 0.0, "bekleme suresinde ikinci atilma yok")
	steps(s, 40)
	s.step(D.STEP, {"move": Vector2.DOWN, "aim": Vector2.RIGHT, "dash": true})
	ok(s.dash_t > 0.0 and s.dash_dir.y > 0.9, "bekleme bitince yeniden, hareket yonunde")
	# dusman atilma sirasinda vuramaz
	var e = s.spawn_enemy("avci", s.p_pos, false)
	steps(s, 1)
	ok(s.hp == D.P_HP, "atilirken hasar yok")
	return true


func test_kesik() -> bool:
	var s = empty_sim()
	var front = s.spawn_enemy("mizrak", Vector2(45, 0), false)
	var back = s.spawn_enemy("mizrak", Vector2(-45, 0), false)
	front.cd = 99.0
	back.cd = 99.0
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "slash": true})
	steps(s, 8)
	ok(front.hp == 1, "ondeki 1 hasar aldi (%d)" % front.hp)
	ok(back.hp == 2, "arkadaki etkilenmedi")
	ok(s.stats.isabet == 1 and s.stats.kesik == 1, "isabet sayildi")
	steps(s, 10)
	ok(front.hp == 1, "ayni kesik iki kez vurmaz")
	var hs := false
	s.events.clear()
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "slash": true})
	front.pos = Vector2(45, 0)
	steps(s, 8)
	ok(front.hp <= 0 and s.kills == 1, "ikinci kesik oldurdu")
	ok(has_event(s, "kill") and has_event(s, "hitstop"), "olum ve duraksama olayi")
	ok(s.score == 25, "puan: %d" % s.score)
	return true


func test_kombo() -> bool:
	var s = empty_sim()
	var powers := []
	for i in 3:
		s.events.clear()
		s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "slash": true})
		powers.append(s.slash_power)
		steps(s, 13)
	ok(powers == [false, false, true], "ucuncu vurus guclu: %s" % str(powers))
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "slash": true})
	ok(not s.slash_power, "kombo sifirlandi")
	steps(s, 60)
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "slash": true})
	ok(s.combo == 1, "ara verince kombo bastan")
	# girdi tamponu: vurus bitmeden basilan sonraki vurus kaybolmaz
	steps(s, 5)
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.UP, "slash": true})
	steps(s, 10)
	ok(s.stats.kesik == 6, "tamponlanan vurus calisti (%d)" % s.stats.kesik)
	return true


func test_kalkan() -> bool:
	var s = empty_sim()
	var k = s.spawn_enemy("kalkan", Vector2(45, 0), false)
	k.angle = PI          # oyuncuya bakiyor
	k.cd = 99.0
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "slash": true})
	steps(s, 8)
	ok(k.hp == 3 and s.stats.engellenen == 1, "onden kesik engellendi")
	ok(has_event(s, "block"), "engel olayi")
	k.angle = 0.0          # arkasini donmus
	k.pos = Vector2(45, 0)
	steps(s, 10)
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "slash": true})
	k.angle = 0.0
	steps(s, 8)
	ok(k.hp == 2, "arkadan kesik isledi (%d)" % k.hp)
	# kombonun ucuncu vurusu kalkani kirar
	var s2 = empty_sim()
	var k2 = s2.spawn_enemy("kalkan", Vector2(45, 0), false)
	k2.cd = 99.0
	for i in 3:
		k2.angle = PI
		k2.pos = Vector2(45, 0)
		s2.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "slash": true})
		steps(s2, 13)
	ok(k2.stun > 0.0 and has_event(s2, "guard_break"), "guclu vurus kalkani kirdi")
	return true


func test_hasar() -> bool:
	var s = empty_sim()
	var e = s.spawn_enemy("avci", Vector2(5, 0), false)
	s.mult = 3.0
	steps(s, 1)
	ok(s.hp == D.P_HP - 1, "temas hasari")
	ok(s.mult == 1.0, "hasar carpani sifirlar")
	ok(has_event(s, "hurt"), "hasar olayi")
	e.pos = s.p_pos
	e.stun = 0.0
	steps(s, 1)
	ok(s.hp == D.P_HP - 1, "dokunulmazlik suresinde ikinci hasar yok")
	s.invuln = 0.0
	s.hp = 1
	e.pos = s.p_pos
	e.stun = 0.0
	s.events.clear()
	steps(s, 1)
	ok(s.phase == "dead" and has_event(s, "gameover"), "can bitince oyun biter")
	var px: Vector2 = s.p_pos
	steps(s, 10, {"move": Vector2.RIGHT, "aim": Vector2.RIGHT})
	ok(s.p_pos == px, "oyun bitince simulasyon durur")
	return true


func test_savus_mermi() -> bool:
	var s = empty_sim()
	var n = s.spawn_enemy("nisanci", Vector2(200, 0), false)
	n.cd = 99.0
	s._fire(Vector2(60, 0), Vector2(-200.0, 0))
	steps(s, 8)
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "parry": true})
	steps(s, 6)
	ok(s.hp == D.P_HP, "savusturulan mermi vurmadi")
	ok(s.stats.savus_basari == 1 and has_event(s, "parry"), "savusturma basarili")
	var b = s.bullets[0] if not s.bullets.is_empty() else null
	ok(b != null and b.owner == "player" and b.vel.x > 0.0, "mermi geri dondu")
	steps(s, 60)
	ok(n.hp <= 0, "yansiyan mermi nisanciyi vurdu (%d)" % n.hp)
	# savusturmasiz mermi vurur
	var s2 = empty_sim()
	s2._fire(Vector2(60, 0), Vector2(-200.0, 0))
	steps(s2, 30)
	ok(s2.hp == D.P_HP - 1, "savusturulmayan mermi vurdu")
	return true


func test_savus_mizrak() -> bool:
	var s = empty_sim()
	var m = s.spawn_enemy("mizrak", Vector2(150, 0), false)
	m.cd = 0.0
	var charged := false
	for i in 120:
		var inp := {"move": Vector2.ZERO, "aim": Vector2.RIGHT}
		if m.state == "charge" and m.pos.distance_to(s.p_pos) < 60.0 and not charged:
			inp["parry"] = true
			charged = true
		s.step(D.STEP, inp)
	ok(charged, "mizrak saldirdi")
	ok(s.hp == D.P_HP, "savusturulan saldiri hasar vermedi")
	ok(s.stats.savus_basari >= 1, "sersemletme sayildi")
	# savusturmasiz saldiri vurur
	var s2 = empty_sim()
	var m2 = s2.spawn_enemy("mizrak", Vector2(150, 0), false)
	m2.cd = 0.0
	steps(s2, 120)
	ok(s2.hp < D.P_HP, "mizrak saldirisi vurdu")
	return true


func test_bolunen() -> bool:
	var s = empty_sim()
	var b = s.spawn_enemy("bolunen", Vector2(40, 0), false)
	b.hp = 1
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "slash": true})
	steps(s, 8)
	var kids := 0
	for e in s.enemies:
		if e.kind == "kirinti":
			kids += 1
	ok(kids == 2, "iki kirinti dogdu (%d)" % kids)
	return true


func test_dusman_davranis() -> bool:
	# avci yaklasir, nisanci mesafe korur ve ates eder, kalkan doner
	var s = empty_sim()
	s.invuln = 999.0
	var a = s.spawn_enemy("avci", Vector2(250, 0), false)
	var n = s.spawn_enemy("nisanci", Vector2(-120, 0), false)
	var k = s.spawn_enemy("kalkan", Vector2(0, 250), false)
	k.angle = 0.0
	var shots := 0
	for i in 300:
		s.step(D.STEP, NO)
		for ev in s.events:
			if ev.type == "shoot":
				shots += 1
		s.events.clear()
	ok(a.pos.length() < 60.0, "avci yaklasti (%.0f)" % a.pos.length())
	ok(n.pos.length() > 170.0, "nisanci uzak durdu (%.0f)" % n.pos.length())
	ok(shots >= 1, "nisanci ates etti (%d)" % shots)
	ok(Sim.angle_diff(k.angle, (s.p_pos - k.pos).angle()) < 0.5, "kalkan oyuncuya dondu")
	return true


func test_dalga() -> bool:
	var s = Sim.create(9)
	var last := 0
	for n in range(1, 21):
		ok(s.wave_budget(n) > last, "butce artar: %d" % n)
		last = s.wave_budget(n)
	ok(s.unlocked(1) == ["avci"], "1. dalga yalniz avci")
	ok(s.unlocked(6).size() == 5, "6. dalgada 5 tur")
	# dalgayi bitir: dusmanlari oldur, butce tukensin
	s.invuln = 9999.0
	var guard := 0
	while s.phase == "fight" and guard < 20000:
		guard += 1
		s.step(D.STEP, NO)
		for e in s.enemies:
			if e.active():
				e.hp = 0
				s._kill(e)
	ok(s.phase == "upgrade", "dalga temizlendi")
	ok(s.offer.size() == 3, "uc secenek")
	var o0: String = s.offer[0]
	ok(s.choose(0) and s.lvl(o0) == 1 and s.wave == 2, "secim uygulandi, 2. dalga")
	# 5. dalgada patron
	var s5 = Sim.create(3)
	s5.start_wave(5)
	var boss := false
	for e in s5.enemies:
		if e.kind == "cekirdek":
			boss = true
	ok(boss, "5. dalgada patron")
	return true


## İkinci patron: 10. dalgada Koç; nişan, hücum, duvarda halka mermi ve yorulma; savuşturma hücumu keser.
func test_koc() -> bool:
	var s10 = Sim.create(3)
	s10.start_wave(10)
	var kinds := []
	for e in s10.enemies:
		kinds.append(e.kind)
	ok("koc" in kinds and not ("cekirdek" in kinds), "10. dalgada Koc")
	var s15 = Sim.create(3)
	s15.start_wave(15)
	ok(s15.enemies.any(func(e): return e.kind == "cekirdek"), "15. dalgada yine Cekirdek")
	var s = empty_sim()
	s.wave = 10
	var k = s.spawn_enemy("koc", Vector2(200, 0), false)
	s.p_pos = Vector2(-150, 0)
	var seen := {}
	var shots := 0
	for i in 400:
		s.step(D.STEP, NO)
		seen[k.state] = true
		if k.state == "tired" and shots == 0:
			for b in s.bullets:
				if b.owner == "enemy":
					shots += 1
		s.p_pos = Vector2(-150, 120)       # oyuncu yolundan çekildi
		s.invuln = 1.0
		if shots > 0:
			break
	ok(seen.has("aim") and seen.has("charge") and seen.has("tired"), "nisan-hucum-yorgun dongusu")
	ok(shots >= 7, "duvara carpinca halka mermi (%d)" % shots)
	ok(k.pos.x < -D.HALF + k.r + 10.0, "duvara kadar gitti")
	# savuşturma hücumu keser
	var s2 = empty_sim()
	s2.wave = 10
	var k2 = s2.spawn_enemy("koc", Vector2(120, 0), false)
	k2.state = "charge"
	k2.t = 1.0
	k2.aim = Vector2.LEFT
	s2.p_pos = Vector2(95, 0)
	s2.parry_t = 0.1
	s2._contacts()
	ok(k2.state == "tired" and k2.stun > 0.0, "savusturma Koc'u sersemletti")
	return true


func test_dogus_yonu() -> bool:
	var s = Sim.create(4)
	var sides := [0, 0, 0, 0]
	var near_player := 0
	for i in 4000:
		s.p_pos = Vector2(s.rng.randf_range(-200, 200), s.rng.randf_range(-200, 200))
		var p: Vector2 = s._spawn_point()
		ok(absf(p.x) < D.HALF and absf(p.y) < D.HALF, "arena icinde") if i < 5 else null
		if p.distance_to(s.p_pos) < D.SPAWN_SAFE:
			near_player += 1
		if absf(p.y) >= absf(p.x):
			sides[0 if p.y < 0 else 2] += 1
		else:
			sides[1 if p.x > 0 else 3] += 1
	for c in sides:
		ok(c > 850 and c < 1150, "dort kenar esit: %s" % str(sides))
	ok(near_player < 40, "oyuncunun dibinde dogmaz (%d)" % near_player)
	return true


func test_skor() -> bool:
	var s = empty_sim()
	for i in 10:
		var e = s.spawn_enemy("avci", Vector2(200, 200), false)
		s._damage(e, 5, Vector2.RIGHT, 0.0, "test")
	ok(near(s.mult, 2.0, 0.01), "carpan 10 oldurmede 2.0 (%.2f)" % s.mult)
	ok(s.score > 100, "carpanli puan (%d)" % s.score)
	steps(s, int(D.MULT_HOLD * 60.0) + 120)
	ok(s.mult < 2.0, "carpan eriyor")
	return true


func test_guclendirme() -> bool:
	var s = empty_sim()
	var a0: float = s.slash_arc()
	var c0: float = s.dash_cooldown()
	s.upgrades = {"genis": 1, "cevik": 1, "keskin": 2, "hiz": 1}
	ok(s.slash_arc() > a0 and s.dash_cooldown() < c0 and s.slash_damage() == 3, "etkiler")
	ok(s.move_speed() > D.P_SPEED, "hiz")
	s.phase = "upgrade"
	s.offer = ["can"]
	s.choose(0)
	ok(s.max_hp == D.P_HP + 1 and s.hp == s.max_hp, "can guclendirmesi")
	var s2 = empty_sim()
	for k in D.UPGRADE_ORDER:
		s2.upgrades[k] = int(D.UPGRADES[k].max)
	ok(s2.roll_offer() == ["onar", "odul"], "hepsi bitince tekrarlanabilir kartlar")
	s2.upgrades.erase("hiz")
	ok(s2.roll_offer() == ["hiz", "onar", "odul"], "kalan + tekrarlanabilir")
	s2.phase = "upgrade"
	s2.hp = 1
	s2.offer = ["onar", "odul"]
	s2.choose(0)
	ok(s2.hp == 2, "onarim 1 can (%d)" % s2.hp)
	var sc: int = s2.score
	s2.phase = "upgrade"
	s2.offer = ["onar", "odul"]
	s2.choose(1)
	ok(s2.score == sc + 150 * (s2.wave - 1), "isik payi puani")
	# Rahat mod
	var e1 = Sim.create(5, true)
	var n1 = Sim.create(5, false)
	ok(e1.max_hp == D.P_HP + D.EASY_HP and e1.hp == e1.max_hp, "rahat mod ek can")
	ok(e1.bullet_speed() < n1.bullet_speed() and e1.speed_scale() < n1.speed_scale(), "rahat mod yavas")
	return true


func test_merhamet() -> bool:
	var s = empty_sim()
	s._fire(Vector2(60, 0), Vector2(-50.0, 0))
	s._fire(Vector2(-300, 0), Vector2(0.0, 10.0))
	s._hurt_player(Vector2(10, 0), "test")
	steps(s, 1)
	ok(s.bullets.size() == 1, "hasar alinca yakin mermiler soner (%d)" % s.bullets.size())
	return true


func test_savus_sayim() -> bool:
	var s = empty_sim()
	for i in 3:
		s._fire(Vector2(30 + i * 6, 0), Vector2(-120.0, 0))
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "parry": true})
	steps(s, 10)
	ok(s.stats.savus == 1 and s.stats.savus_basari == 1, "bir basis bir basari (%d/%d)" % [s.stats.savus_basari, s.stats.savus])
	return true


func test_rekor() -> bool:
	var path := "user://test_rekor.json"
	var d := Save.load_data("user://olmayan_dosya.json")
	ok(d.best == 0, "dosya yoksa varsayilan")
	ok(Save.record(d, 500, 3), "ilk rekor")
	ok(not Save.record(d, 200, 5) and d.best == 500 and d.best_wave == 5, "dusuk skor rekor degil, dalga guncel")
	Save.save_data(path, d)
	var d2 := Save.load_data(path)
	ok(d2.best == 500 and d2.runs == 2, "kayit geri okundu")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{bozuk")
	f.close()
	ok(Save.load_data(path).best == 0, "bozuk dosyada varsayilan")
	var g := Save.load_data("user://olmayan_dosya.json")
	ok(Save.record_daily(g, "2026-12-18", 300) and g.gunluk_best == 300, "ilk gunluk rekor")
	ok(not Save.record_daily(g, "2026-12-18", 200) and g.gunluk_best == 300, "ayni gun dusuk skor")
	ok(Save.record_daily(g, "2026-12-19", 100) and g.gunluk_best == 100 and g.gunluk_tarih == "2026-12-19", "yeni gun sifirlar")
	ok(Save.daily_seed("2026-12-18") == Save.daily_seed("2026-12-18") and Save.daily_seed("2026-12-18") != Save.daily_seed("2026-12-19"), "gunluk tohum")
	var s1 = Sim.create(Save.daily_seed("2026-12-18"))
	var s2 = Sim.create(Save.daily_seed("2026-12-18"))
	steps(s1, 200)
	steps(s2, 200)
	ok(s1.enemies.size() == s2.enemies.size() and s1.enemies.size() > 0 and s1.enemies[0].pos == s2.enemies[0].pos, "ayni tohum ayni baslangic")
	var h := Save.load_data("user://olmayan_dosya.json")
	for p in [100, 500, 300, 0, 200, 400]:
		Save.listeye(h, p, 2, "22.12")
	ok(h.liste.size() == 5 and h.liste[0][0] == 500 and h.liste[4][0] == 100, "en iyi bes sirali, sifir girmez")
	ok(Save.listeye(h, 50, 1, "22.12") == -1 and Save.listeye(h, 450, 3, "23.12") == 1 and h.liste.size() == 5 and h.liste[4][0] == 200, "dusuk skor girmez, iyi skor yerine oturur")
	ok(Save.listeye(h, 90, 1, "23.12", true) == 0 and h.liste_rahat.size() == 1, "rahat listesi ayri")
	Save.save_data(path, h)
	ok(Save.load_data(path).liste == h.liste, "liste geri okundu")
	ok(Save.load_data("user://olmayan_dosya.json").liste.is_empty(), "varsayilan liste kirlenmez")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true


## Bot 15 dakika oyun suresi oynar: takilma, NaN, sinirsiz buyume yok.
func test_bot_uzun() -> bool:
	var total := 0.0
	var best_wave := 0
	var runs := 0
	var max_e := 0
	var max_b := 0
	var nan := false
	var stuck := false
	var seed_value := 100
	while total < 900.0:
		runs += 1
		seed_value += 1
		var s = Sim.create(seed_value)
		var bot = Bot.new({}, seed_value)
		var wave_t := 0.0
		var last_wave := 1
		while s.phase != "dead" and total < 900.0:
			if s.phase == "upgrade":
				s.choose(bot.choose(s))
			s.step(D.STEP, bot.think(s, D.STEP))
			s.events.clear()
			total += D.STEP
			wave_t += D.STEP
			if s.wave != last_wave:
				last_wave = s.wave
				wave_t = 0.0
			if wave_t > 180.0:
				stuck = true
				for e in s.enemies:
					print("  TAKILDI dalga=%d %s durum=%s can=%d konum=%s sersem=%.2f butce=%d" % [s.wave, e.kind, e.state, e.hp, str(e.pos.round()), e.stun, s.budget])
				print("  oyuncu=%s" % str(s.p_pos.round()))
				break
			max_e = maxi(max_e, s.enemies.size())
			max_b = maxi(max_b, s.bullets.size())
			if is_nan(s.p_pos.x) or is_nan(s.p_pos.y):
				nan = true
		best_wave = maxi(best_wave, s.wave)
		if stuck:
			break
	print("  bot: %d kosu, en iyi dalga %d, en cok dusman %d, en cok mermi %d" % [runs, best_wave, max_e, max_b])
	ok(not nan, "NaN yok")
	ok(not stuck, "hicbir dalga 3 dakikadan uzun surmedi")
	ok(max_e <= 45 and max_b < 200, "varlik sayisi sinirli")
	ok(best_wave >= 4, "bot en az 4. dalgaya ulasti (%d)" % best_wave)
	return true


## Vurulan düşman duvara ya da direğe girince ek hasar alır; kendi yürüyüşüyle duvara değen almaz.
func test_carpma() -> bool:
	var s = empty_sim()
	s.p_pos = Vector2(250, 0)
	var e = s.spawn_enemy("bolunen", Vector2(290, 0), false)
	e.hp = 5
	s._damage(e, 1, Vector2.RIGHT, 420.0 * e.r / 11.0, "kesik")
	steps(s, 12)
	ok(e.hp == 3 and s.stats.carpma == 1 and has_event(s, "slam"), "duvara carpma ek hasar (can %d)" % e.hp)
	ok(e.stun > 0.2, "carpan sersemler")
	var s2 = empty_sim()
	var e2 = s2.spawn_enemy("avci", Vector2(300, 0), false)
	e2.hp = 5
	e2.vel = Vector2(400, 0)
	s2.step(D.STEP, NO)
	ok(e2.hp == 5, "vurulmadan duvara degen hasar almaz")
	var s3 = empty_sim()
	s3.p_pos = Vector2(-60, 0)
	s3.pillars = [Vector2(60, 0)]
	var e3 = s3.spawn_enemy("avci", Vector2(5, 0), false)
	e3.hp = 5
	s3._damage(e3, 1, Vector2.RIGHT, 420.0, "kesik")
	steps(s3, 12)
	ok(e3.hp == 3, "direge carpma ek hasar (can %d)" % e3.hp)
	return true


func test_kafes() -> bool:
	ok(Sim.cage_for(1).is_empty() and Sim.cage_for(2).is_empty() and Sim.cage_for(5).is_empty() and Sim.cage_for(10).is_empty(), "ilk dalgalar ve ilk patronlar duz kafes")
	ok(Sim.cage_for(3) == ["direk"] and Sim.cage_for(4) == ["ayna"] and Sim.cage_for(6) == ["kizgin"], "desenler sirayla tanitilir")
	ok(Sim.cage_for(11).size() == 2, "10. dalgadan sonra iki desen")
	# ayna: mermi bir kez seker, ikincisinde söner
	var s = empty_sim()
	s.cage = ["ayna"]
	s.p_pos = Vector2(0, 250)
	s._fire(Vector2(300, 0), Vector2(300, 0))
	steps(s, 10)
	ok(s.bullets.size() == 1 and s.bullets[0].vel.x < 0.0, "ayna mermiyi sektirir")
	s.bullets[0].life = 9.0
	steps(s, 140)
	ok(s.bullets.is_empty(), "ikinci duvarda soner")
	# direk: mermiyi keser, yuruyeni durdurur, atilan gecer
	var d = empty_sim()
	d.pillars = [Vector2(60, 0)]
	d._fire(Vector2(150, 0), Vector2(-300, 0))
	steps(d, 60, {"move": Vector2.RIGHT, "aim": Vector2.RIGHT})
	ok(d.bullets.is_empty() and d.hp == d.max_hp, "direk siper")
	ok(d.p_pos.x < 40.0, "direk yurumeyi durdurur (%.0f)" % d.p_pos.x)
	d.step(D.STEP, {"move": Vector2.RIGHT, "aim": Vector2.RIGHT, "dash": true})
	steps(d, 12, {"move": Vector2.RIGHT, "aim": Vector2.RIGHT})
	ok(d.p_pos.x > 90.0, "atilan direkten gecer (%.0f)" % d.p_pos.x)
	# kizgin duvar: uyarida yakmaz, sonra yakar; carpan dusman 3 hasar alir
	var k = empty_sim()
	k.cage = ["kizgin"]
	k.hot_side = 1
	k.hot_warn = 1.0
	k.p_pos = Vector2(309, 0)
	steps(k, 30)
	ok(k.hp == k.max_hp, "uyari surerken yakmaz")
	steps(k, 40)
	ok(k.hp == k.max_hp - 1 and k.last_hurt == "kizgin", "kizgin duvar yakar")
	var e = k.spawn_enemy("bolunen", Vector2(290, 200), false)
	e.hp = 9
	k._damage(e, 1, Vector2.RIGHT, 420.0 * e.r / 11.0, "kesik")
	steps(k, 12)
	ok(e.hp == 9 - 1 - D.HOT_DAMAGE, "kizgin duvara carpan yanar (can %d)" % e.hp)
	return true


## Market kurallari: seviye, stok, dalga kosulu, para; eski ve bozuk kayit.
func test_market() -> bool:
	var d := Save.load_data("user://olmayan_dosya.json")
	ok(d.kivilcim == 0 and Market.seviye(d) == 1, "bos kayitla seviye 1")
	ok(not Market.al(d, "menzil"), "parasiz alinmaz")
	Market.kazan(d, {"k": 100, "p": 0})
	ok(Market.seviye(d) == 2 and Market.esik(3) == 120, "seviye toplam kazanctan")
	ok(Market.al(d, "menzil") and d.kivilcim == 40 and Market.seviye(d) == 2, "alinca para duser, seviye dusmez")
	var s := Market.durum(d, "menzil")
	ok(s.kilit and s.gerek == 3 and not s.alinir, "ikinci kademe seviye ister")
	ok(Market.al(d, "patla") and Market.sahip(d, "patla") == 1, "stok alindi")
	Market.kazan(d, {"k": 5000, "p": 20})
	ok(Market.al(d, "patla") and Market.al(d, "patla") and not Market.al(d, "patla") and Market.sahip(d, "patla") == 3, "stok ucte durur")
	ok(Market.durum(d, "gumus").kosul == 15 and not Market.al(d, "gumus"), "gumus kafes 15. dalgayi ister")
	d.best_wave = 15
	var cuzdan := [d.kivilcim, d.prizma]
	ok(Market.al(d, "gumus") and Market.renk(d, "kafes", Color.BLACK) == Color("#c3cbe8"), "kosul saglaninca alinir ve takilir")
	ok(cuzdan == [d.kivilcim, d.prizma], "efsane parasiz acilir")
	ok(Market.tak(d, "gumus") and Market.renk(d, "kafes", Color.BLACK) == Color.BLACK, "ikinci dokunus cikarir")
	ok(not Market.tak(d, "menzil"), "donanim takilmaz")
	var path := "user://test_market.json"
	d.sound = false
	Save.save_data(path, d)
	var g := Save.load_data(path)
	ok(g.kivilcim == d.kivilcim and Market.sahip(g, "patla") == 3 and Market.sahip(g, "gumus") == 1 and g.prizma == d.prizma, "kayit geri okundu")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string('{"best": 900, "best_wave": 11, "runs": 6}')
	f.close()
	g = Save.load_data(path)
	ok(g.best == 900 and g.kivilcim == 150 and g.prizma == 2, "eski kayit bir kez birikim alir")
	Save.save_data(path, g)
	ok(Save.load_data(path).kivilcim == 150, "ikinci yuklemede tekrar verilmez")
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string('{"kivilcim": "cok", "market": {"al": {"patla": 99, "yok": 3, "hucre": "x"}, "tak": {"isik": "menzil", "kafes": "gumus"}, "kapali": 4}}')
	f.close()
	g = Save.load_data(path)
	ok(g.kivilcim == 0 and Market.sahip(g, "patla") == 3 and Market.sahip(g, "hucre") == 0 and g.market.tak.is_empty(), "bozuk market kaydi temizlenir")
	var y := Save.load_data("user://olmayan_dosya.json")
	Market.kazan(y, {"k": 10, "p": 1})
	y.yarim = {"k": 25, "p": 2}
	Save.save_data(path, y)
	g = Save.load_data(path)
	ok(g.kivilcim == 35 and g.toplam == 35 and g.prizma == 3 and not g.has("yarim"), "arkadayken kapanan kosunun kazanci cuzdana gecer")
	Save.save_data(path, g)
	ok(Save.load_data(path).kivilcim == 35, "yarim kazanc bir kez verilir")
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string('{"kivilcim": 5, "market": {}, "yarim": {"k": "cok"}}')
	f.close()
	ok(Save.load_data(path).kivilcim == 5, "bozuk yarim kazanc atlanir")
	var q := Save.load_data("user://olmayan_dosya.json")
	Save.kosu(q, {"s": 300, "w": 4, "e": false, "t": "01.12", "g": ""})
	q.yarim = {"k": 7, "p": 0, "s": 420, "w": 6, "e": false, "t": "23.12", "g": "2026-12-23"}
	Save.save_data(path, q)
	g = Save.load_data(path)
	ok(g.best == 420 and g.best_wave == 6 and g.runs == 2 and g.liste[0] == [420, 6, "23.12"] and g.gunluk_best == 420 and g.kivilcim == 7, "yarida kapanan kosunun skoru rekora gecer")
	Save.save_data(path, g)
	g = Save.load_data(path)
	ok(g.runs == 2 and g.liste.size() == 2, "yarida kapanan kosu bir kez sayilir")
	Save.yarim_ekle(g, {"k": 1, "p": 0, "s": 90, "w": 2, "e": true, "t": "23.12", "g": ""})
	ok(g.best == 420 and g.best_rahat == 90 and g.gunluk_best == 420, "rahat kosu yalniz rahat rekoruna yazilir")
	for bozuk in [null, 5, [], {"s": "cok", "w": 3}, {"s": -4, "w": 1}, {"s": 50}]:
		Save.yarim_ekle(g, bozuk)
	ok(g.best_rahat == 90 and g.runs == 3 and g.kivilcim == 8, "bozuk yarim skor atlanir")
	ok(Save.load_data("user://olmayan_dosya.json").market.al.is_empty(), "varsayilan market kirlenmez")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true


## Donanim: bos `ek` ile kosu ayni; kalici urunler yalniz kendi degerini degistirir.
func test_market_donanim() -> bool:
	var a = Sim.create(77)
	var b = Sim.create(77, false, {})
	steps(a, 400)
	steps(b, 400)
	ok(a.enemies.size() == b.enemies.size() and a.p_pos == b.p_pos and a.hp == b.hp, "donanimsiz kosu ayni")
	var d := Save.load_data("user://olmayan_dosya.json")
	d.best_wave = 20
	Market.kazan(d, {"k": 9000, "p": 40})
	for u in Market.URUNLER:
		while Market.al(d, u.id):
			pass
	var ek := Market.ek(d)
	ok(ek.menzil == 3 and ek.sogut == 3 and ek.hucre == 2 and ek.cep.size() == 4 and ek.kartlar.size() == 2, "dolu donanim")
	var s = Sim.create(5, false, ek)
	ok(s.max_hp == D.P_HP + 2 and s.hp == s.max_hp and near(s.slash_reach(), 76.0), "can ve menzil")
	ok(near(s.dash_cooldown(), D.DASH_COOLDOWN * 0.79), "atilma beklemesi")
	ok(Sim.create(5, true, ek).max_hp == D.P_HP + D.EASY_HP + 2, "rahat modla toplanir")
	var gorulen := {}
	for i in 60:
		for k in s.roll_offer():
			gorulen[k] = true
	ok(gorulen.has("yanki") and gorulen.has("diken"), "yeni kartlar havuzda")
	gorulen.clear()
	for i in 60:
		for k in a.roll_offer():
			gorulen[k] = true
	ok(not gorulen.has("yanki") and not gorulen.has("diken"), "alinmadan havuza girmez")
	Market.ac_kapa(d, "patla")
	ok(not Market.ek(d).cep.has("patla"), "kapatilan stok kosuya gitmez")
	a.kills = 41
	a.wave = 6
	a.stats.olum = {"avci": 40, "cekirdek": 1}
	ok(Market.odul(a, true) == {"k": 51, "p": 2} and Market.odul(a, false).p == 1, "kazanc")
	a.easy = true
	ok(Market.odul(a, false).k == 26, "rahat modda yarisi")
	return true


## Cep isiklari ve iki yeni kart: birer kez calisir, stok olayla duser.
func test_market_cep() -> bool:
	var s = empty_sim()
	s.cep = {"patla": 1, "yavas": 1, "son": 1, "zar": 1}
	var e = s.spawn_enemy("bolunen", Vector2(60, 0), false)
	e.hp = 2
	var uzak = s.spawn_enemy("avci", Vector2(300, 300), false)
	s._fire(Vector2(100, 0), Vector2(-10, 0))
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "patla": true})
	ok(has_event(s, "patla") and s.kills == 1 and uzak.hp == uzak.max_hp, "patlama yakindakini oldurur, uzagi degil")
	ok(s.bullets.is_empty(), "yakindaki mermi silindi")
	s.events.clear()
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "patla": true})
	ok(not has_event(s, "patla"), "patlama kosuda bir kez")
	s.enemies.clear()
	s._fire(Vector2(-300, 200), Vector2(100, 0))
	s.step(D.STEP, {"move": Vector2.ZERO, "aim": Vector2.RIGHT, "yavas": true})
	var x0: float = s.bullets[0].pos.x
	steps(s, 60)
	ok(near(s.bullets[0].pos.x - x0, 35.0, 1.0), "yavas anda mermi ucte bir hizda")
	steps(s, 200)
	ok(s.yavas_t == 0.0 and not s.cep.has("yavas"), "yavaslik biter")
	s.hp = 1
	s.invuln = 0.0
	s.events.clear()
	s._hurt_player(Vector2(20, 0), "test")
	ok(s.hp == 2 and s.phase == "fight" and has_event(s, "son") and not has_event(s, "gameover"), "son kivilcim geri getirir")
	s.hp = 1
	s.invuln = 0.0
	s._hurt_player(Vector2(20, 0), "test")
	ok(s.phase == "dead" and s.hp == 0, "ikinci kez olur")
	var z = Sim.create(9)
	z.cep = {"zar": 1}
	z.phase = "upgrade"
	z.offer = z.roll_offer()
	var once: Array = z.offer.duplicate()
	once.sort()
	ok(z.zar_at(), "zar atildi")
	var sonra: Array = z.offer.duplicate()
	sonra.sort()
	ok(sonra != once and sonra.size() == 3 and not z.zar_at(), "kartlar degisti, ikinci zar yok")
	var y = empty_sim()
	y.upgrades = {"yanki": 1, "diken": 1}
	var k1 = y.spawn_enemy("avci", Vector2(80, 0), false)
	k1.hp = 9
	y._parry_counted = false
	y._parry_success(Vector2.ZERO)
	ok(k1.hp == 8, "yanki 1 hasar")
	y.invuln = 0.0
	y._hurt_player(Vector2(20, 0), "test")
	ok(k1.hp == 6 and y.hp == D.P_HP - 1, "diken 2 hasar")
	return true


## Market metinlerinin hepsinin Ingilizcesi var.
func test_market_ceviri() -> bool:
	var dil = load("res://view/dil.gd").new()
	var tablo = load("res://view/ceviri.gd")
	dil.kur(tablo.TABLO, tablo.DOKUNMA)
	dil.sec(true, false)
	var metin := ["Market: 120 kıvılcım", "+64 kıvılcım  ·  +1 prizma", "Parlaklık 3 gerekir, seninki 2", "Eksik: 40 kıvılcım + 1 prizma", "10. dalgaya ulaşman gerekir", "Kademe 1/3",
		"Stok 0/2", "sonrakine 40", "150 kıvılcım + 2 prizma", "4 prizma", "Sıradaki koşuda: açık", "Güç zarı: kartları yeniden çek (R)", "Yavaş an (Q)"]
	for g in Market.GRUPLAR:
		metin.append_array([g.ad] + ([g["not"]] if g["not"] != "" else []))
	for u in Market.URUNLER:
		metin.append_array([u.ad, u.acik])
	for k in D.EK_KARTLAR:
		metin.append_array([D.UPGRADES[k].name, D.UPGRADES[k].desc])
	var rx := RegEx.create_from_string("[çğıöşüÇĞİÖŞÜ]|kıv|priz")
	for m in metin:
		var c: String = dil.cevir(m)
		ok(c != m and rx.search(c) == null, "ceviri: %s -> %s" % [m, c])
	ok(dil.cevir("120 kıvılcım + 1 prizma") == "120 sparks + 1 prism" and dil.cevir("Yakıcı İz +") == "Burning Trail +", "tekil ve arti")
	for k in D.UPGRADE_ORDER + D.EK_KARTLAR:
		for n in range(1, int(D.UPGRADES[k].max) + 1):          # her düzeyde ad çevrilir, artı sayısı kalır
			var g: String = dil.cevir("%s %s" % [D.UPGRADES[k].name, "+".repeat(n)])
			ok(g == "%s %s" % [dil.cevir(D.UPGRADES[k].name), "+".repeat(n)] and rx.search(g) == null, "guc adi: " + g)
	dil.sec(false, false)
	ok(dil.cevir("Yavaş an (Q)") == "Yavaş an (Q)", "Turkce ayni kalir")
	return true


func test_derleme() -> bool:
	for p in ["res://main.gd", "res://view/arena_view.gd", "res://view/fx.gd", "res://view/hud.gd", "res://view/audio.gd", "res://view/market_ekrani.gd"]:
		if not FileAccess.file_exists(p):
			continue
		var sc = load(p)
		ok(sc != null and sc.can_instantiate(), "derlendi: " + p)
	return true
