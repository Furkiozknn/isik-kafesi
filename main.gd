extends Node2D
## Işık Kafesi ana sahnesi: durumlar (menü, oyun, duraklama, güçlendirme, bitiş), girdi, vuruş duraksaması,
## ekran sarsıntısı ve deneme modu. Simülasyon logic/sim.gd içinde; burası yalnızca bağlar ve gösterir.
## Geliştirici kancaları ("--" sonrası): --bot (deneme modunu doğrudan aç), --nosave, --sound,
## --fps=N (N sn deneme modunda kare süresi ölçümü), --tohum=N, --script="1 key enter;3 shot ad;5 quit" (play [tek|gunluk], duel, next).

const Sim = preload("res://logic/sim.gd")
const D = preload("res://logic/data.gd")
const Bot = preload("res://logic/bot.gd")
const Save = preload("res://logic/save.gd")
const Market = preload("res://logic/market.gd")
const ArenaView = preload("res://view/arena_view.gd")
const Fx = preload("res://view/fx.gd")
const Hud = preload("res://view/hud.gd")
const Audio = preload("res://view/audio.gd")
const P = preload("res://view/palet.gd")

const SAVE_PATH := "user://isik_kafesi.json"
const CENTER := Vector2(640.0, 360.0)

var sim
var bot = null                       # deneme modunda girdi üreten bot
var state := "menu"                  # menu | play | pause | over | sahne | market
var market_donus := "menu"           # market kapanınca dönülecek ekran
var odul := {}                       # son koşunun kazancı: {k, p}
var save := {}
var arena: Node2D
var fx: Node2D
var hud: Control
var audio: Node
var hitstop := 0.0
var shake := 0.0
var shake_off := Vector2.ZERO
var args := {}
var dev := false
var no_save := false
var new_best := false
var mode := "tek"                    # tek | gunluk | duello
var duel := {"turn": 1, "seed": 0, "easy": false, "scores": [0, 0], "waves": [0, 0], "done": false}
var daily_date := ""
var new_daily := false
var demo_runs := 0
var demo_best := 0
var _pressed := {"slash": false, "dash": false, "parry": false, "patla": false, "yavas": false}
var _mouse_t := 99.0
var _last_mouse := Vector2.ZERO
var _script: Array = []
var _t0 := 0
var _fps_left := -1.0
var _frame_ms: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	dev = args.has("script") or args.has("fps") or args.has("bot")
	no_save = dev or args.has("nosave")
	_setup_input()
	save = Save.load_data(SAVE_PATH) if not no_save else Save.DEFAULT.duplicate(true)
	if OS.has_feature("web") and not no_save:
		_tarayici_kaydi()
	sim = Sim.create()
	arena = ArenaView.new()
	arena.position = CENTER
	add_child(arena)
	fx = Fx.new()
	arena.add_child(fx)
	arena.setup(self)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	layer.add_child(hud)
	hud.setup(self)
	dokun = preload("res://view/dokunmatik.gd").new()
	dokun.duzen = _dokun_duzen
	dokun.fare_gecir = false
	dokun.durak_yeri = Vector2(1.0, 0.0)
	dokun.durak_kay = Vector2(-60, 300)
	add_child(dokun)
	ortak = preload("res://view/ortak.gd").new()
	ortak.taban = 0.5
	ortak.adres = "https://furkiozknn.github.io/isik-kafesi/"
	ortak.kaynak = ["Abstraction · FREE Music Loop Bundle · tallbeard.itch.io · CC0", "Polar_34 · Futuristic Sound Effects · polar-34.itch.io · CC0"]
	ortak.menude = func() -> bool: return state in ["menu", "pause"]
	ortak.ana_menude = func() -> bool: return state == "menu"
	ortak.ara_ver = _ara_ver
	ortak.paylas = _paylas_metni
	ortak.kose = Vector2(1, 1)
	add_child(ortak)
	# Sağ paneldeki boşluğa sığsın, menü kutusunun köşesini örtmesin: görüntü düğmesi kendi satırında.
	ortak._ses_y.custom_minimum_size.x = 84
	if ortak._goruntu_d != null:
		ortak._goruntu_d.reparent(ortak._yigin)
		ortak._goruntu_d.size_flags_horizontal = Control.SIZE_SHRINK_END
	ara = preload("res://view/ara_sahne.gd").new()
	add_child(ara)
	sahneler = preload("res://view/sahneler.gd").new(self)
	audio = Audio.new()
	add_child(audio)
	audio.setup(self)
	renkler()
	_t0 = Time.get_ticks_msec()
	if args.has("script"):
		var acc := 0.0
		for part in str(args.script).split(";", false):
			var bits := part.strip_edges().split(" ", false)
			if bits.size() >= 2:
				acc = float(bits[0])
				_script.append({"t": acc, "cmd": bits.slice(1)})
	if args.has("bot") or args.has("fps"):
		start_game(true)
	if args.has("fps"):
		_fps_left = float(args.fps)
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	set_state(state)


# ------------------------------------------------------------------ girdi

var dokun: CanvasLayer             # telefon tuşları
var ortak: CanvasLayer             # dil, ses seviyesi, paylaşma
var ara: CanvasLayer               # ara sahne bantları ve yazısı
var sahneler


## Oyun sonunda paylaşılacak cümle.
func _paylas_metni() -> String:
	if state != "over" or bot != null or no_save:
		return ""
	return "Işık Kafesi'nde %d puan yaptım, %d. dalgaya ulaştım. Geçebilir misin?" % [sim.score, sim.wave]

## Telefonda ekranda görünecek tuşlar. Güç seçimi kartlara dokunarak yapılır.
func _dokun_duzen() -> Array:
	if state != "play" or bot != null or sim.phase == "upgrade":
		return []
	var d := [{"ad": "Vur", "tus": KEY_J}, {"ad": "Atıl", "tus": KEY_SPACE}, {"ad": "Savuştur", "tus": KEY_K}]
	var yerler: Array = dokun.YERLER.slice(0, 3)       # cep ışıklarının yeri biri kullanılınca da değişmez
	if sim.cep.has("patla"):
		d.append({"ad": "Patla", "tus": KEY_F})
		yerler.append(dokun.YERLER[3])
	if sim.cep.has("yavas"):
		d.append({"ad": "Yavaş", "tus": KEY_Q})
		yerler.append(Vector2(-1030, -320))            # sol panelin boş yeri: arenayı örtmez
	dokun.yerler = yerler
	return d


## Dokunmatikte nişan: en yakın düşman (yoksa hareket yönü).
func _yakin_nisan(mv: Vector2) -> Vector2:
	var en := mv
	var en_d := 260.0
	for e in sim.enemies:
		var d: float = e.pos.distance_to(sim.p_pos)
		if d < en_d:
			en_d = d
			en = e.pos - sim.p_pos
	return en


func _setup_input() -> void:
	var map := {
		"sol": [KEY_A, KEY_LEFT], "sag": [KEY_D, KEY_RIGHT], "yukari": [KEY_W, KEY_UP], "asagi": [KEY_S, KEY_DOWN],
		"vur": [KEY_J, KEY_Z], "atil": [KEY_SPACE, KEY_SHIFT, KEY_L], "savus": [KEY_K, KEY_X, KEY_E], "durdur": [KEY_ESCAPE, KEY_P],
		"patla": [KEY_F], "yavas": [KEY_Q],
	}
	for act in map:
		if not InputMap.has_action(act):
			InputMap.add_action(act, 0.25)
		for k in map[act]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(act, ev)
	var joy_axes := {"sol": [JOY_AXIS_LEFT_X, -1.0], "sag": [JOY_AXIS_LEFT_X, 1.0], "yukari": [JOY_AXIS_LEFT_Y, -1.0], "asagi": [JOY_AXIS_LEFT_Y, 1.0]}
	for act in joy_axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = joy_axes[act][0]
		jm.axis_value = joy_axes[act][1]
		InputMap.action_add_event(act, jm)
	var dpad := {"sol": JOY_BUTTON_DPAD_LEFT, "sag": JOY_BUTTON_DPAD_RIGHT, "yukari": JOY_BUTTON_DPAD_UP, "asagi": JOY_BUTTON_DPAD_DOWN}
	for act in dpad:
		var jd := InputEventJoypadButton.new()
		jd.button_index = dpad[act]
		InputMap.action_add_event(act, jd)
	var buttons := {"vur": [JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER], "atil": [JOY_BUTTON_A, JOY_BUTTON_LEFT_SHOULDER],
		"savus": [JOY_BUTTON_B, JOY_BUTTON_Y], "durdur": [JOY_BUTTON_START],
		"patla": [JOY_BUTTON_RIGHT_STICK], "yavas": [JOY_BUTTON_LEFT_STICK]}
	for act in buttons:
		for b in buttons[act]:
			var jb := InputEventJoypadButton.new()
			jb.button_index = b
			InputMap.action_add_event(act, jb)
	var mouse := {"vur": MOUSE_BUTTON_LEFT, "savus": MOUSE_BUTTON_RIGHT}
	for act in mouse:
		var mb := InputEventMouseButton.new()
		mb.button_index = mouse[act]
		InputMap.action_add_event(act, mb)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse_t = 0.0
	if ev.is_echo():
		return
	if state == "play" and bot == null:
		if ev.is_action_pressed("vur"):
			_pressed.slash = true
		if ev.is_action_pressed("atil"):
			_pressed.dash = true
		if ev.is_action_pressed("savus"):
			_pressed.parry = true
		if ev.is_action_pressed("patla"):
			_pressed.patla = true
		if ev.is_action_pressed("yavas"):
			_pressed.yavas = true
	if ev.is_action_pressed("durdur"):
		match state:
			"play":
				if bot != null:
					set_state("menu")
				elif sim.phase == "fight":
					set_state("pause")
			"pause":
				set_state("play")
			"over":
				set_state("menu")
			"market":
				market_kapat()
		get_viewport().set_input_as_handled()
		return
	if state == "play" and bot != null and (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventScreenTouch) and ev.is_pressed() and not dev:
		set_state("menu")          # deneme modunu herhangi bir tuş ya da dokunuş bitirir
		return
	if state == "play" and sim.phase == "upgrade" and bot == null:
		for i in 3:
			if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_1 + i:
				pick_upgrade(i)
		if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_R:
			zar_at()
	if state in ["menu", "over"] and ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_B:
		market_ac()
		return
	if state == "over" and ev is InputEventKey and ev.pressed and ev.physical_keycode in [KEY_R, KEY_ENTER]:
		duel_next()


func _gather_input() -> Dictionary:
	var mv := Input.get_vector("sol", "sag", "yukari", "asagi")
	var aim_v := Vector2.ZERO
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.35:
		aim_v = stick
	elif dokun.aktif:
		aim_v = _yakin_nisan(mv)
	elif _mouse_t < 2.0:
		var mp := arena.get_local_mouse_position()
		aim_v = mp - sim.p_pos
	elif mv.length() > 0.2:
		aim_v = mv                 # yalnız klavye: hareket yönüne vurur
	var tut: bool = dokun.aktif and Input.is_physical_key_pressed(KEY_J)     # parmak Vur düğmesinde: art arda vurur, hızı aynı
	var out := {"move": mv, "aim": aim_v, "slash": _pressed.slash or tut, "dash": _pressed.dash, "parry": _pressed.parry, "patla": _pressed.patla, "yavas": _pressed.yavas}
	for a in _pressed:
		_pressed[a] = false
	return out


# ------------------------------------------------------------------ durumlar

func start_game(demo: bool, m: String = "") -> void:
	if m != "":
		mode = m
	if demo:
		mode = "tek"
	var tohum := int(args.get("tohum", "0"))   # geliştirici: --tohum=N ile aynı koşu (önce/sonra görüntüsü)
	var easy := bool(save.get("easy", false)) and not demo
	if mode == "gunluk":
		var d := Time.get_date_dict_from_system()
		daily_date = "%04d-%02d-%02d" % [d.year, d.month, d.day]
		tohum = Save.daily_seed(daily_date)
		easy = false                       # günlük herkes için Normal
	elif mode == "duello":
		if duel.turn == 1:
			if duel.seed == 0:
				duel.seed = tohum if tohum != 0 else (randi() % 900000 + 1000)
			duel.easy = easy
		tohum = duel.seed
		easy = duel.easy
	var ek := Market.ek(save) if mode == "tek" and not demo else {}      # günlük koşu ve düello eşit kalır
	sim = Sim.create(tohum, easy, ek)
	for a in _pressed:
		_pressed[a] = false
	bot = Bot.new({}, tohum if tohum != 0 else randi()) if demo else null
	hitstop = 0.0
	new_best = false
	new_daily = false
	fx.clear()
	arena.reset()
	hud.fade_in()
	set_state("play")
	if audio != null:
		audio.play("wave")


## Menüdeki "Oyna": ilk seferde giriş sahnesi, sonra koşu.
func oyna_tek() -> void:
	if not no_save and ara.ilk("giris"):
		sahneler.giris(start_game.bind(false, "tek"))
	else:
		start_game(false, "tek")


func hikaye() -> void:
	sahneler.giris(func() -> void:
		sim = Sim.create()
		fx.clear()
		arena.reset()
		set_state("menu"))


func set_state(s: String) -> void:
	state = s
	if s == "pause":
		_yarim_yaz()
	if hud != null:
		hud.state_changed(s)
	if audio != null:
		audio.music_mode("combat" if s == "play" else "calm")


func pick_upgrade(i: int) -> void:
	if sim.choose(i):
		if audio != null:
			audio.play("upgrade")
		hud.state_changed(state)


## Güç zarı: üç kartı bir kez yeniden çeker.
func zar_at() -> void:
	if bot == null and sim.zar_at():
		Market.kullan(save, "zar")
		kaydet()
		if audio != null:
			audio.play("whiff")
		hud.state_changed(state)


# ------------------------------------------------------------------ market

func market_ac() -> void:
	market_donus = state
	set_state("market")


func market_kapat() -> void:
	set_state(market_donus)


func kaydet() -> void:
	if not no_save:
		Save.save_data(SAVE_PATH, save)


## Marketten alınan ışık ve kafes rengini görünüme verir.
func renkler() -> void:
	arena.isik = Market.renk(save, "isik", P.OYUNCU)
	arena.kafes = Market.renk(save, "kafes", P.KAFES)
	fx.isik = arena.isik


## Koşunun kazancını cüzdana ekler. Düello ve izlemede kazanç yoktur.
func _kazanc(rekor: bool) -> void:
	save.erase("yarim")
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.removeItem('%s')}catch(e){}" % YARIM, true)
	odul = Market.odul(sim, rekor) if bot == null and mode != "duello" else {}
	if not odul.is_empty():
		Market.kazan(save, odul)


## Uygulama arkaya atılınca ya da sekme gizlenince: dövüş durur, koşunun kazancı ve skoru kenara yazılır.
func _ara_ver() -> void:
	if bot != null or state not in ["play", "pause"]:
		return
	if state == "play" and sim.phase == "fight":
		set_state("pause")
	else:
		_yarim_yaz()


const YARIM := "isik_kafesi_yarim"
## Sekme gizlenince haber verir; kaydın yer açmak için silinmemesini ister (Firefox bunu pencereyle sorduğu için orada istenmez).
const KALICI := """(()=>{const g=()=>{try{window.isikGizli()}catch(e){}};document.addEventListener('visibilitychange',()=>{if(document.hidden)g()});addEventListener('pagehide',g);
try{const s=navigator.storage;if(s&&s.persist&&!/firefox/i.test(navigator.userAgent))s.persist().catch(()=>{})}catch(e){}})()"""
var _gizli_cb: JavaScriptObject   # başvuru tutulmazsa tarayıcı geri çağrısı silinir


## Süren koşunun kazancı ve skoru; oyun kapanırsa sonraki açılışta cüzdana ve rekora geçer.
## Tarayıcıda dosya diske bir sonraki karede iner, kapanan sayfada o kare gelmez: hemen yazılan localStorage kullanılır.
func _yarim_yaz() -> void:
	if bot != null or no_save or mode == "duello":
		return
	var y := Market.odul(sim, false)
	y.merge(_kosu())
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('%s',%s)}catch(e){}" % [YARIM, JSON.stringify(JSON.stringify(y))], true)
	else:
		save.yarim = y
		kaydet()


func _tarayici_kaydi() -> void:
	var v: Variant = JavaScriptBridge.eval("(()=>{try{const v=localStorage.getItem('%s')||'';localStorage.removeItem('%s');return v}catch(e){return ''}})()" % [YARIM, YARIM], true)
	var j := JSON.new()
	if v is String and v != "" and j.parse(v) == OK:
		Save.yarim_ekle(save, j.data)
		kaydet()
	_gizli_cb = JavaScriptBridge.create_callback(func(_a: Array) -> void: _ara_ver())
	JavaScriptBridge.get_interface("window").isikGizli = _gizli_cb
	JavaScriptBridge.eval(KALICI, true)


## Koşunun rekor tutmaya yeten özeti.
func _kosu() -> Dictionary:
	var gun := Time.get_date_dict_from_system()
	return {"s": sim.score, "w": sim.wave, "e": sim.easy, "t": "%02d.%02d" % [gun.day, gun.month], "g": daily_date if mode == "gunluk" else ""}


## Duraklatmadan menüye: koşu yarım kalır ama toplanan kıvılcım ve geçilen rekor kalır.
func birak() -> void:
	if bot == null and mode != "duello" and sim.score > 0:
		Save.kosu(save, _kosu())
	_kazanc(false)
	kaydet()
	set_state("menu")


## Sıralı düello: 1. oyuncu ölünce sıra 2.'ye geçer, ikisi bitince sonuç.
func start_duel() -> void:
	duel = {"turn": 1, "seed": 0, "easy": false, "scores": [0, 0], "waves": [0, 0], "done": false}
	start_game(false, "duello")


func duel_next() -> void:
	if mode != "duello":
		start_game(false)
	elif duel.turn == 2 and duel.done:
		start_duel()                       # rövanş: yeni tohum
	else:
		duel.turn = 2
		start_game(false, "duello")


var sira := -1   # son koşunun en iyi beşteki yeri


func _finish_run() -> void:
	if bot == null and mode == "duello":
		var i: int = duel.turn - 1
		duel.scores[i] = sim.score
		duel.waves[i] = sim.wave
		duel.done = duel.turn == 2
	if bot == null:
		var r := Save.kosu(save, _kosu())
		new_best = r[0]
		sira = r[1]
		new_daily = r[2]
		_kazanc(new_best)
		kaydet()
	if mode == "tek" and not no_save and ara.ilk("sonme"):
		sahneler.sonme(set_state.bind("over"))
	elif mode == "tek" and new_best and sim.wave >= 5 and not dev:
		sahneler.rekor(set_state.bind("over"))
	else:
		set_state("over")


func best_score() -> int:
	var rahat: bool = sim.easy if sim != null and state in ["play", "pause", "over"] else bool(save.get("easy", false))
	return int(save.get("best_rahat" if rahat else "best", 0))


func toggle_easy() -> void:
	save.easy = not bool(save.get("easy", false))
	if not no_save:
		Save.save_data(SAVE_PATH, save)


func toggle_sound() -> void:
	save.sound = not bool(save.get("sound", true))
	audio.set_enabled(save.sound)
	if not no_save:
		Save.save_data(SAVE_PATH, save)


# ------------------------------------------------------------------ döngü

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	if sim.phase == "upgrade":
		if bot != null:
			pick_upgrade(bot.choose(sim))
		return
	if hitstop > 0.0:
		hitstop -= delta
		return
	var input: Dictionary = bot.think(sim, D.STEP) if bot != null else _gather_input()
	sim.step(D.STEP, input)
	var patron := false
	for e in sim.events:
		_on_event(e)
		patron = patron or (e.type == "boss" and e.kind == "cekirdek")
	sim.events.clear()
	if sim.phase == "upgrade":             # dalga bitti: buraya kadarki kazanç ve skor kenarda dursun
		_yarim_yaz()
	if patron and bot == null and mode == "tek" and not no_save and ara.ilk("patron"):
		sahneler.patron(set_state.bind("play"))
	if sim.phase == "dead":
		if bot != null:
			demo_runs += 1
			demo_best = maxi(demo_best, sim.wave)
			start_game(true)       # deneme modu kendiliğinden yeniden başlar
		else:
			_finish_run()


func _process(delta: float) -> void:
	_mouse_t += delta
	if _fps_left > 0.0:
		_frame_ms.append(delta * 1000.0)
		_fps_left -= delta
		if _fps_left <= 0.0:
			_report_fps()
	shake = maxf(shake - delta * 30.0, 0.0)
	var s := shake * shake * 0.08
	shake_off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * minf(s, 14.0)
	if state != "sahne":
		arena.position = CENTER + shake_off
	_run_script()


func _on_event(e: Dictionary) -> void:
	match e.type:
		"hitstop":
			hitstop = maxf(hitstop, float(e.t))
		"shake":
			shake = maxf(shake, float(e.amount))
		"patla", "yavas", "son":
			Market.kullan(save, e.type)
			kaydet()
	fx.on_event(e)
	arena.on_event(e)
	hud.on_event(e)
	audio.on_event(e)


# ------------------------------------------------------------------ geliştirici

func _run_script() -> void:
	if _script.is_empty():
		return
	var now := float(Time.get_ticks_msec() - _t0) / 1000.0
	while not _script.is_empty() and now >= float(_script[0].t):
		_run_cmd(_script.pop_front().cmd)


func _run_cmd(c: PackedStringArray) -> void:
	match c[0]:
		"shot":
			_shot(c[1])
		"play":
			start_game(false, c[1] if c.size() > 1 else "tek")
		"duel":
			start_duel()
		"next":
			duel_next()
		"demo":
			start_game(true)
		"menu":
			set_state("menu")
		"hud":
			hud.visible = c[1] == "1"
		"own":
			bot = null                     # deneme koşusunu oyuncuya devret (görüntü için)
		"hidehint":
			hud.hint_l.visible = false
		"runs":
			save.runs = int(c[1])          # ilk koşu ipuçlarını görüntülemek için (yalnız bellekte)
		"easy":
			toggle_easy()
			hud.state_changed(state)
		"pause":
			set_state("pause")
		"market":
			market_ac()
		"para":                            # para <kıvılcım> <prizma> <en iyi dalga>
			save.kivilcim = int(c[1])
			save.toplam = int(c[1])
			save.prizma = int(c[2])
			save.best_wave = int(c[3])
		"al":
			for id in c.slice(1):
				print("AL %s=%s" % [id, Market.al(save, id)])
			renkler()
			hud.state_changed(state)
		"kaydir":
			hud.market.liste.scroll_vertical = int(c[1])
		"wave":
			sim.enemies.clear()
			sim.start_wave(int(c[1]))
		"spawn":
			sim.spawn_enemy(c[1], Vector2(float(c[2]), float(c[3])), false)
		"upgrade":
			sim.enemies.clear()            # gerçek dalga sonu gibi: alan temiz
			sim.bullets.clear()
			sim.budget = 0
			sim.phase = "upgrade"
			sim.offer = sim.roll_offer()
			hud.state_changed(state)
		"die":
			sim.hp = 1
			sim.invuln = 0.0
			sim._hurt_player(sim.p_pos + Vector2(1, 0), c[1] if c.size() > 1 else "test")   # die [kaynak]
			for ev in sim.events:
				_on_event(ev)
			sim.events.clear()
			_finish_run()
		"window":
			DisplayServer.window_set_size(Vector2i(int(c[1]), int(c[2])))
		"key":
			var ev := InputEventKey.new()
			ev.physical_keycode = OS.find_keycode_from_string(c[1])
			ev.keycode = ev.physical_keycode
			ev.pressed = true
			Input.parse_input_event(ev)
			var up := ev.duplicate()
			up.pressed = false
			Input.parse_input_event(up)
		"info":
			print("BILGI durum=%s faz=%s dalga=%d skor=%d can=%d dusman=%d mermi=%d oyun_sn=%.0f deneme_kosu=%d deneme_en_iyi=%d parcacik=%d bellek_mb=%.1f" % [state, sim.phase, sim.wave, sim.score, sim.hp, sim.enemies.size(), sim.bullets.size(), sim.time, demo_runs, demo_best, fx.count(), OS.get_static_memory_usage() / 1048576.0])
		"quit":
			get_tree().quit()


func _shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ekran"))
	img.save_png("res://ekran/%s.png" % name_)
	print("EKRAN: res://ekran/%s.png" % name_)


func _report_fps() -> void:
	var a: Array = _frame_ms.duplicate()
	a.sort()
	var n := a.size()
	var total := 0.0
	for v in a:
		total += v
	var avg := total / float(maxi(n, 1))
	print("FPS_OLCUM kare=%d ort_fps=%.1f ort_ms=%.2f medyan_ms=%.2f p99_ms=%.2f maks_ms=%.2f dusman=%d mermi=%d parcacik=%d cizim=%d" % [
		n, 1000.0 / avg, avg, a[n / 2], a[int(n * 0.99)], a[n - 1], sim.enemies.size(), sim.bullets.size(), fx.count(),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	get_tree().quit()
