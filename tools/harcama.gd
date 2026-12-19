extends SceneTree
## Varsayımsal harcama senaryosu (DEGERLENDIRME 2b). Oyunda mağaza yok; alımlar yalnız burada simüle edilir.
## Aynı beceri (sıradan bot), üç harcama düzeyi:
##   bedava: hiçbir şey almaz
##   az: ilk ölümde bir kez "devam" (canı doldurup aynı dalgadan sürer)
##   bol: başlangıç paketi (Geniş Yay 1, Keskin Kenar 1, Sağlam Çekirdek 1) + sınırsız devam
## Kullanım: godot --headless --script res://tools/harcama.gd -- --kosu=5

const Sim = preload("res://logic/sim.gd")
const Bot = preload("res://logic/bot.gd")
const D = preload("res://logic/data.gd")

const LIMIT := 1500.0
const SKILL := {"react": 0.22, "parry": 0.3, "dodge": 0.5, "aggro": 0.6, "noise": 0.25}
const KINDS := ["avci", "mizrak", "nisanci", "bolunen", "kalkan", "cekirdek", "koc"]


func _init() -> void:
	var runs := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kosu="):
			runs = int(a.split("=")[1])
	for level in ["bedava", "az", "bol"]:
		var agg := {}
		for r in runs:
			var m := play(level, 2000 + r * 31)
			for k in m:
				if not agg.has(k):
					agg[k] = []
				agg[k].append(float(m[k]))
		var line := "HARCAMA %s" % level
		for k in agg:
			var tot := 0.0
			var reached := 0
			for v in agg[k]:
				if v >= 0.0:
					tot += v
					reached += 1
			line += " %s=%s" % [k, ("%.2f" % (tot / float(reached))) if reached > 0 else "-"]
			if k.ends_with("_dk") and reached < agg[k].size():
				line += "(%d/%d)" % [reached, agg[k].size()]
		print(line)
	quit()


func play(level: String, seed_value: int) -> Dictionary:
	var sim = Sim.create(seed_value)
	var bot = Bot.new(SKILL, seed_value * 7)
	var revives_left := 0
	if level == "az":
		revives_left = 1
	elif level == "bol":
		revives_left = 9999
		sim.upgrades = {"genis": 1, "keskin": 1, "can": 1}
		sim.max_hp += 1
		sim.hp = sim.max_hp
	var revives := 0
	var first_death_wave := -1.0
	var seen := {}
	var t_boss := -1.0
	var t_kinds := -1.0
	var t_all_up := -1.0
	var last_new := 0.0
	var longest_gap := 0.0
	var total_levels := 0
	for k in D.UPGRADE_ORDER:
		total_levels += int(D.UPGRADES[k].max)
	while sim.time < LIMIT:
		if sim.phase == "dead":
			if first_death_wave < 0.0:
				first_death_wave = sim.wave
			if revives_left <= 0:
				break
			revives_left -= 1
			revives += 1
			sim.phase = "fight"
			sim.hp = sim.max_hp
			sim.invuln = 2.0
			sim.bullets.clear()
			continue
		if sim.phase == "upgrade":
			sim.choose(bot.choose(sim))
			var lv := 0
			for k in D.UPGRADE_ORDER:
				lv += sim.lvl(k)
			if lv >= total_levels and t_all_up < 0.0:
				t_all_up = sim.time
				longest_gap = maxf(longest_gap, sim.time - last_new)
				last_new = sim.time
			continue
		sim.step(D.STEP, bot.think(sim, D.STEP))
		for e in sim.events:
			if e.type == "spawn" and not seen.has(e.kind) and e.kind in KINDS:
				seen[e.kind] = true
				longest_gap = maxf(longest_gap, sim.time - last_new)
				last_new = sim.time
				if seen.size() == KINDS.size() and t_kinds < 0.0:
					t_kinds = sim.time
			elif e.type == "kill" and e.kind in ["cekirdek", "koc"]:
				if t_boss < 0.0:
					t_boss = sim.time
				if sim.wave / D.BOSS_EVERY <= 3:      # her yeni desenli patron bir yenilik
					longest_gap = maxf(longest_gap, sim.time - last_new)
					last_new = sim.time
		sim.events.clear()
	longest_gap = maxf(longest_gap, sim.time - last_new)
	return {
		"dalga": sim.wave, "sure_dk": sim.time / 60.0, "skor": sim.score, "devam": revives,
		"ilk_olum_dalga": first_death_wave,
		"ilk_patron_dk": t_boss / 60.0 if t_boss >= 0.0 else -1.0,
		"tum_dusman_dk": t_kinds / 60.0 if t_kinds >= 0.0 else -1.0,
		"tum_guc_dk": t_all_up / 60.0 if t_all_up >= 0.0 else -1.0,
		"en_uzun_yeniliksiz_dk": longest_gap / 60.0,
	}
