extends SceneTree
## Penceresiz mantık testleri:  godot --headless --path . --script res://tests/run_tests.gd

const Sim = preload("res://logic/sim.gd")
const D = preload("res://logic/data.gd")
const Bot = preload("res://logic/bot.gd")
const Save = preload("res://logic/save.gd")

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
		"test_skor", "test_guclendirme", "test_merhamet", "test_savus_sayim", "test_rekor", "test_bot_uzun", "test_derleme", "test_koc", "test_carpma", "test_kafes"]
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


func test_derleme() -> bool:
	for p in ["res://main.gd", "res://view/arena_view.gd", "res://view/fx.gd", "res://view/hud.gd", "res://view/audio.gd"]:
		if not FileAccess.file_exists(p):
			continue
		var sc = load(p)
		ok(sc != null and sc.can_instantiate(), "derlendi: " + p)
	return true
