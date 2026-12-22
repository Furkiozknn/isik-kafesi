extends RefCounted
## Kendi kendine oynayan bot: simülasyonu okur, insan girdisiyle aynı sözlüğü üretir.
## Beceri ayarları: react (karar aralığı sn), parry (mermiyi savuşturma olasılığı), dodge (tehlikeden atılma
## olasılığı), aggro (saldırganlık 0..1), noise (nişan sapması, radyan), pick (güçlendirme tercih sırası).

const D = preload("res://logic/data.gd")

var cfg := {"react": 0.12, "parry": 0.6, "dodge": 0.8, "aggro": 0.7, "noise": 0.12,
	"pick": ["genis", "keskin", "can", "cevik", "dalga", "yansit", "hiz", "iz", "sifa"],
	"pick_mode": "order", "mash": 0.0, "spend": 0.0}
## pick_mode: order (tercih sırası) | first (hep ilk kart) | random | explore (en az seçileni dener)
## mash: her karede rastgele vurma olasılığı/sn; spend: tehlike yokken atılma/savuşturmayı harcama olasılığı/sn
var rng := RandomNumberGenerator.new()
var _t := 0.0
var _move := Vector2.ZERO
var _aim := Vector2.RIGHT
var _orbit := 1.0


func _init(settings: Dictionary = {}, seed_value: int = 1) -> void:
	for k in settings:
		cfg[k] = settings[k]
	rng.seed = seed_value


## Güçlendirme ekranında seçim (tercih sırasına göre).
func choose(sim) -> int:
	if sim.offer.is_empty():
		return 0
	match str(cfg.pick_mode):
		"first":
			return 0
		"random":
			return rng.randi_range(0, sim.offer.size() - 1)
		"explore":
			var low := 0
			for i in sim.offer.size():
				if sim.lvl(sim.offer[i]) < sim.lvl(sim.offer[low]):
					low = i
			return low
	var best := 0
	var best_rank := 999
	for i in sim.offer.size():
		var rank: int = cfg.pick.find(sim.offer[i])
		if rank < 0:
			rank = 50
		if rank < best_rank:
			best_rank = rank
			best = i
	return best


func think(sim, dt: float) -> Dictionary:
	var out := {"move": _move, "aim": _aim, "slash": false, "dash": false, "parry": false}
	if sim.phase != "fight":
		return out
	_t -= dt
	var p: Vector2 = sim.p_pos
	# ---- anlık tehlike (her karede bakar ama tepki olasılığa bağlı)
	var danger := Vector2.ZERO
	var bullet_close := false
	for b in sim.bullets:
		if b.owner != "enemy":
			continue
		var rel: Vector2 = p - b.pos
		var d: float = rel.length()
		if d < 90.0 and b.vel.dot(rel) > 0.0:
			var closing: float = b.vel.dot(rel / maxf(d, 0.01))
			if d / maxf(closing, 1.0) < 0.3:
				bullet_close = true
				danger += rel.normalized()
	for e in sim.enemies:
		if not e.active() or e.stun > 0.0:
			continue
		var rel2: Vector2 = p - e.pos
		var d2: float = rel2.length()
		if (e.kind == "mizrak" and (e.state == "charge" or (e.state == "aim" and e.t < 0.15)) and d2 < 260.0) \
				or (e.kind == "koc" and (e.state == "charge" or (e.state == "aim" and e.t < 0.25)) and d2 < 420.0) \
				or (e.kind == "kalkan" and e.state == "bash" and d2 < 90.0):
			if Vector2.from_angle(e.angle).dot(rel2.normalized()) > 0.85:
				danger += rel2.normalized()
				bullet_close = bullet_close or d2 < 70.0
	if danger != Vector2.ZERO:
		if bullet_close and sim.parry_cd <= 0.0 and rng.randf() < float(cfg.parry) * dt * 20.0:
			out.parry = true
		elif sim.dash_cd <= 0.0 and rng.randf() < float(cfg.dodge) * dt * 12.0:
			out.dash = true
			out.move = danger.normalized().orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
			return out
	if float(cfg.spend) > 0.0 and rng.randf() < float(cfg.spend) * dt:
		if sim.dash_cd <= 0.0 and rng.randf() < 0.5:
			out.dash = true
		elif sim.parry_cd <= 0.0:
			out.parry = true
	var mash: bool = float(cfg.mash) > 0.0 and rng.randf() < float(cfg.mash) * dt
	# ---- karar (tepki aralığıyla)
	if _t > 0.0:
		out.slash = _want_slash(sim) or mash
		return out
	_t = float(cfg.react) * rng.randf_range(0.7, 1.3)
	var target = null
	var td := 1.0e9
	var crowd := Vector2.ZERO
	for e in sim.enemies:
		if not e.active():
			continue
		var d3: float = e.pos.distance_to(p)
		if d3 < td:
			td = d3
			target = e
		if d3 < 110.0:
			crowd += (p - e.pos).normalized() * (110.0 - d3) / 110.0
	var mv := Vector2.ZERO
	if target != null:
		var goal: Vector2 = target.pos
		if target.kind == "kalkan":
			goal = target.pos - Vector2.from_angle(target.angle) * 45.0     # arkasına dolan
			if absf(goal.x) > D.HALF - 25.0 or absf(goal.y) > D.HALF - 25.0 or td < 80.0:
				goal = target.pos         # arkası duvar ya da çok yakın: önden kombo (3. vuruş kalkanı kırar)
		elif target.kind == "nisanci" or (target.kind == "mizrak" and target.state != "tired"):
			goal = target.pos + (p - target.pos).normalized() * 40.0
		var want := goal - p
		var ready: bool = sim.slash_t < 0.0
		if ready and float(cfg.aggro) > rng.randf() * 0.6:
			mv = want.normalized()
		else:
			# yan yana dolaş: mesafeyi koru
			mv = want.normalized().orthogonal() * _orbit + want.normalized() * (0.4 if td > 120.0 else -0.5)
			if rng.randf() < 0.05:
				_orbit = -_orbit
		var aim_dir: Vector2 = (target.pos - p).normalized()
		_aim = aim_dir.rotated(rng.randf_range(-1.0, 1.0) * float(cfg.noise))
	mv += crowd * (1.6 - float(cfg.aggro))
	if sim.hot_side >= 0:                                 # kızgın duvardan uzak dur
		var hd: float = D.HALF + p.dot(sim.side_normal(sim.hot_side))
		if hd < 80.0:
			mv += sim.side_normal(sim.hot_side) * (80.0 - hd) / 80.0 * 3.0 * float(cfg.dodge)
	mv += -p / D.HALF * 0.5 * (p.length() / D.HALF)       # köşeye sıkışma
	_move = mv.limit_length(1.0)
	out.move = _move
	out.aim = _aim
	out.slash = _want_slash(sim)
	return out


func _want_slash(sim) -> bool:
	if sim.slash_t >= 0.0:
		return false
	var reach: float = sim.slash_reach()
	for e in sim.enemies:
		if e.active() and e.pos.distance_to(sim.p_pos) < reach + e.r - 4.0:
			if sim.in_arc(sim.p_pos, _aim.angle(), sim.slash_arc() * 0.8, reach, e.pos, e.r):
				return true
	return false
