extends Node2D
## Arena çizimi: zemin, kafes, oyuncu, düşmanlar, uyarılar, mermiler. Hepsi _draw ile çizgi ve çokgen;
## toplamalı harmanlama sayesinde üst üste binen geniş-saydam ve ince-parlak çizgiler parlama verir.
## Renkler view/palet.gd'den gelir. İzler elle tutulan konum geçmişiyle çizilir (parçacık sistemi yok).

const Kayit = preload("res://view/kayit.gd")      # tek çizimde toplama
const D = preload("res://logic/data.gd")
const P = preload("res://view/palet.gd")

const TRAIL_LEN := 16

var _k: Kayit
var main
var sim
var time := 0.0
var trail: Array = []                # oyuncunun son konumları
var enemy_trails := {}               # düşman id -> son konumlar (hızlı türler)
var border_flash := 0.0
var border_col := Color.WHITE
var wave_pulse := 0.0
var isik := P.OYUNCU                  # marketten alınan ışık ve kafes rengi
var kafes := P.KAFES
var guc := 1.0                        # ara sahnede oyuncunun ışığı (1: tam)
var _bg_pts := PackedVector2Array()
var _bg_cols := PackedColorArray()


func setup(p_main) -> void:
	main = p_main
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	main.fx.material = mat
	RenderingServer.set_default_clear_color(P.ZEMIN)   # pencere zemini de paletten
	_build_bg()


func _build_bg() -> void:
	# kafes içi: ortası açık, kenarı koyu yumuşak geçiş (üçgen yelpazesi, köşe renkleri)
	var h := D.HALF
	var ring_pts := [Vector2(-h, -h), Vector2(0, -h), Vector2(h, -h), Vector2(h, 0), Vector2(h, h), Vector2(0, h), Vector2(-h, h), Vector2(-h, 0)]
	for i in ring_pts.size():
		var a: Vector2 = ring_pts[i]
		var b: Vector2 = ring_pts[(i + 1) % ring_pts.size()]
		_bg_pts.append_array([Vector2.ZERO, a, b])
		var ca := P.ARENA_KENAR.lerp(P.ARENA_MERKEZ, 0.35 if a.x == 0.0 or a.y == 0.0 else 0.0)
		var cb := P.ARENA_KENAR.lerp(P.ARENA_MERKEZ, 0.35 if b.x == 0.0 or b.y == 0.0 else 0.0)
		_bg_cols.append_array([P.ARENA_MERKEZ, ca, cb])


func reset() -> void:
	trail.clear()
	enemy_trails.clear()
	border_flash = 0.0


func on_event(e: Dictionary) -> void:
	match e.type:
		"hurt":
			border_flash = 1.0
			border_col = P.HASAR
		"parry":
			border_flash = 0.7
			border_col = P.SAVUSTURMA
		"wave_start", "boss":
			wave_pulse = 1.0


func _process(dt: float) -> void:
	sim = main.sim
	time += dt
	border_flash = maxf(border_flash - dt * 2.5, 0.0)
	wave_pulse = maxf(wave_pulse - dt * 0.8, 0.0)
	if main.state in ["play", "menu", "sahne"]:
		trail.push_front(sim.p_pos)
		if trail.size() > TRAIL_LEN:
			trail.pop_back()
		_update_enemy_trails()
	queue_redraw()


func _update_enemy_trails() -> void:
	var alive := {}
	for e in sim.enemies:
		if e.spawn_t > 0.0 or not (e.kind in ["avci", "kirinti", "mizrak"]):
			continue
		alive[e.id] = true
		var t: Array = enemy_trails.get(e.id, [])
		t.push_front(e.pos)
		if t.size() > 7:
			t.pop_back()
		enemy_trails[e.id] = t
	for k in enemy_trails.keys():
		if not alive.has(k):
			enemy_trails.erase(k)


# ------------------------------------------------------------------ çizim yardımcıları

func glow_line(pts: PackedVector2Array, col: Color, w: float, closed: bool = false) -> void:
	if closed and pts.size() > 1:
		pts.append(pts[0])
	_k.draw_polyline(pts, Color(col, col.a * 0.09), w * 5.5)
	_k.draw_polyline(pts, Color(col, col.a * 0.24), w * 2.4)
	_k.draw_polyline(pts, col, w)


func glow_circle(c: Vector2, r: float, col: Color, w: float) -> void:
	_k.draw_arc(c, r, 0.0, TAU, 40, Color(col, col.a * 0.09), w * 5.5)
	_k.draw_arc(c, r, 0.0, TAU, 40, Color(col, col.a * 0.24), w * 2.4)
	_k.draw_arc(c, r, 0.0, TAU, 40, col, w)


## İz: eski noktaya doğru sönen çizgi; iki geçiş (geniş hale + ince çekirdek), her biri tek çizim çağrısı.
func light_trail(pts: Array, col: Color, w: float, alpha: float) -> void:
	var n := pts.size()
	if n < 2:
		return
	var p := PackedVector2Array(pts)
	var halo := PackedColorArray()
	var core := PackedColorArray()
	halo.resize(n)
	core.resize(n)
	for i in n:
		var k := 1.0 - float(i) / float(n - 1)
		halo[i] = Color(col, alpha * 0.22 * k)
		core[i] = Color(col, alpha * k)
	_k.draw_polyline_colors(p, halo, w * 2.6)
	_k.draw_polyline_colors(p, core, w)


func poly(c: Vector2, r: float, sides: int, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in sides:
		var a := rot + TAU * float(i) / float(sides)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func shape(c: Vector2, pts_local: Array, rot: float, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts_local:
		out.append(c + (p as Vector2).rotated(rot) * s)
	return out


## Kapalı şekil: içi hafif dolu (derinlik), kenarı parlak.
func solid(pts: PackedVector2Array, col: Color, w: float, fill: float = 0.14) -> void:
	_k.draw_colored_polygon(pts, Color(col, fill * col.a))
	glow_line(pts, col, w, true)


# ------------------------------------------------------------------ çizim

func _draw() -> void:
	if sim == null:
		return
	_k = Kayit.new(self)
	_draw_floor()
	_draw_grid()
	_draw_cage()
	for e in sim.enemies:
		_draw_enemy(e)
	_draw_bullets()
	if main.state != "menu" or main.bot != null:
		_draw_player()
	_draw_border()
	_k.bas(self)


func _draw_floor() -> void:
	_k.draw_polygon(_bg_pts, _bg_cols)
	# yavaş akan tarama bandı: kafesin içinde aşağı süzülen yumuşak ışık
	var h := D.HALF
	var y := fmod(time * 70.0, h * 2.0 + 160.0) - h - 80.0
	var top := clampf(y - 18.0, -h, h)
	var bot := clampf(y + 18.0, -h, h)
	if bot > top:
		_k.draw_rect(Rect2(-h, top, h * 2.0, bot - top), Color(P.TARAMA, P.TARAMA.a * 2.0))


func _draw_grid() -> void:
	var h := D.HALF
	var step := 40.0
	var near: Vector2 = sim.p_pos
	var x := -h + step
	while x < h - 1.0:
		var k := clampf(1.0 - absf(x - near.x) / 260.0, 0.0, 1.0)
		_k.draw_line(Vector2(x, -h), Vector2(x, h), Color(P.IZGARA, P.IZGARA.a + k * 0.16 + wave_pulse * 0.18), 1.0)
		x += step
	var y := -h + step
	while y < h - 1.0:
		var k2 := clampf(1.0 - absf(y - near.y) / 260.0, 0.0, 1.0)
		_k.draw_line(Vector2(-h, y), Vector2(h, y), Color(P.IZGARA, P.IZGARA.a + k2 * 0.16 + wave_pulse * 0.18), 1.0)
		y += step
	# oyuncunun yakınındaki kesişimlerde küçük ışık noktaları
	var gx0 := floorf((near.x + h) / step) * step - h
	var gy0 := floorf((near.y + h) / step) * step - h
	for i in range(-1, 3):
		for j in range(-1, 3):
			var p := Vector2(gx0 + float(i) * step, gy0 + float(j) * step)
			if absf(p.x) >= h or absf(p.y) >= h:
				continue
			var k3 := clampf(1.0 - p.distance_to(near) / 120.0, 0.0, 1.0)
			if k3 > 0.0:
				_k.draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color(kafes, 0.55 * k3))


## Kafes deseni: direkler, ayna duvarların çift çizgisi, kızgın duvar ve uyarısı.
func _draw_cage() -> void:
	var h := D.HALF
	for q in sim.pillars:
		_k.draw_circle(q, D.PILLAR_R * 1.7, Color(kafes, 0.07 + 0.08 * wave_pulse))
		solid(poly(q, D.PILLAR_R, 6, time * 0.5), kafes, 2.4, 0.2)
		glow_line(poly(q, D.PILLAR_R * 0.5, 6, -time * 0.8), Color(P.OYUNCU_CEKIRDEK, 0.5), 1.2, true)
	if "ayna" in sim.cage:
		var m := h - 7.0
		glow_line(PackedVector2Array([Vector2(-m, -m), Vector2(m, -m), Vector2(m, m), Vector2(-m, m)]), Color(P.AYNA, 0.55), 1.4, true)
		# kenar boyunca kısa eğik parıltılar: cam hissi
		for i in 32:
			var q2 := _edge_point(fmod(float(i) * h * 0.25 + 30.0, h * 8.0), h - 3.5)
			_k.draw_line(q2 + Vector2(-4, 4), q2 + Vector2(4, -4), Color(P.AYNA, 0.35 + 0.3 * sin(time * 2.0 + float(i))), 1.2)
	if sim.hot_side >= 0 and (sim.hot_warn > 0.0 or sim.hot_t > 0.0):
		var n: Vector2 = sim.side_normal(sim.hot_side)
		var along := n.orthogonal()
		var mid := -n * h
		if sim.hot_warn > 0.0:
			var on := fmod(sim.hot_warn * 5.0, 1.0) < 0.55
			var s0 := -h
			while s0 < h:                       # uyarı: kesik çizgi yanıp söner
				_k.draw_line(mid + n * 6.0 + along * s0, mid + n * 6.0 + along * minf(s0 + 20.0, h), Color(P.HASAR, 0.85 if on else 0.3), 4.0)
				s0 += 32.0
		else:
			var fade := clampf(sim.hot_t / 0.4, 0.0, 1.0)
			for k in 3:                          # kenardan içeri sönen ısı
				var dd := D.HOT_DEPTH * float(k + 1)
				_k.draw_colored_polygon(PackedVector2Array([mid - along * h, mid + along * h, mid + along * h + n * dd, mid - along * h + n * dd]), Color(P.HASAR, 0.13 * fade))
			var zig := PackedVector2Array()
			for i2 in 65:
				var jit := absf(sin(float(i2) * 12.9 + floorf(time * 24.0) * 4.7)) * D.HOT_DEPTH
				zig.append(mid + along * (-h + float(i2) * h / 32.0) + n * jit)
			glow_line(zig, Color(P.KIZGIN, fade), 2.0)


func _draw_border() -> void:
	var h := D.HALF
	var base := kafes.lerp(border_col, border_flash)
	base.a = 0.9
	var pts := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	glow_line(pts, base, 2.0 + border_flash * 2.0, true)
	# kenarda dolaşan ışık: kafesin canlı olduğunu söyler
	var per := h * 8.0
	for n in 2:
		var d := fmod(time * 160.0 + float(n) * per * 0.5, per)
		var q := _edge_point(d, h)
		_k.draw_circle(q, 3.0, Color(P.OYUNCU_CEKIRDEK, 0.6))
		_k.draw_circle(q, 9.0, Color(base, 0.12))
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector2 = c * (h + 10.0)
		_k.draw_line(p, p - Vector2(c.x * 26.0, 0.0), Color(base, 0.6), 2.0)
		_k.draw_line(p, p - Vector2(0.0, c.y * 26.0), Color(base, 0.6), 2.0)


func _edge_point(d: float, h: float) -> Vector2:
	var side := int(d / (h * 2.0))
	var t := fmod(d, h * 2.0) - h
	match side:
		0: return Vector2(t, -h)
		1: return Vector2(h, t)
		2: return Vector2(-t, h)
	return Vector2(-h, -t)


func _draw_player() -> void:
	var p: Vector2 = sim.p_pos
	var col := isik
	if main.state == "sahne":
		col.a = guc
		if guc <= 0.01:
			return
	elif sim.invuln > 0.0 and sim.dash_t <= 0.0 and sim.parry_t <= 0.0:
		col.a = 0.35 if fmod(time * 16.0, 2.0) < 1.0 else 1.0
	# ışık izi: yürürken ince, atılırken kalın ve parlak
	var fast: bool = sim.p_vel.length() > D.P_SPEED * 1.3
	light_trail(trail, isik, 5.0 if fast else 2.0, 0.85 if fast else 0.35)
	var a: float = sim.aim.angle()
	_k.draw_circle(p, D.P_RADIUS + 1.0, Color(isik, 0.10 * col.a))
	glow_circle(p, D.P_RADIUS + 2.0, col, 2.0)
	var chev := shape(p, [Vector2(10, 0), Vector2(-5, -7), Vector2(-1, 0), Vector2(-5, 7)], a, 1.0)
	glow_line(chev, Color(P.OYUNCU_CEKIRDEK, col.a), 1.6, true)
	_k.draw_line(p + Vector2.from_angle(a) * 20.0, p + Vector2.from_angle(a) * 34.0, Color(isik, 0.35), 1.5)
	if sim.yavas_t > 0.0:                 # Yavaş an: kalan süre halkası
		_k.draw_arc(p, 46.0, -PI * 0.5, -PI * 0.5 + TAU * sim.yavas_t / D.YAVAS_SURE, 40, Color(P.AYNA, 0.75), 3.0)
	if sim.parry_t > 0.0:
		var k2: float = sim.parry_t / sim.parry_window()
		glow_circle(p, D.PARRY_RADIUS * (1.15 - 0.15 * k2), Color(P.SAVUSTURMA, 0.5 + 0.5 * k2), 2.5)
	if sim.dash_cd > 0.0:
		var f: float = 1.0 - sim.dash_cd / sim.dash_cooldown()
		_k.draw_arc(p, D.P_RADIUS + 7.0, PI * 0.25, PI * 0.25 + PI * 0.5 * f, 12, Color(isik, 0.45), 2.0)
	if sim.parry_cd > 0.0:
		var g: float = 1.0 - sim.parry_cd / D.PARRY_COOLDOWN
		_k.draw_arc(p, D.P_RADIUS + 7.0, -PI * 0.75, -PI * 0.75 + PI * 0.5 * g, 12, Color(P.SAVUSTURMA, 0.45), 2.0)


func _draw_bullets() -> void:
	for b in sim.bullets:
		var enemy: bool = b.owner == "enemy"
		var col := P.DUSMAN_MERMI if enemy else P.DOST_MERMI
		var dir: Vector2 = b.vel.normalized()
		var tail: Vector2 = b.pos - b.vel * 0.11
		_k.draw_line(tail, b.pos, Color(col, 0.10), b.r * 3.2)
		_k.draw_line(tail, b.pos, Color(col, 0.45), b.r * 1.2)
		_k.draw_circle(b.pos, b.r * 2.2, Color(col, 0.10))
		var d := shape(b.pos, [Vector2(1, 0), Vector2(0, 0.7), Vector2(-1, 0), Vector2(0, -0.7)], dir.angle(), b.r * 1.3)
		glow_line(d, col, 1.6, true)
		_k.draw_circle(b.pos, b.r * 0.45, Color(P.OYUNCU_CEKIRDEK, 0.9))   # beyaz çekirdek: kalabalıkta okunur


func _draw_enemy(e) -> void:
	var col: Color = P.dusman(e.kind)
	var r: float = e.r
	if e.spawn_t > 0.0:
		var k: float = 1.0 - e.spawn_t / D.SPAWN_TIME
		var rr := lerpf(r * 3.2, r, k)
		var a := 0.35 + 0.5 * k
		if fmod(time * 12.0, 2.0) < 1.0:
			a *= 0.6
		glow_circle(e.pos, rr, Color(col, a), 1.5)
		for i in 4:
			var v := Vector2.from_angle(TAU * float(i) / 4.0 + k * 1.5)
			_k.draw_line(e.pos + v * (rr + 4.0), e.pos + v * (rr + 12.0), Color(col, a), 1.5)
		return
	if enemy_trails.has(e.id):
		light_trail(enemy_trails[e.id], col, 2.0, 0.5)
	if e.flash > 0.0:
		col = col.lerp(Color.WHITE, 0.8)
	var c: Vector2 = e.pos
	var face: float = e.vel.angle() if e.vel.length() > 5.0 else e.angle
	match e.kind:
		"avci":
			solid(shape(c, [Vector2(1.2, 0), Vector2(-0.8, -0.85), Vector2(-0.4, 0), Vector2(-0.8, 0.85)], face, r), col, 2.0)
		"kirinti":
			solid(shape(c, [Vector2(1.2, 0), Vector2(-0.8, -0.8), Vector2(-0.8, 0.8)], face, r), col, 1.6)
		"mizrak":
			if e.state == "aim":
				var k3: float = clampf(1.0 - e.t / 0.6, 0.0, 1.0)
				var dir := Vector2.from_angle(e.angle)
				var seg := 0.0
				while seg < 300.0:
					_k.draw_line(c + dir * seg, c + dir * minf(seg + 14.0, 300.0), Color(col, 0.15 + 0.55 * k3), 2.0 + k3)
					seg += 24.0
			var sh := shape(c, [Vector2(1.6, 0), Vector2(0, -0.7), Vector2(-1.0, 0), Vector2(0, 0.7)], e.angle, r)
			solid(sh, col if e.state != "tired" else Color(col, 0.5), 2.2)
		"nisanci":
			solid(poly(c, r, 4, time * 1.5), col, 2.0)
			if e.state == "aim":
				var k4: float = clampf(1.0 - e.cd / 0.45, 0.0, 1.0)
				_k.draw_circle(c + Vector2.from_angle(e.angle) * (r + 3.0), 2.0 + 4.0 * k4, Color(P.DUSMAN_MERMI, 0.5 + 0.5 * k4))
				_k.draw_line(c, c + Vector2.from_angle(e.angle) * (40.0 + 80.0 * k4), Color(P.DUSMAN_MERMI, 0.15 + 0.3 * k4), 1.0)
		"bolunen":
			solid(poly(c, r, 6, time * 0.6), col, 2.0, 0.10)
			glow_line(poly(c, r * 0.5, 6, -time * 0.9), Color(col, 0.7), 1.4, true)
		"kalkan":
			solid(poly(c, r * 0.75, 12, 0.0), col, 1.8, 0.12)
			var arc_w := 2.6 if e.state != "wind" else 4.0
			var sc := P.KALKAN_YAYI.lerp(Color.WHITE, 0.5 if e.state == "wind" else 0.0)
			if e.stun > 0.0:
				sc = Color(P.KALKAN_YAYI, 0.25)
			_k.draw_arc(c, r + 2.0, e.angle - deg_to_rad(65.0), e.angle + deg_to_rad(65.0), 16, Color(sc, 0.22), arc_w * 4.0)
			_k.draw_arc(c, r + 2.0, e.angle - deg_to_rad(65.0), e.angle + deg_to_rad(65.0), 16, sc, arc_w)
		"cekirdek":
			_k.draw_circle(c, r * 1.6, Color(col, 0.05))
			solid(poly(c, r, 8, e.angle), col, 2.6, 0.08)
			glow_line(poly(c, r * 0.62, 5, -e.angle * 1.6), P.dusman("mizrak"), 2.0, true)
			var hpk: float = float(e.hp) / float(e.max_hp)
			_k.draw_arc(c, r + 10.0, -PI * 0.5, -PI * 0.5 + TAU * hpk, 48, Color(col, 0.8), 3.0)
		"koc":
			if e.state == "aim":
				var k5: float = clampf(1.0 - e.t / 1.0, 0.0, 1.0)
				var d5 := Vector2.from_angle(e.angle)
				# çizgi kafes duvarında biter (hücum oraya kadar gider)
				var len5 := 2000.0
				if absf(d5.x) > 0.001:
					len5 = minf(len5, (D.HALF * signf(d5.x) - c.x) / d5.x)
				if absf(d5.y) > 0.001:
					len5 = minf(len5, (D.HALF * signf(d5.y) - c.y) / d5.y)
				var s5 := 0.0
				while s5 < len5:
					_k.draw_line(c + d5 * s5, c + d5 * minf(s5 + 20.0, len5), Color(col, 0.18 + 0.6 * k5), 3.0 + 3.0 * k5)
					s5 += 32.0
			_k.draw_circle(c, r * 1.5, Color(col, 0.05))
			var body := shape(c, [Vector2(1.35, 0), Vector2(0.35, -1.0), Vector2(-1.0, -0.85), Vector2(-0.6, 0), Vector2(-1.0, 0.85), Vector2(0.35, 1.0)], e.angle, r)
			solid(body, col if e.state != "tired" else Color(col, 0.45), 2.6, 0.08)
			glow_line(poly(c + Vector2.from_angle(e.angle) * r * 0.2, r * 0.38, 3, e.angle), P.dusman("cekirdek"), 1.8, true)
			var hpk2: float = float(e.hp) / float(e.max_hp)
			_k.draw_arc(c, r + 12.0, -PI * 0.5, -PI * 0.5 + TAU * hpk2, 48, Color(col, 0.8), 3.0)
	if e.max_hp > 1 and not (e.kind in D.BOSSES):
		for i in mini(e.hp, 6):
			var v2 := Vector2.from_angle(time * 2.0 + TAU * float(i) / float(mini(e.max_hp, 6)))
			_k.draw_circle(c + v2 * r * 0.35, 1.4, Color(col, 0.9))
	if e.stun > 0.0:
		for i in 3:
			var v3 := Vector2.from_angle(time * 6.0 + TAU * float(i) / 3.0)
			_k.draw_circle(c + Vector2(0, -r - 8.0) + v3 * Vector2(10.0, 3.0), 1.8, Color(P.ALTIN, 0.9))
