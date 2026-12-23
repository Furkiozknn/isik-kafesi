extends SceneTree
## Bot ayarlarıyla penceresiz koşular: dalga, süre, alınan hasar ve kaynakları.
##   godot --headless --path . --script res://tools/olcum.gd -- --kosu=5 --ayar=iyi
##   --donanim=1: marketin kalıcı ürünleri tam alınmış (cep ışıklarını bot kullanmaz, Son kıvılcım hariç)
const Sim = preload("res://logic/sim.gd")
const D = preload("res://logic/data.gd")
const Bot = preload("res://logic/bot.gd")

const AYAR := {
	"iyi": {},
	"orta": {"react": 0.22, "parry": 0.25, "dodge": 0.5, "aggro": 0.6, "noise": 0.25},
	"zayif": {"react": 0.35, "parry": 0.05, "dodge": 0.25, "aggro": 0.5, "noise": 0.45},
}


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var n := int(args.get("kosu", "5"))
	var ek := {"menzil": 3, "sogut": 3, "hucre": 2, "kartlar": ["yanki", "diken"], "cep": {"son": 1}} if args.has("donanim") else {}
	var names: Array = [args.ayar] if args.has("ayar") else AYAR.keys()
	for nm in names:
		var waves := []
		var times := []
		var src := {}
		for i in n:
			var s = Sim.create(1000 + i, false, ek)
			var bot = Bot.new(AYAR[nm], 2000 + i)
			while s.phase != "dead" and s.time < 1200.0:
				if s.phase == "upgrade":
					s.choose(bot.choose(s))
				s.step(D.STEP, bot.think(s, D.STEP))
				s.events.clear()
			waves.append(s.wave)
			times.append(int(s.time))
			for k in s.stats.hasar_kaynagi:
				src[k] = int(src.get(k, 0)) + int(s.stats.hasar_kaynagi[k])
		print("OLCUM %s dalga=%s sure_sn=%s hasar=%s" % [nm, str(waves), str(times), str(src)])
	quit()
