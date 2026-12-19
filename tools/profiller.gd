extends SceneTree
## 8 oyuncu profili: her biri farklı bot ayarıyla gerçek simülasyonu oynar, ölçüm satırı basar.
## Kullanım: godot --headless --script res://tools/profiller.gd -- --kosu=3 [--etiket=ilk]

const Sim = preload("res://logic/sim.gd")
const Bot = preload("res://logic/bot.gd")
const D = preload("res://logic/data.gd")

const LIMIT := 1500.0
const PROFILES := {
	"siradan": {"react": 0.22, "parry": 0.3, "dodge": 0.5, "aggro": 0.6, "noise": 0.25},
	"acemi": {"react": 0.4, "parry": 0.03, "dodge": 0.15, "aggro": 0.8, "noise": 0.5, "mash": 3.0, "pick_mode": "random"},
	"hirsli": {"react": 0.1, "parry": 0.75, "dodge": 0.85, "aggro": 0.95, "noise": 0.1,
		"pick": ["keskin", "dalga", "genis", "cevik", "hiz", "iz", "yansit", "can", "sifa"]},
	"hikaye": {"react": 0.3, "parry": 0.2, "dodge": 0.45, "aggro": 0.35, "noise": 0.3,
		"pick": ["can", "sifa", "yansit", "genis", "cevik", "hiz", "keskin", "dalga", "iz"]},
	"kesifci": {"react": 0.2, "parry": 0.5, "dodge": 0.5, "aggro": 0.55, "noise": 0.2, "pick_mode": "explore", "spend": 0.6},
	"cok_harcayan": {"react": 0.2, "parry": 0.35, "dodge": 0.55, "aggro": 0.6, "noise": 0.22, "spend": 2.5,
		"pick": ["can", "cevik", "yansit", "sifa", "genis", "keskin", "hiz", "dalga", "iz"]},
	"ucretsiz": {"react": 0.25, "parry": 0.25, "dodge": 0.45, "aggro": 0.6, "noise": 0.28, "pick_mode": "first"},
	"yayinci": {"react": 0.12, "parry": 0.9, "dodge": 0.6, "aggro": 1.0, "noise": 0.15, "spend": 0.8,
		"pick": ["dalga", "yansit", "iz", "keskin", "genis", "cevik", "hiz", "can", "sifa"]},
}


func _init() -> void:
	var runs := 3
	var only := ""
	var easy := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kosu="):
			runs = int(a.split("=")[1])
		if a == "--rahat":
			easy = true
		if a.begins_with("--profil="):
			only = a.split("=")[1]
	for name in PROFILES:
		if only != "" and name != only:
			continue
		var agg := {}
		for r in runs:
			var m := play(PROFILES[name], 1000 + r * 17, easy)
			for k in m:
				if not agg.has(k):
					agg[k] = []
				agg[k].append(m[k])
		var line := "PROFIL %s%s" % [name, "(rahat)" if easy else ""]
		for k in agg:
			var vals: Array = agg[k]
			if vals[0] is Dictionary:
				var sum := {}
				for dct in vals:
					for kk in dct:
						sum[kk] = int(sum.get(kk, 0)) + int(dct[kk])
				line += " %s=%s" % [k, JSON.stringify(sum)]
			else:
				var tot := 0.0
				for v in vals:
					tot += float(v)
				line += " %s=%.2f" % [k, tot / float(vals.size())]
		print(line)
	quit()


func play(cfg: Dictionary, seed_value: int, easy: bool) -> Dictionary:
	var sim = Sim.create(seed_value, easy)
	var bot = Bot.new(cfg, seed_value * 3)
	var first60 := 0
	var big := 0
	var boss_kills := 0
	var max_mult := 1.0
	var picks := {}
	var waves_at := {}
	var hurt_wave1 := 0
	while sim.time < LIMIT and sim.phase != "dead":
		if sim.phase == "upgrade":
			var i: int = bot.choose(sim)
			if i < sim.offer.size():
				picks[sim.offer[i]] = 1
			sim.choose(i)
			continue
		sim.step(D.STEP, bot.think(sim, D.STEP))
		max_mult = maxf(max_mult, sim.mult)
		for e in sim.events:
			match e.type:
				"hurt":
					if sim.time < 60.0:
						first60 += 1
					if sim.wave == 1:
						hurt_wave1 += 1
				"parry", "guard_break":
					big += 1
				"kill":
					if e.kind in ["cekirdek", "koc"]:
						boss_kills += 1
						big += 3
					elif sim.mult >= 3.0:
						big += 1
		sim.events.clear()
	var st: Dictionary = sim.stats
	var mins := maxf(sim.time / 60.0, 0.01)
	return {
		"dalga": sim.wave, "sure_dk": sim.time / 60.0, "skor": sim.score, "oldurme_dk": float(sim.kills) / mins,
		"ilk60_hasar": first60, "dalga1_hasar": hurt_wave1,
		"isabet": float(st.isabet) / maxf(float(st.kesik), 1.0),
		"savus_basari": float(st.savus_basari) / maxf(float(st.savus), 1.0), "savus_dk": float(st.savus) / mins,
		"atilma_dk": float(st.atilma) / mins, "buyuk_an_dk": float(big) / mins, "patron": boss_kills,
		"max_carpan": max_mult, "farkli_guc": picks.size(), "hasar": st.hasar_kaynagi,
	}
