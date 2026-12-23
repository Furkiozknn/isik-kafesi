extends Node2D
## Ucuz efektler: kıvılcım çizgileri, şok halkaları, kesik yayı, ölen düşmanın parçalanan kenarları, puan yazısı.
## Hepsi tek _draw içinde; sayı üst sınırlı.

const Kayit = preload("res://view/kayit.gd")      # tek çizimde toplama
const D = preload("res://logic/data.gd")
const P = preload("res://view/palet.gd")
const MAX_SPARKS := 400

var _k: Kayit
var isik := P.OYUNCU         # oyuncunun rengi (market)
var sparks: Array = []       # [pos, vel, life, max, col, len]
var rings: Array = []        # [pos, r0, r1, life, max, col, w]
var arcs: Array = []         # [pos, angle, arc, reach, life, max, power]
var shards: Array = []       # [pos, vel, a, spin, len, life, max, col]
var texts: Array = []        # [pos, text, life, col, size]
var font: Font
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	font = ThemeDB.fallback_font
	rng.randomize()


func clear() -> void:
	sparks.clear()
	rings.clear()
	arcs.clear()
	shards.clear()
	texts.clear()


func count() -> int:
	return sparks.size() + rings.size() + arcs.size() + shards.size() + texts.size()


func burst(p: Vector2, col: Color, n: int, speed: float, dir: Vector2 = Vector2.ZERO, spread: float = PI, length: float = 8.0) -> void:
	for i in n:
		if sparks.size() >= MAX_SPARKS:
			return
		var a := (dir.angle() if dir != Vector2.ZERO else rng.randf() * TAU) + rng.randf_range(-spread, spread)
		var v := Vector2.from_angle(a) * speed * rng.randf_range(0.35, 1.0)
		var life := rng.randf_range(0.25, 0.55)
		sparks.append([p, v, life, life, col, length * rng.randf_range(0.6, 1.3)])


func ring(p: Vector2, r0: float, r1: float, col: Color, life: float = 0.35, w: float = 2.5) -> void:
	rings.append([p, r0, r1, life, life, col, w])


func text(p: Vector2, s: String, col: Color, size: int = 16) -> void:
	if texts.size() < 30:
		texts.append([p, s, 0.9, col, size])


func shatter(p: Vector2, r: float, col: Color, n: int) -> void:
	for i in n:
		var a := TAU * float(i) / float(n)
		var v := Vector2.from_angle(a + rng.randf_range(-0.3, 0.3)) * rng.randf_range(80.0, 220.0)
		shards.append([p + Vector2.from_angle(a) * r * 0.7, v, a + PI * 0.5, rng.randf_range(-12.0, 12.0), r * 0.9, 0.6, 0.6, col])


func on_event(e: Dictionary) -> void:
	match e.type:
		"slash":
			arcs.append([e.pos, e.angle, e.arc, e.reach, 0.16, 0.16, e.power])
		"hit":
			var col: Color = P.dusman(e.kind)
			burst(e.pos, col.lerp(Color.WHITE, 0.5), 10, 380.0, e.dir, 0.6, 10.0)
			ring(e.pos, 6.0, 26.0, Color(P.OYUNCU_CEKIRDEK, 0.8), 0.18, 2.0)
		"kill":
			var col2: Color = P.dusman(e.kind)
			var big: bool = e.kind in ["cekirdek", "koc"]
			shatter(e.pos, e.r, col2, 16 if big else 6)
			burst(e.pos, col2, 50 if big else 16, 520.0 if big else 300.0)
			ring(e.pos, e.r, e.r * (6.0 if big else 3.2), Color(col2, 0.8), 0.5 if big else 0.32, 3.0)
			text(e.pos + Vector2(0, -e.r - 6.0), "+%d" % int(e.score), P.ALTIN, 20 if big else 15)
		"block":
			burst(e.pos, P.KALKAN_YAYI, 12, 260.0, -e.dir, 0.9, 6.0)
			ring(e.pos, 4.0, 18.0, P.KALKAN_YAYI, 0.15, 2.0)
		"slam":
			var sc := P.KIZGIN if e.hot else P.KAFES.lerp(Color.WHITE, 0.4)
			burst(e.pos, sc, 26 if e.hot else 14, 380.0, e.dir, 1.3, 10.0)
			ring(e.pos, 6.0, 70.0 if e.hot else 44.0, sc, 0.3, 3.0)
			text(e.pos + e.dir * 26.0, "YANDI" if e.hot else "ÇARPTI", sc, 14)
		"bounce":
			burst(e.pos, P.AYNA, 4, 160.0)
		"guard_break":
			burst(e.pos, P.KALKAN_YAYI, 26, 420.0, e.dir, 1.2, 12.0)
			ring(e.pos, 10.0, 60.0, P.KALKAN_YAYI, 0.35, 3.0)
			text(e.pos + Vector2(0, -26), "KIRILDI", P.KALKAN_YAYI, 14)
		"parry":
			burst(e.pos, P.SAVUSTURMA, 20, 420.0)
			ring(e.pos, 8.0, 70.0, P.SAVUSTURMA, 0.3, 3.0)
			text(e.pos + Vector2(0, -24), "SAVUŞTURMA", P.SAVUSTURMA, 14)
		"hurt":
			burst(e.pos, P.HASAR, 24, 360.0)
			ring(e.pos, 10.0, 90.0, Color(P.HASAR, 0.9), 0.4, 3.0)
		"dash":
			ring(e.pos, 4.0, 22.0, Color(isik, 0.6), 0.2, 2.0)
		"spawn":
			if not e.warn:
				ring(e.pos, 2.0, e.r * 2.0, Color(P.dusman(e.kind), 0.7), 0.2, 1.5)
		"charge":
			burst(e.pos, P.dusman("mizrak"), 10, 200.0, -e.dir, 0.4, 10.0)
		"burst":
			ring(e.pos, 30.0, 70.0, Color(P.ALTIN, 0.8), 0.3, 3.0)
		"wall":
			burst(e.pos, P.dusman("mizrak"), 10, 200.0)
		"heal":
			ring(e.pos, 30.0, 6.0, P.OYUNCU, 0.5, 2.5)
			text(e.pos + Vector2(0, -24), "+1 CAN", P.OYUNCU, 14)
		"patla":
			ring(e.pos, 12.0, D.PATLA_R, P.OYUNCU_CEKIRDEK, 0.4, 5.0)
			ring(e.pos, 6.0, D.PATLA_R * 0.7, isik, 0.5, 3.0)
			burst(e.pos, isik, 60, 760.0, Vector2.ZERO, PI, 16.0)
			text(e.pos + Vector2(0, -30), "PATLAMA", P.OYUNCU_CEKIRDEK, 18)
		"yavas":
			ring(e.pos, D.HALF, 46.0, P.AYNA, 0.5, 3.0)
			text(e.pos + Vector2(0, -56), "YAVAŞ AN", P.AYNA, 18)
		"son":
			ring(e.pos, 160.0, 10.0, P.ALTIN, 0.6, 4.0)
			burst(e.pos, P.ALTIN, 40, 420.0)
			text(e.pos + Vector2(0, -30), "SON KIVILCIM", P.ALTIN, 18)
		"yanki", "diken":
			ring(e.pos, 10.0, D.KART_R, P.SAVUSTURMA if e.type == "yanki" else isik, 0.3, 3.0)


func _process(dt: float) -> void:
	for i in range(sparks.size() - 1, -1, -1):
		var s: Array = sparks[i]
		s[2] -= dt
		if s[2] <= 0.0:
			sparks.remove_at(i)
			continue
		s[0] += s[1] * dt
		s[1] *= 1.0 - 4.0 * dt
	for i in range(rings.size() - 1, -1, -1):
		rings[i][3] -= dt
		if rings[i][3] <= 0.0:
			rings.remove_at(i)
	for i in range(arcs.size() - 1, -1, -1):
		arcs[i][4] -= dt
		if arcs[i][4] <= 0.0:
			arcs.remove_at(i)
	for i in range(shards.size() - 1, -1, -1):
		var sh: Array = shards[i]
		sh[5] -= dt
		if sh[5] <= 0.0:
			shards.remove_at(i)
			continue
		sh[0] += sh[1] * dt
		sh[1] *= 1.0 - 2.5 * dt
		sh[2] += sh[3] * dt
	for i in range(texts.size() - 1, -1, -1):
		texts[i][2] -= dt
		texts[i][0].y -= 30.0 * dt
		if texts[i][2] <= 0.0:
			texts.remove_at(i)
	queue_redraw()


func _draw() -> void:
	_k = Kayit.new(self)
	for a in arcs:
		var k: float = a[4] / a[5]
		var half := deg_to_rad(float(a[2])) * 0.5
		var col := P.KESIK if not a[6] else P.KESIK_GUCLU
		var r: float = a[3]
		# hilal: dıştan içe birkaç yay
		for j in 4:
			var rr := r * (0.55 + 0.15 * float(j))
			_k.draw_arc(a[0], rr, a[1] - half, a[1] + half, 24, Color(col, k * (0.18 + 0.2 * float(j))), 3.0 + 3.0 * float(j) * k)
		_k.draw_arc(a[0], r, a[1] - half, a[1] + half, 24, Color(P.OYUNCU_CEKIRDEK, k), 2.0)
	for s in sparks:
		var k2: float = s[2] / s[3]
		var v: Vector2 = s[1]
		var tail: Vector2 = s[0] - v.normalized() * float(s[5]) * (0.4 + k2)
		_k.draw_line(tail, s[0], Color(s[4], k2), 1.6)
	for rg in rings:
		var k3: float = 1.0 - rg[3] / rg[4]
		var rr2: float = lerpf(rg[1], rg[2], 1.0 - pow(1.0 - k3, 2.0))
		_k.draw_arc(rg[0], rr2, 0.0, TAU, 36, Color(rg[5], (1.0 - k3) * rg[5].a), rg[6])
	for sh in shards:
		var k4: float = sh[5] / sh[6]
		var d := Vector2.from_angle(sh[2]) * float(sh[4]) * 0.5
		_k.draw_line(sh[0] - d, sh[0] + d, Color(sh[7], k4), 2.0)
		_k.draw_line(sh[0] - d, sh[0] + d, Color(sh[7], k4 * 0.25), 6.0)
	for t in texts:
		var a2: float = clampf(t[2] / 0.3, 0.0, 1.0)
		var w := font.get_string_size(tr(t[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, t[4]).x
		_k.draw_string(font, t[0] - Vector2(w * 0.5, 0.0), tr(t[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, t[4], Color(t[3], a2))
	_k.bas(self)