extends RefCounted
## Işık Kafesi'nin ara sahneleri: karanlık laboratuvarda kalan son soğuk ışık. Kafesin kendi çizimi ve kendi benzetimi kullanılır.
## Giriş ilk "Oyna"da, Çekirdek ilk kez gelince, sönme ilk yenilgide birer kez; 5. dalgadan sonra kırılan her rekorda kısa kapanış.
## Yalnız tek kişilik koşuda; günlük koşu ve düelloda açılmaz.

const Sim = preload("res://logic/sim.gd")
const D = preload("res://logic/data.gd")
const Bot = preload("res://logic/bot.gd")
const P = preload("res://view/palet.gd")

var main
var _adim := 0.0


func _init(m) -> void:
	main = m


static func _y(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func _bak(odak: Vector2, olcek: float) -> void:
	var b: Vector2 = main.arena.get_viewport_rect().size
	var s := olcek * minf(b.y / 720.0, b.x / 1280.0 * 1.6)      # dik ekranda kafes enine sığar
	main.arena.scale = Vector2(s, s)
	main.arena.position = Vector2(b.x * 0.5, b.y * 0.47) - odak * s + main.shake_off


func _isik(k: float) -> void:
	main.arena.modulate = Color(k, k, k)


## Benzetimi gerçek hızında yürütür; vuruş ve patlamalar oyundaki gibi görünür ve duyulur.
func _yurut(dt: float, bot) -> void:
	_adim += dt
	while _adim >= D.STEP:
		_adim -= D.STEP
		var sim = main.sim
		if sim.phase == "upgrade":
			sim.choose(0)
		sim.hp = sim.max_hp
		sim.step(D.STEP, bot.think(sim, D.STEP))
		for e in sim.events:
			main._on_event(e)
		sim.events.clear()


func _ac(l: Array, bitti: Callable, koru := 0.35) -> void:
	main.state = "sahne"
	main.hud.visible = false
	main.ara.oyna(l, func() -> void:
		main.arena.scale = Vector2.ONE
		main.arena.position = main.CENTER
		main.arena.guc = 1.0
		_isik(1.0)
		main.hud.visible = true
		bitti.call(), koru)


func giris(bitti: Callable) -> void:
	main.sim = Sim.create(9)
	main.bot = null
	main.fx.clear()
	main.arena.reset()
	var sim = main.sim
	sim.events.clear()
	sim.aim = Vector2.UP
	var bot = Bot.new({}, 9)
	_ac([
		{"sure": 3.6, "yazi": "Laboratuvarda gece. Bütün ışıklar söndü, biri hariç.", "kare": func(k: float, _t: float, _dt: float) -> void:
				_isik(lerpf(0.12, 0.6, _y(k)))
				sim.aim = Vector2.UP.rotated(sin(k * 5.0) * 0.5)
				_bak(Vector2(0, -20.0 * k), lerpf(4.2, 2.2, _y(k)))},
		{"sure": 3.8, "yazi": "Kafes seni korumak için örüldü. Sıcak olanlar yine de sızdı.", "gir": func() -> void:
				main.audio.play("dalga")
				main.arena.wave_pulse = 1.0
				var turler := ["avci", "mizrak", "avci", "bolunen", "nisanci", "avci", "mizrak", "kalkan", "avci", "nisanci"]
				for i in turler.size():
					var e = sim.spawn_enemy(turler[i], Vector2.from_angle(TAU * i / 10.0 + 0.3) * (250.0 if i % 2 else 215.0))
					e.spawn_t = 0.5 + i * 0.14,
			"kare": func(k: float, _t: float, dt: float) -> void:
				for e in sim.enemies:
					e.spawn_t = maxf(0.0, e.spawn_t - dt)
					var yon: Vector2 = sim.p_pos - e.pos
					e.angle = yon.angle()
					if e.spawn_t <= 0.0:
						e.vel = yon.normalized() * e.speed * 0.3
						e.pos += e.vel * dt
				sim.aim = sim.aim.rotated(dt * 2.4)
				_isik(lerpf(0.6, 1.0, minf(1.0, k * 2.0)))
				_bak(Vector2.ZERO, lerpf(1.25, 0.95, _y(k)))},
		{"sure": 4.2, "yazi": "Kes, atıl, savuştur. Kendi mermileri de onlara döner.", "gir": func() -> void:
				sim.enemies.clear()
				sim.start_wave(6)
				sim.spawn_t = 0.0
				for i in 200:
					if sim.phase == "upgrade":
						sim.choose(0)
					sim.hp = sim.max_hp
					sim.step(D.STEP, bot.think(sim, D.STEP))
				sim.events.clear(),
			"kare": func(k: float, _t: float, dt: float) -> void:
				_yurut(dt, bot)
				_bak(sim.p_pos * 0.7, lerpf(1.7, 1.45, k))},
		{"sure": 3.4, "yazi": "Dalga dalga gelecekler. Ne kadar yanabilirsin?", "kare": func(k: float, _t: float, dt: float) -> void:
				_yurut(dt, bot)
				_isik(lerpf(1.0, 0.75, k))
				_bak(sim.p_pos * 0.5 * (1.0 - _y(k)), lerpf(1.2, 0.62, _y(k)))},
	], bitti)


## İlk Çekirdek: dalga başlarken kafes durur, patron uyanır. Benzetim ilerlemez.
func patron(bitti: Callable) -> void:
	var sim = main.sim
	var e = null
	for q in sim.enemies:
		if q.kind == "cekirdek":
			e = q
	if e == null:
		bitti.call()
		return
	var sakla := [e.spawn_t, e.angle]
	_ac([
		{"sure": 3.2, "yazi": "Kafes bir ışık daha tutuyormuş: Çekirdek.", "gir": func() -> void: main.audio.play("patron"),
			"kare": func(k: float, _t: float, _dt: float) -> void:
				e.spawn_t = 0.8 * maxf(0.0, 1.0 - k * 2.4)
				e.angle = sakla[1] + k * 2.0
				_isik(lerpf(0.5, 1.0, minf(1.0, k * 2.4)))
				_bak(e.pos * 0.9, lerpf(1.6, 3.0, _y(k)))},
		{"sure": 3.0, "yazi": "O hiç soğumaz. Burada ikinize yer yok.", "gir": func() -> void: main.arena.wave_pulse = 1.0,
			"kare": func(k: float, _t: float, _dt: float) -> void:
				e.spawn_t = 0.0
				e.angle = sakla[1] + 2.0 + k * 2.5
				sim.aim = (e.pos - sim.p_pos).normalized()
				_bak((e.pos * 0.9).lerp((e.pos + sim.p_pos) * 0.5, _y(k)), lerpf(2.6, 1.1, _y(k)))},
	], func() -> void:
		e.spawn_t = sakla[0]
		e.angle = sakla[1]
		bitti.call(), 0.8)


func sonme(bitti: Callable) -> void:
	var sim = main.sim
	_ac([
		{"sure": 3.2, "yazi": "Işığın söndü. Kafes bir an sessiz kaldı.", "gir": func() -> void:
				main.audio.play("kirilma")
				main.fx.shatter(sim.p_pos, 26.0, P.OYUNCU, 14),
			"kare": func(k: float, _t: float, dt: float) -> void:
				main.arena.guc = maxf(0.0, 1.0 - k * 1.6)
				for e in sim.enemies:
					e.pos += (e.pos - sim.p_pos).normalized() * 14.0 * dt
				_isik(lerpf(1.0, 0.4, _y(k)))
				_bak(sim.p_pos * 0.9, lerpf(1.3, 2.2, _y(k)))},
		{"sure": 3.2, "yazi": "Ama camda hâlâ bir kıvılcım var.",
			"kare": func(k: float, t: float, _dt: float) -> void:
				main.arena.guc = _y(clampf(k * 1.6 - 0.3, 0.0, 1.0)) * (0.75 + 0.25 * sin(t * 19.0))
				_isik(lerpf(0.4, 0.55, k))
				_bak(sim.p_pos * 0.9, lerpf(2.6, 4.0, _y(k)))},
	], bitti, 0.6)


func rekor(bitti: Callable) -> void:
	var sim = main.sim
	var halka := [0.0]
	_ac([{"sure": 3.2, "yazi": "%d. dalga. Kafes hiç bu kadar uzun yanmamıştı." % sim.wave, "gir": func() -> void: main.audio.play("upgrade"),
		"kare": func(k: float, t: float, _dt: float) -> void:
			if t >= halka[0]:
				halka[0] += 0.42
				main.fx.ring(sim.p_pos, 14.0, 230.0, P.ALTIN if int(t / 0.42) % 2 == 0 else P.OYUNCU, 1.1, 3.0)
				main.arena.wave_pulse = 0.8
			_isik(lerpf(0.7, 1.0, k))
			_bak(sim.p_pos * (1.0 - _y(k)), lerpf(2.2, 0.85, _y(k)))}], bitti, 0.6)
