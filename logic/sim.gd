extends RefCounted
## Işık Kafesi simülasyonu. Düğümsüz, belirlenimci (tohumlu rng), sabit adımlı.
## Görünüm her karede step(dt, girdi) çağırır ve `events` listesini okuyup boşaltır.
## Girdi sözlüğü: move (Vector2), aim (Vector2, birim), slash/dash/parry/patla/yavas (bool, bu karede basıldı).

const D = preload("res://logic/data.gd")


class Enemy:
	var id := 0
	var kind := ""
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var r := 10.0
	var hp := 1
	var max_hp := 1
	var speed := 100.0
	var state := "move"
	var t := 0.0                 # durum zamanlayıcı
	var cd := 0.0                # saldırı bekleme
	var spawn_t := 0.0           # >0 iken doğuyor (pasif)
	var stun := 0.0
	var flash := 0.0
	var angle := 0.0             # bakış yönü (kalkan, mızrak nişanı)
	var seed := 0.0
	var strafe := 1.0
	var aim := Vector2.RIGHT
	var last_slash := -1         # aynı kesikle iki kez vurulmasın
	var last_dash := -1
	var spiral := 0.0            # patron sarmal ateşi kalan süre
	var sub := 0.0               # sarmal atış aralığı
	var knocked := 0.0           # oyuncu vurdu: bu süre içinde duvara girerse çarpma hasarı
	var bump := Vector2.ZERO     # bu adımda çarptığı direğin yüzey yönü

	func active() -> bool:
		return spawn_t <= 0.0 and hp > 0


class Bullet:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var r := 5.0
	var owner := "enemy"
	var dmg := 1
	var pierce := false
	var life := 4.0
	var hit := {}
	var homing := false
	var bounces := 0


var rng := RandomNumberGenerator.new()
var events: Array = []
var phase := "fight"                 # fight | upgrade | dead
var time := 0.0
var wave := 0
var score := 0
var mult := 1.0
var mult_hold := 0.0
var kills := 0
var heal_kills := 0
var upgrades := {}                   # kimlik -> seviye
var offer: Array = []
var enemies: Array = []
var bullets: Array = []
var next_id := 1
var easy := false                    # Rahat mod: ek can, yavaş mermi/düşman, yarım puan
var _parry_counted := false
var stats := {"kesik": 0, "isabet": 0, "atilma": 0, "savus": 0, "savus_basari": 0, "hasar_alinan": 0,
	"engellenen": 0, "carpma": 0, "olum": {}, "hasar_kaynagi": {}}

# oyuncu
var p_pos := Vector2.ZERO
var p_vel := Vector2.ZERO
var hp := D.P_HP
var max_hp := D.P_HP
var invuln := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector2.RIGHT
var dash_id := 0
var slash_t := -1.0                  # kesik başlangıcından beri geçen süre; -1 yok
var slash_angle := 0.0
var slash_id := 0
var slash_power := false             # kombonun üçüncü vuruşu
var slash_hit_any := false
var combo := 0
var combo_t := 0.0
var buffer_slash := 0.0
var parry_t := 0.0
var parry_cd := 0.0
var aim := Vector2.RIGHT

# yönetmen
var budget := 0
var spawn_t := 0.0
var spawn_gap := 1.5
var max_alive := 6
var boss_alive := false
# kafes deseni
var cage: Array = []                 # direk | ayna | kizgin (birden çok olabilir)
var pillars: Array = []
var hot_side := -1                   # 0 üst, 1 sağ, 2 alt, 3 sol; -1 yok
var hot_t := 0.0                     # yaktığı kalan süre
var hot_warn := 0.0                  # uyarı süresi
var last_hurt := ""             # son darbenin kaynağı (oyun sonu ipucu)
# market donanımı; boşken kurallar aynıdır (günlük koşu, düello, izleme)
var ek := {}
var cep := {}                        # koşuda kalan cep ışıkları: kimlik -> 1
var yavas_t := 0.0


static func create(seed_value: int = 0, easy_mode: bool = false, donanim: Dictionary = {}):
	var s = load("res://logic/sim.gd").new()
	s.easy = easy_mode
	s.ek = donanim
	s.cep = donanim.get("cep", {}).duplicate()
	s.max_hp = D.P_HP + (D.EASY_HP if easy_mode else 0) + int(donanim.get("hucre", 0))
	s.hp = s.max_hp
	if seed_value != 0:
		s.rng.seed = seed_value
	else:
		s.rng.randomize()
	s.start_wave(1)
	return s


# ---------------------------------------------------------------- yardımcılar

static func angle_diff(a: float, b: float) -> float:
	return absf(wrapf(a - b, -PI, PI))


static func circles_overlap(a: Vector2, ra: float, b: Vector2, rb: float) -> bool:
	return a.distance_squared_to(b) < (ra + rb) * (ra + rb)


## Bir dairenin kesik yayının içinde olup olmadığı (merkez, yön, yay, menzil).
static func in_arc(origin: Vector2, dir_angle: float, arc_deg: float, reach: float, p: Vector2, pr: float) -> bool:
	var d := p.distance_to(origin)
	if d > reach + pr:
		return false
	if d < pr + 4.0:
		return true
	var slack := asin(clampf(pr / d, 0.0, 1.0))
	return angle_diff((p - origin).angle(), dir_angle) <= deg_to_rad(arc_deg) * 0.5 + slack


func lvl(id: String) -> int:
	return int(upgrades.get(id, 0))


func slash_damage() -> int:
	return 1 + lvl("keskin") + (1 if slash_power else 0)


func slash_arc() -> float:
	return D.SLASH_ARC + 20.0 * lvl("genis") + (30.0 if slash_power else 0.0)


func slash_reach() -> float:
	return D.SLASH_RANGE + 8.0 * lvl("genis") + (12.0 if slash_power else 0.0) + D.EK_MENZIL * int(ek.get("menzil", 0))


func dash_cooldown() -> float:
	return D.DASH_COOLDOWN * pow(0.75, lvl("cevik")) * (1.0 - D.EK_SOGUT * int(ek.get("sogut", 0)))


func parry_window() -> float:
	return D.PARRY_WINDOW + 0.06 * lvl("yansit")


func move_speed() -> float:
	return D.P_SPEED * (1.0 + 0.12 * lvl("hiz"))


## Dalgayla artan hız çarpanı (düşman ve mermi): 1.0 → 30. dalgada ~1.7.
func speed_scale() -> float:
	return (1.0 + minf(float(wave - 1) * 0.025, 0.7)) * (0.9 if easy else 1.0)


func bullet_speed() -> float:
	return D.BULLET_SPEED * (0.75 + minf(float(wave - 1) * 0.02, 0.75)) * (0.8 if easy else 1.0)


func alive_count() -> int:
	return enemies.size()


func _emit(type: String, data: Dictionary = {}) -> void:
	data["type"] = type
	events.append(data)


func _clamp_arena(p: Vector2, r: float) -> Vector2:
	var m := D.HALF - r
	return Vector2(clampf(p.x, -m, m), clampf(p.y, -m, m))


# ---------------------------------------------------------------- adım

func step(dt: float, input: Dictionary) -> void:
	if phase != "fight":
		return
	time += dt
	_cage(dt)
	_cep(dt, input)
	_player(dt, input)
	_enemies(dt * _yavaslik())
	_bullets(dt)
	_slash_hits()
	_dash_hits()
	_contacts()
	_cleanup()
	_score_tick(dt)
	_director(dt)


## Cep ışıkları: düğmeye basılınca bir kez çalışır. Stoktan düşmeyi olayı gören ana betik yapar.
func _cep(dt: float, input: Dictionary) -> void:
	yavas_t = maxf(yavas_t - dt, 0.0)
	if input.get("patla", false) and cep.erase("patla"):
		_emit("patla", {"pos": p_pos})
		_emit("shake", {"amount": 9.0})
		invuln = maxf(invuln, 0.3)
		_cevre(D.PATLA_R, D.PATLA_HASAR, 460.0, "patla")
		_mermi_sil(D.PATLA_R)
	if input.get("yavas", false) and cep.erase("yavas"):
		yavas_t = D.YAVAS_SURE
		_emit("yavas", {"pos": p_pos})


func _yavaslik() -> float:
	return D.YAVAS_ORAN if yavas_t > 0.0 else 1.0


## Oyuncunun çevresindeki bütün etkin düşmanlara hasar.
func _cevre(r: float, hasar: int, itme: float, src: String) -> void:
	for e: Enemy in enemies.duplicate():
		if e.active() and circles_overlap(e.pos, e.r, p_pos, r):
			_damage(e, hasar, (e.pos - p_pos).normalized(), itme, src)


func _mermi_sil(r: float) -> void:
	for b: Bullet in bullets:
		if b.owner == "enemy" and b.pos.distance_to(p_pos) < r:
			b.life = 0.0


## Dalganın kafes deseni: patronsuz dalgalarda sırayla, 10. dalgadan sonra ikişer ikişer.
static func cage_for(n: int) -> Array:
	if n % D.BOSS_EVERY == 0:
		return ["direk", "kizgin"] if n >= 20 else []
	if n < 3:
		return []
	var i := n - n / D.BOSS_EVERY - 3
	var out := [D.CAGE_ORDER[i % 3]]
	if n > 10:
		out.append(D.CAGE_ORDER[(i + 1) % 3])
	return out


func _set_cage(n: int) -> void:
	cage = cage_for(n)
	pillars = []
	if "direk" in cage:
		if n % 2 == 1:
			pillars = [Vector2(-140, -140), Vector2(140, -140), Vector2(140, 140), Vector2(-140, 140)]
		else:
			pillars = [Vector2(0, -160), Vector2(160, 0), Vector2(0, 160), Vector2(-160, 0)]
	hot_side = -1
	hot_t = 0.0
	hot_warn = 0.0


func _cage(dt: float) -> void:
	if not ("kizgin" in cage):
		return
	if hot_warn > 0.0:
		hot_warn -= dt
		if hot_warn <= 0.0:
			hot_t = D.HOT_TIME
			_emit("hot", {"side": hot_side})
	elif hot_t > 0.0:
		hot_t -= dt
	else:
		hot_side = (hot_side + 1 + (wave + int(time)) % 3) % 4 if hot_side >= 0 else wave % 4
		hot_warn = D.HOT_WARN
		_emit("hot_warn", {"side": hot_side})


static func side_normal(side: int) -> Vector2:      # duvardan içeri bakan yön
	return [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT][side]


func hot_active() -> bool:
	return hot_side >= 0 and hot_t > 0.0 and hot_warn <= 0.0


## Noktanın kızgın duvara uzaklığı; duvar kızgın değilse çok büyük.
func hot_distance(p: Vector2) -> float:
	return D.HALF + p.dot(side_normal(hot_side)) if hot_active() else 1.0e9


## Daire bir direğe giriyorsa yüzeyin dışa bakan yönü, yoksa sıfır.
func pillar_at(p: Vector2, r: float) -> int:
	for i in pillars.size():
		if circles_overlap(p, r, pillars[i], D.PILLAR_R):
			return i
	return -1


func pillar_out(p: Vector2, r: float, i: int) -> Vector2:
	var n: Vector2 = p - pillars[i]
	n = n.normalized() if n.length() > 0.01 else Vector2.RIGHT
	return pillars[i] + n * (D.PILLAR_R + r)


func _player(dt: float, input: Dictionary) -> void:
	var mv: Vector2 = input.get("move", Vector2.ZERO)
	if mv.length() > 1.0:
		mv = mv.normalized()
	var a: Vector2 = input.get("aim", Vector2.ZERO)
	if a.length() > 0.1:
		aim = a.normalized()
	invuln = maxf(invuln - dt, 0.0)
	dash_cd = maxf(dash_cd - dt, 0.0)
	parry_cd = maxf(parry_cd - dt, 0.0)
	parry_t = maxf(parry_t - dt, 0.0)
	combo_t = maxf(combo_t - dt, 0.0)
	buffer_slash = maxf(buffer_slash - dt, 0.0)
	if combo_t <= 0.0:
		combo = 0

	if input.get("dash", false) and dash_cd <= 0.0 and dash_t <= 0.0:
		dash_dir = mv.normalized() if mv.length() > 0.2 else aim
		dash_t = D.DASH_TIME
		dash_cd = dash_cooldown()
		invuln = maxf(invuln, D.DASH_INVULN)
		dash_id += 1
		stats.atilma += 1
		_emit("dash", {"pos": p_pos, "dir": dash_dir})
	if input.get("parry", false) and parry_cd <= 0.0:
		parry_t = parry_window()
		parry_cd = D.PARRY_COOLDOWN
		stats.savus += 1
		_parry_counted = false
		_emit("parry_try", {"pos": p_pos})
	if input.get("slash", false):
		buffer_slash = 0.12
	var slash_total := D.SLASH_WINDUP + D.SLASH_ACTIVE + D.SLASH_RECOVER
	if buffer_slash > 0.0 and (slash_t < 0.0 or slash_t >= slash_total):
		buffer_slash = 0.0
		combo = combo + 1 if combo_t > 0.0 else 1
		slash_power = combo >= 3
		if slash_power:
			combo = 0
		combo_t = D.COMBO_WINDOW + slash_total
		slash_t = 0.0
		slash_angle = aim.angle()
		slash_id += 1
		slash_hit_any = false
		stats.kesik += 1
		_emit("slash", {"pos": p_pos, "angle": slash_angle, "arc": slash_arc(), "reach": slash_reach(), "power": slash_power})
		if slash_power and lvl("dalga") > 0:
			for i in lvl("dalga"):
				var b := Bullet.new()
				b.owner = "player"
				b.pos = p_pos + aim * 20.0
				b.vel = aim.rotated((float(i) - 0.5 * float(lvl("dalga") - 1)) * 0.18) * 430.0
				b.r = 9.0
				b.dmg = 1 + lvl("keskin")
				b.pierce = true
				b.life = 0.9
				bullets.append(b)
	if slash_t >= 0.0:
		slash_t += dt
		if slash_t >= slash_total:
			slash_t = -1.0

	if dash_t > 0.0:
		dash_t -= dt
		p_vel = dash_dir * D.DASH_SPEED
		if dash_t <= 0.0:
			p_vel = dash_dir * move_speed()
	else:
		var target := mv * move_speed()
		if slash_t >= 0.0 and slash_t < D.SLASH_WINDUP + D.SLASH_ACTIVE:
			target *= 0.45            # vururken hafif yavaşlar: ağırlık hissi
		if mv.length() > 0.05:
			p_vel = p_vel.move_toward(target, D.P_ACCEL * dt)
		else:
			p_vel = p_vel.lerp(Vector2.ZERO, 1.0 - exp(-D.P_FRICTION * dt))
	p_pos += p_vel * dt
	var c := _clamp_arena(p_pos, D.P_RADIUS)
	if c != p_pos:
		if absf(c.x - p_pos.x) > 0.01:
			p_vel.x = 0.0
		if absf(c.y - p_pos.y) > 0.01:
			p_vel.y = 0.0
		p_pos = c
	if dash_t <= 0.0:                    # atılırken direklerin içinden geçilir
		var pi := pillar_at(p_pos, D.P_RADIUS)
		if pi >= 0:
			p_pos = pillar_out(p_pos, D.P_RADIUS, pi)
	if hot_distance(p_pos) < D.P_RADIUS + D.HOT_DEPTH:
		_hurt_player(p_pos - side_normal(hot_side) * 20.0, "kizgin")


func slash_active() -> bool:
	return slash_t >= D.SLASH_WINDUP and slash_t < D.SLASH_WINDUP + D.SLASH_ACTIVE


# ---------------------------------------------------------------- düşmanlar

func spawn_enemy(kind: String, pos: Vector2, warn: bool = true) -> Enemy:
	var def: Dictionary = D.ENEMIES[kind]
	var e := Enemy.new()
	e.id = next_id
	next_id += 1
	e.kind = kind
	e.pos = _clamp_arena(pos, float(def.r))
	e.r = float(def.r)
	e.hp = int(def.hp)
	if kind == "cekirdek":
		e.hp = int((20 + wave * 5) * (0.7 if easy else 1.0))
	elif kind == "koc":
		e.hp = int((16 + wave * 4) * (0.7 if easy else 1.0))
		e.cd = 1.6
		e.spiral = 8.0                   # Koç için: çağırma zamanlayıcısı
	elif kind != "kirinti":
		e.hp += (wave - 1) / 4           # her 4 dalgada bir can daha
	e.max_hp = e.hp
	e.speed = float(def.speed) * speed_scale()
	e.spawn_t = D.SPAWN_TIME if warn else 0.0
	e.seed = rng.randf() * 10.0
	e.strafe = 1.0 if rng.randf() < 0.5 else -1.0
	e.cd = rng.randf_range(0.6, 1.6)
	e.angle = (p_pos - e.pos).angle()
	enemies.append(e)
	_emit("spawn", {"pos": e.pos, "kind": kind, "r": e.r, "warn": warn})
	return e


func _enemies(dt: float) -> void:
	for e: Enemy in enemies:
		e.flash = maxf(e.flash - dt, 0.0)
		e.knocked = maxf(e.knocked - dt, 0.0)
		if e.spawn_t > 0.0:
			e.spawn_t -= dt
			continue
		var to := p_pos - e.pos
		var dist := maxf(to.length(), 0.001)
		var dir := to / dist
		if e.stun > 0.0:
			e.stun -= dt
			e.vel = e.vel.lerp(Vector2.ZERO, 1.0 - exp(-5.0 * dt))
		else:
			match e.kind:
				"avci", "kirinti":
					var weave := 0.0 if e.kind == "kirinti" else sin(time * 3.0 + e.seed) * 0.38
					var want := (dir + dir.orthogonal() * weave).normalized() * e.speed
					e.vel = e.vel.lerp(want, 1.0 - exp(-4.5 * dt))
				"mizrak":
					_mizrak(e, dt, dir, dist)
				"nisanci":
					_nisanci(e, dt, dir, dist)
				"bolunen":
					e.vel = e.vel.lerp(dir * e.speed, 1.0 - exp(-2.5 * dt))
				"kalkan":
					_kalkan(e, dt, dir, dist)
				"cekirdek":
					_cekirdek(e, dt, dir, dist)
				"koc":
					_koc(e, dt, dir, dist)
		# ayrışma
		for o: Enemy in enemies:
			if o == e or o.spawn_t > 0.0:
				continue
			var dv := e.pos - o.pos
			var dl := dv.length()
			var need := e.r + o.r + 4.0
			if dl < need and dl > 0.01:
				e.pos += dv / dl * (need - dl) * 0.5
		e.pos += e.vel * dt
		var c := _clamp_arena(e.pos, e.r)
		if c != e.pos:
			var wall_n := Vector2(signf(c.x - e.pos.x) if absf(c.x - e.pos.x) > 0.01 else 0.0, signf(c.y - e.pos.y) if absf(c.y - e.pos.y) > 0.01 else 0.0)
			var into := maxf(-e.vel.x * wall_n.x, -e.vel.y * wall_n.y)
			if absf(c.x - e.pos.x) > 0.01:
				e.vel.x = -e.vel.x * 0.5
			if absf(c.y - e.pos.y) > 0.01:
				e.vel.y = -e.vel.y * 0.5
			e.pos = c
			if e.state == "charge" and e.kind != "koc":   # Koç duvar çarpışmasını kendi işler (halka mermi)
				e.state = "tired"
				e.t = 0.9
				_emit("wall", {"pos": e.pos})
				if hot_distance(e.pos) < e.r + D.HOT_DEPTH:      # kendi hücumuyla kızgın duvara girdi
					_slam(e, wall_n)
			elif e.knocked > 0.0 and into > D.SLAM_SPEED:
				_slam(e, wall_n)
		e.bump = Vector2.ZERO
		var pi := pillar_at(e.pos, e.r)
		if pi >= 0:
			var out := pillar_out(e.pos, e.r, pi)
			var n := (out - pillars[pi] as Vector2).normalized()
			e.bump = n
			var hit_v := -e.vel.dot(n)
			e.pos = out + n.orthogonal() * e.strafe * 40.0 * dt      # tam karşıdan gelen takılmasın, kenarından kaysın
			if e.state == "charge" and e.kind != "koc":
				e.state = "tired"
				e.t = 1.2
				e.vel = n * 90.0
				_emit("wall", {"pos": e.pos})
			elif e.knocked > 0.0 and hit_v > D.SLAM_SPEED:
				e.vel += n * hit_v * 1.4
				_slam(e, n)


## Kafese çarpma: vurulan düşman duvara ya da direğe girince ek hasar alır ve sersemler.
func _slam(e: Enemy, n: Vector2) -> void:
	if e.hp <= 0:
		return
	e.knocked = 0.0
	var hot := hot_distance(e.pos) < e.r + D.HOT_DEPTH
	stats.carpma += 1
	_emit("slam", {"pos": e.pos - n * e.r, "dir": n, "hot": hot})
	_emit("shake", {"amount": 5.0 if hot else 3.0})
	if not _damage(e, D.HOT_DAMAGE if hot else 1, n, 90.0, "kafes") and not (e.kind in D.BOSSES):
		e.stun = maxf(e.stun, D.SLAM_STUN)


func _mizrak(e: Enemy, dt: float, dir: Vector2, dist: float) -> void:
	e.cd -= dt
	match e.state:
		"move":
			var want := dir * e.speed * (1.0 if dist > 210.0 else -0.3)
			e.vel = e.vel.lerp(want, 1.0 - exp(-3.0 * dt))
			e.angle = dir.angle()
			if dist < 260.0 and e.cd <= 0.0:
				e.state = "aim"
				e.t = 0.6
		"aim":
			e.vel = e.vel.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
			e.t -= dt
			if e.t > 0.22:
				e.angle = lerp_angle(e.angle, dir.angle(), 1.0 - exp(-10.0 * dt))   # son anda kilitlenir
			if e.t <= 0.0:
				e.state = "charge"
				e.t = 0.42
				e.aim = Vector2.from_angle(e.angle)
				e.vel = e.aim * 640.0
				_emit("charge", {"pos": e.pos, "dir": e.aim})
		"charge":
			e.t -= dt
			e.vel = e.aim * 640.0
			if e.t <= 0.0:
				e.state = "tired"
				e.t = 0.8
		"tired":
			e.vel = e.vel.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt))
			e.t -= dt
			if e.t <= 0.0:
				e.state = "move"
				e.cd = rng.randf_range(1.0, 2.0)


func _nisanci(e: Enemy, dt: float, dir: Vector2, dist: float) -> void:
	if rng.randf() < dt * 0.3:
		e.strafe = -e.strafe
	var radial := clampf((dist - 250.0) / 80.0, -1.0, 1.0)
	var want := (dir * radial + dir.orthogonal() * e.strafe * 0.8).normalized() * e.speed
	e.vel = e.vel.lerp(want, 1.0 - exp(-3.0 * dt))
	e.angle = dir.angle()
	e.cd -= dt
	if e.cd <= 0.45 and e.state != "aim":
		e.state = "aim"
		_emit("aim", {"pos": e.pos})
	if e.cd <= 0.0:
		e.state = "move"
		e.cd = maxf(1.0, 2.2 - float(wave) * 0.05) + rng.randf_range(0.0, 0.6)
		_fire(e.pos + dir * (e.r + 4.0), dir * bullet_speed())


func _kalkan(e: Enemy, dt: float, dir: Vector2, dist: float) -> void:
	e.cd -= dt
	match e.state:
		"move":
			e.angle = rotate_toward(e.angle, dir.angle(), 2.0 * dt)
			e.vel = e.vel.lerp(Vector2.from_angle(e.angle) * e.speed, 1.0 - exp(-3.0 * dt))
			if dist < 75.0 and e.cd <= 0.0:
				e.state = "wind"
				e.t = 0.45
		"wind":
			e.vel = e.vel.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
			e.angle = rotate_toward(e.angle, dir.angle(), 3.0 * dt)
			e.t -= dt
			if e.t <= 0.0:
				e.state = "bash"
				e.t = 0.18
				e.aim = Vector2.from_angle(e.angle)
		"bash":
			e.vel = e.aim * 430.0
			e.t -= dt
			if e.t <= 0.0:
				e.state = "move"
				e.cd = 1.4


func _cekirdek(e: Enemy, dt: float, dir: Vector2, dist: float) -> void:
	var angry := e.hp < e.max_hp / 2
	e.angle += dt * (1.4 if angry else 0.7)
	var orbit := Vector2.from_angle(time * 0.35) * 110.0
	e.vel = e.vel.lerp((orbit - e.pos).limit_length(1.0) * e.speed + dir * 20.0, 1.0 - exp(-1.5 * dt))
	e.cd -= dt
	if e.cd <= 0.0:
		e.cd = (2.3 if angry else 3.2) + (0.5 if wave <= D.BOSS_EVERY else 0.0)   # ilk patron daha seyrek
		# desen patron sırasına göre: 1. halka, 2. sarmal, 3. ve sonrası sırayla ikisi (öfkeyle ikisi birden)
		var boss_no := (wave / D.BOSS_EVERY + 1) / 2   # kaçıncı Çekirdek (patronlar sırayla: 1, 3, 5...)
		var use_spiral := boss_no == 2 or (boss_no >= 3 and (int(time / e.cd) % 2 == 0 or angry))
		var use_ring := boss_no == 1 or (boss_no >= 3 and (not use_spiral or angry))
		if use_ring:
			var n := 8 + 2 * mini(boss_no - 1, 3) + (4 if angry else 0)
			for i in n:
				var a := e.angle + TAU * float(i) / float(n)
				_fire(e.pos + Vector2.from_angle(a) * (e.r + 6.0), Vector2.from_angle(a) * bullet_speed() * 0.8)
		if use_spiral:
			e.spiral = 1.6
			e.sub = 0.0
		_emit("burst", {"pos": e.pos})
	if e.spiral > 0.0:
		e.spiral -= dt
		e.sub -= dt
		if e.sub <= 0.0:
			e.sub = 0.11
			var arms := 3 if angry else 2
			for i in arms:
				var a2 := e.angle * 2.2 + TAU * float(i) / float(arms)
				_fire(e.pos + Vector2.from_angle(a2) * (e.r + 6.0), Vector2.from_angle(a2) * bullet_speed() * 0.7)
	e.t -= dt
	if e.t <= 0.0:
		e.t = 6.0 if angry else 8.0
		for i in 2:
			spawn_enemy("avci", e.pos + Vector2.from_angle(rng.randf() * TAU) * (e.r + 30.0))


## İkinci patron: uzun nişan alır (çizgi görünür, son 0,3 sn kilitli), duvara kadar hücum eder,
## çarpınca geriye halka mermi saçar ve yorulur. Yorgunken vurmanın zamanıdır.
func _koc(e: Enemy, dt: float, dir: Vector2, dist: float) -> void:
	var angry := e.hp < e.max_hp / 2
	e.cd -= dt
	match e.state:
		"move":
			e.vel = e.vel.lerp(dir * e.speed, 1.0 - exp(-2.0 * dt))
			e.angle = lerp_angle(e.angle, dir.angle(), 1.0 - exp(-6.0 * dt))
			if e.cd <= 0.0:
				e.state = "aim"
				e.t = 0.8 if angry else 1.0
		"aim":
			e.vel = e.vel.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
			e.t -= dt
			if e.t > 0.3:
				e.angle = lerp_angle(e.angle, dir.angle(), 1.0 - exp(-8.0 * dt))
			if e.t <= 0.0:
				e.state = "charge"
				e.t = 1.6
				e.aim = Vector2.from_angle(e.angle)
				_emit("charge", {"pos": e.pos, "dir": e.aim})
		"charge":
			e.t -= dt
			e.vel = e.aim * 560.0
			var lim := D.HALF - e.r - 2.0
			var wall := (absf(e.pos.x) >= lim and e.aim.x * e.pos.x > 0.0) or (absf(e.pos.y) >= lim and e.aim.y * e.pos.y > 0.0)
			if wall and hot_distance(e.pos) < e.r + D.HOT_DEPTH + 4.0:
				_slam(e, side_normal(hot_side))
			if e.bump != Vector2.ZERO and e.bump.dot(e.aim) < -0.3:
				wall = true
			if wall or e.t <= 0.0:
				var n := 9 if angry else 7
				var back := e.aim.angle() + PI
				for i in n:
					var a := back + (float(i) - float(n - 1) * 0.5) * deg_to_rad(22.0)
					_fire(e.pos + Vector2.from_angle(a) * (e.r + 6.0), Vector2.from_angle(a) * bullet_speed() * 0.7)
				_emit("burst", {"pos": e.pos})
				_emit("shake", {"amount": 7.0})
				e.state = "tired"
				e.t = 1.3 if angry else 1.7
				e.vel = -e.aim * 140.0
		"tired":
			e.vel = e.vel.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * dt))
			e.t -= dt
			if e.t <= 0.0:
				e.state = "move"
				e.cd = 0.5 if angry else 1.1
	e.spiral -= dt
	if e.spiral <= 0.0:
		e.spiral = 7.0 if angry else 9.0
		spawn_enemy("mizrak" if angry else "avci", e.pos + Vector2.from_angle(rng.randf() * TAU) * (e.r + 30.0))


func _fire(pos: Vector2, vel: Vector2) -> void:
	var b := Bullet.new()
	b.pos = pos
	b.vel = vel
	b.r = D.BULLET_R
	bullets.append(b)
	_emit("shoot", {"pos": pos})


# ---------------------------------------------------------------- mermiler

func _bullets(adim: float) -> void:
	for b: Bullet in bullets:
		var dt := adim * _yavaslik() if b.owner == "enemy" else adim
		b.life -= dt
		# savuşturma: düşman mermisi yansır
		if b.owner == "enemy" and parry_t > 0.0 and circles_overlap(b.pos, b.r, p_pos, D.PARRY_RADIUS):
			b.owner = "player"
			var tgt := _nearest_enemy(p_pos)
			var out := (b.pos - p_pos).normalized()
			if tgt != null:
				out = (tgt.pos - b.pos).normalized()
			b.vel = out * D.BULLET_SPEED * 1.8
			b.dmg = 2
			b.pierce = lvl("yansit") > 0
			b.life = 2.0
			b.homing = true
			_parry_success(b.pos)
		if b.homing:
			var h := _nearest_enemy(b.pos)
			if h != null:
				b.vel = b.vel.rotated(clampf(wrapf((h.pos - b.pos).angle() - b.vel.angle(), -PI, PI), -5.0 * dt, 5.0 * dt))
		b.pos += b.vel * dt
		if absf(b.pos.x) > D.HALF or absf(b.pos.y) > D.HALF:
			if "ayna" in cage and b.bounces < 1:
				b.bounces += 1
				if absf(b.pos.x) > D.HALF:
					b.vel.x = -b.vel.x
				if absf(b.pos.y) > D.HALF:
					b.vel.y = -b.vel.y
				b.pos = _clamp_arena(b.pos, 1.0)
				_emit("bounce", {"pos": b.pos})
			else:
				b.life = 0.0
		elif b.owner == "enemy" and not pillars.is_empty() and pillar_at(b.pos, b.r) >= 0:
			b.life = 0.0                 # direk siperdir; oyuncunun ışığı içinden geçer
			_emit("bounce", {"pos": b.pos})
		if b.life <= 0.0:
			continue
		if b.owner == "enemy":
			if circles_overlap(b.pos, b.r, p_pos, D.P_RADIUS):
				if _hurt_player(b.pos, "mermi"):
					b.life = 0.0
		else:
			for e: Enemy in enemies:
				if e.active() and not b.hit.has(e.id) and circles_overlap(b.pos, b.r, e.pos, e.r):
					b.hit[e.id] = true
					_damage(e, b.dmg, b.vel.normalized(), 180.0, "mermi")
					if not b.pierce:
						b.life = 0.0
						break


func _nearest_enemy(p: Vector2) -> Enemy:
	var best: Enemy = null
	var bd := 1.0e12
	for e: Enemy in enemies:
		if e.active():
			var d := e.pos.distance_squared_to(p)
			if d < bd:
				bd = d
				best = e
	return best


# ---------------------------------------------------------------- vuruşlar

func _slash_hits() -> void:
	if not slash_active():
		return
	var any := false
	var killed := false
	for e: Enemy in enemies:
		if not e.active() or e.last_slash == slash_id:
			continue
		if not in_arc(p_pos, slash_angle, slash_arc(), slash_reach(), e.pos, e.r):
			continue
		e.last_slash = slash_id
		var dir := (e.pos - p_pos).normalized()
		if e.kind == "kalkan" and e.stun <= 0.0 and angle_diff(e.angle, (p_pos - e.pos).angle()) < deg_to_rad(65.0):
			if slash_power:
				# kombonun güçlü vuruşu kalkanı kırar: sersemler, sonraki vuruşlar her yönden işler
				e.stun = D.STUN_TIME
				e.state = "move"
				e.vel += dir * 260.0
				any = true
				_emit("guard_break", {"pos": e.pos, "dir": dir})
				continue
			# kalkan önden gelen kesiği durdurur
			stats.engellenen += 1
			e.vel += dir * 140.0
			p_vel -= dir * 220.0
			_emit("block", {"pos": e.pos + Vector2.from_angle(e.angle) * e.r, "dir": dir})
			continue
		any = true
		if _damage(e, slash_damage(), dir, D.SLASH_KNOCK * (1.4 if slash_power else 1.0), "kesik"):
			killed = true
	if any and not slash_hit_any:
		slash_hit_any = true
		stats.isabet += 1
		_emit("hitstop", {"t": 0.09 if slash_power else (0.065 if killed else 0.045)})
		_emit("shake", {"amount": 6.0 if slash_power else 3.0})


func _dash_hits() -> void:
	if dash_t <= 0.0 or lvl("iz") == 0:
		return
	for e: Enemy in enemies:
		if e.active() and e.last_dash != dash_id and circles_overlap(e.pos, e.r, p_pos, D.P_RADIUS + 6.0):
			e.last_dash = dash_id
			_damage(e, 1 + lvl("keskin"), dash_dir.orthogonal(), 160.0, "iz")


## Hasar verir; öldüyse true.
func _damage(e: Enemy, amount: int, dir: Vector2, knock: float, src: String) -> bool:
	e.hp -= amount
	e.flash = 0.12
	var mass := e.r / 11.0
	e.vel += dir * knock / mass
	if src != "kafes":
		e.knocked = D.SLAM_WINDOW
	if e.kind == "mizrak" and e.state == "charge":
		e.state = "tired"
		e.t = 0.9
	if not (e.kind in D.BOSSES):
		e.stun = maxf(e.stun, 0.12)
	_emit("hit", {"pos": e.pos, "dir": dir, "kind": e.kind, "src": src, "dead": e.hp <= 0})
	if e.hp <= 0:
		_kill(e)
		return true
	return false


func _kill(e: Enemy) -> void:
	var def: Dictionary = D.ENEMIES[e.kind]
	var pts := int(round(float(def.score) * mult * (D.EASY_SCORE if easy else 1.0)))
	score += pts
	kills += 1
	heal_kills += 1
	stats.olum[e.kind] = int(stats.olum.get(e.kind, 0)) + 1
	mult = minf(mult + D.MULT_STEP, D.MULT_MAX)
	mult_hold = D.MULT_HOLD
	_emit("kill", {"pos": e.pos, "kind": e.kind, "score": pts, "r": e.r})
	if e.kind == "bolunen":
		for s in [-1.0, 1.0]:
			var k := spawn_enemy("kirinti", e.pos + e.vel.normalized().orthogonal() * s * 12.0, false)
			k.vel = e.vel.normalized().orthogonal() * s * 160.0
			k.stun = 0.25
			k.last_slash = slash_id          # onu ikiye bolen kesik kirintiya da vurmasin
			k.last_dash = dash_id
	if e.kind in D.BOSSES:
		_emit("shake", {"amount": 14.0})
		_emit("hitstop", {"t": 0.3})


func _parry_success(at: Vector2) -> void:
	if not _parry_counted:
		stats.savus_basari += 1           # bir savuşturma basışı bir kez sayılır
		_parry_counted = true
		if lvl("yanki") > 0:
			_emit("yanki", {"pos": p_pos})
			_cevre(D.KART_R, 1, 200.0, "yanki")
	parry_cd = minf(parry_cd, 0.15)
	invuln = maxf(invuln, 0.25)
	mult = minf(mult + 0.5, D.MULT_MAX)
	mult_hold = D.MULT_HOLD
	_emit("parry", {"pos": at})
	_emit("hitstop", {"t": 0.1})
	_emit("shake", {"amount": 4.0})


func _contacts() -> void:
	for e: Enemy in enemies:
		if not e.active() or e.stun > 0.0:
			continue
		if not circles_overlap(e.pos, e.r, p_pos, D.P_RADIUS):
			continue
		var dir := (e.pos - p_pos).normalized()
		if parry_t > 0.0:
			# savuşturma saldıranı sersemletir
			e.stun = D.STUN_TIME
			e.vel = dir * 320.0 / (e.r / 11.0)
			if e.kind == "mizrak":
				e.state = "tired"
				e.t = 0.0
			if e.kind == "kalkan":
				e.state = "move"
				e.cd = 2.0
			if e.kind == "koc":
				e.state = "tired"
				e.t = 0.4
			_parry_success(p_pos + dir * D.P_RADIUS)
			continue
		if _hurt_player(e.pos, e.kind):
			e.vel = dir * 220.0


## Oyuncuya hasar; vuruş gerçekleştiyse true.
func _hurt_player(from: Vector2, src: String) -> bool:
	if invuln > 0.0 or dash_t > 0.0 or phase != "fight":
		return false
	hp -= 1
	invuln = D.P_HURT_INVULN
	mult = 1.0
	stats.hasar_alinan += 1
	stats.hasar_kaynagi[src] = int(stats.hasar_kaynagi.get(src, 0)) + 1
	last_hurt = src
	var away := (p_pos - from).normalized()
	p_vel = away * 420.0
	# merhamet: yakındaki düşman mermileri söner (art arda isabet zinciri olmasın)
	for b in bullets:
		if b.owner == "enemy" and b.pos.distance_to(p_pos) < 140.0:
			b.life = 0.0
	_emit("hurt", {"pos": p_pos, "src": src, "hp": hp})
	_emit("hitstop", {"t": 0.14})
	_emit("shake", {"amount": 10.0})
	if hp <= 0 and cep.erase("son"):
		hp = mini(D.SON_CAN, max_hp)
		invuln = 2.0
		_mermi_sil(D.PATLA_R)
		_emit("son", {"pos": p_pos})
	if hp > 0 and lvl("diken") > 0:
		_emit("diken", {"pos": p_pos})
		_cevre(D.KART_R, 2, 320.0, "diken")
	if hp <= 0:
		hp = 0
		phase = "dead"
		_emit("gameover", {"score": score, "wave": wave})
	return true


func _cleanup() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].hp <= 0:
			enemies.remove_at(i)
	for i in range(bullets.size() - 1, -1, -1):
		if bullets[i].life <= 0.0:
			bullets.remove_at(i)
	boss_alive = false
	for e: Enemy in enemies:
		if e.kind in D.BOSSES:
			boss_alive = true


func _score_tick(dt: float) -> void:
	mult_hold -= dt
	if mult_hold <= 0.0:
		mult = maxf(1.0, mult - D.MULT_DECAY * dt)


# ---------------------------------------------------------------- dalgalar

func wave_budget(n: int) -> int:
	return int(ceil(4.0 + float(n) * 2.6))


func start_wave(n: int) -> void:
	wave = n
	budget = wave_budget(n)
	spawn_gap = maxf(0.35, 1.5 - float(n) * 0.06)
	max_alive = mini(5 + n, 12 + n / 3)
	spawn_t = 1.2
	phase = "fight"
	_set_cage(n)
	if n % D.BOSS_EVERY == 0:
		budget = 0 if n == D.BOSS_EVERY else int(budget * 0.5)   # ilk patron tek başına (+ çağırdıkları)
		var boss_kind: String = D.BOSSES[(n / D.BOSS_EVERY - 1) % D.BOSSES.size()]
		spawn_enemy(boss_kind, _spawn_point(true))
		_emit("boss", {"wave": n, "kind": boss_kind})
	_emit("wave_start", {"wave": n, "cage": cage})


func unlocked(n: int) -> Array:
	var out: Array = []
	for k in D.ENEMIES:
		if int(D.ENEMIES[k].from) <= n and int(D.ENEMIES[k].cost) > 0:
			out.append(k)
	return out


func _pick_kind() -> String:
	var weights := {"avci": 3.0, "mizrak": 2.0, "nisanci": 2.0, "bolunen": 1.5, "kalkan": 1.3}
	var pool := unlocked(wave)
	var total := 0.0
	for k in pool:
		if int(D.ENEMIES[k].cost) <= budget:
			total += float(weights.get(k, 1.0))
	if total <= 0.0:
		return ""
	var r := rng.randf() * total
	for k in pool:
		if int(D.ENEMIES[k].cost) <= budget:
			r -= float(weights.get(k, 1.0))
			if r <= 0.0:
				return k
	return ""


## Kenarlardan birinde rastgele nokta; dört kenar eşit olasılıklı (her yönden eşit tehdit).
func _spawn_point(center_ok: bool = false) -> Vector2:
	var best := Vector2.ZERO
	for tries in 10:
		var side := rng.randi() % 4
		var along := rng.randf_range(-D.HALF + 40.0, D.HALF - 40.0)
		var inset := D.HALF - 34.0
		var p: Vector2
		match side:
			0: p = Vector2(along, -inset)
			1: p = Vector2(inset, along)
			2: p = Vector2(along, inset)
			_: p = Vector2(-inset, along)
		if center_ok:
			p *= 0.55
		best = p
		if p.distance_to(p_pos) >= D.SPAWN_SAFE:
			return p
	return best


func _director(dt: float) -> void:
	spawn_t -= dt
	if spawn_t <= 0.0 and budget > 0 and enemies.size() < max_alive:
		spawn_t = spawn_gap
		var group := 1 + wave / 4
		for i in group:
			var k := _pick_kind()
			if k == "":
				budget = 0
				break
			budget -= int(D.ENEMIES[k].cost)
			spawn_enemy(k, _spawn_point())
	if budget <= 0 and enemies.is_empty():
		_wave_clear()


func _wave_clear() -> void:
	phase = "upgrade"
	bullets.clear()
	var heal := 0
	if wave % D.BOSS_EVERY == 0:
		heal += 2                      # patron dalgasından sonra iyileşir
	if lvl("sifa") > 0 and wave % 3 == 0:
		heal += 1
	if heal > 0 and hp < max_hp:
		hp = mini(hp + heal, max_hp)
		_emit("heal", {"pos": p_pos})
	offer = roll_offer()
	_emit("wave_clear", {"wave": wave})


func roll_offer() -> Array:
	var pool: Array = []
	for k in D.UPGRADE_ORDER + ek.get("kartlar", []):
		if lvl(k) < int(D.UPGRADES[k].max):
			pool.append(k)
	var out: Array = []
	while out.size() < 3 and not pool.is_empty():
		var i := rng.randi() % pool.size()
		out.append(pool[i])
		pool.remove_at(i)
	for k in D.REPEATABLE:
		if out.size() < 3:
			out.append(k)
	return out


## Güç zarı: kartları bir kez yeniden çeker (havuz yetiyorsa aynı üçlü gelmez).
func zar_at() -> bool:
	if phase != "upgrade" or not cep.erase("zar"):
		return false
	var eski := offer.duplicate()
	eski.sort()
	for i in 6:
		offer = roll_offer()
		var yeni := offer.duplicate()
		yeni.sort()
		if yeni != eski:
			break
	return true


## Güçlendirme seçimi (0..2) ve sonraki dalga.
func choose(i: int) -> bool:
	if phase != "upgrade":
		return false
	if i >= 0 and i < offer.size():
		var k: String = offer[i]
		upgrades[k] = lvl(k) + 1
		if k == "onar":
			hp = mini(hp + 1, max_hp)
		elif k == "odul":
			score += 150 * wave
		elif k == "can":
			max_hp += 1
			hp = max_hp
		_emit("upgrade", {"id": k})
	offer = []
	start_wave(wave + 1)
	return true
