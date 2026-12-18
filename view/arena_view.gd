extends Node2D
## Arena çizimi: kafes, oyuncu, düşmanlar, uyarılar, mermiler. Hepsi _draw ile çizgi ve çokgen;
## toplamalı harmanlama sayesinde üst üste binen geniş-saydam ve ince-parlak çizgiler parlama verir.

const D = preload("res://logic/data.gd")

const P_COL := Color(0.35, 0.95, 1.0)
const BULLET_COL := Color(1.0, 0.3, 0.75)
const GRID_COL := Color(0.12, 0.22, 0.45, 0.22)

var main
var sim
var time := 0.0
var trail: Array = []                # oyuncunun son konumları (atılma izi)
var border_flash := 0.0
var border_col := Color.WHITE
var wave_pulse := 0.0


func setup(p_main) -> void:
	main = p_main
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	main.fx.material = mat


func reset() -> void:
	trail.clear()
	border_flash = 0.0


func on_event(e: Dictionary) -> void:
	match e.type:
		"hurt":
			border_flash = 1.0
			border_col = Color(1.0, 0.25, 0.3)
		"parry":
			border_flash = 0.7
			border_col = Color(0.9, 1.0, 1.0)
		"wave_start", "boss":
			wave_pulse = 1.0


func _process(dt: float) -> void:
	sim = main.sim
	time += dt
	border_flash = maxf(border_flash - dt * 2.5, 0.0)
	wave_pulse = maxf(wave_pulse - dt * 0.8, 0.0)
	if main.state == "play" or main.state == "menu":
		trail.push_front(sim.p_pos)
		if trail.size() > 10:
			trail.pop_back()
	queue_redraw()


# ------------------------------------------------------------------ çizim yardımcıları

func glow_line(pts: PackedVector2Array, col: Color, w: float, closed: bool = false) -> void:
	if closed and pts.size() > 1:
		pts.append(pts[0])
	draw_polyline(pts, Color(col, col.a * 0.10), w * 5.0)
	draw_polyline(pts, Color(col, col.a * 0.25), w * 2.4)
	draw_polyline(pts, col, w)


func glow_circle(c: Vector2, r: float, col: Color, w: float) -> void:
	draw_arc(c, r, 0.0, TAU, 40, Color(col, col.a * 0.10), w * 5.0)
	draw_arc(c, r, 0.0, TAU, 40, Color(col, col.a * 0.25), w * 2.4)
	draw_arc(c, r, 0.0, TAU, 40, col, w)


func poly(c: Vector2, r: float, sides: int, rot: float, stretch: Vector2 = Vector2.ONE) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in sides:
		var a := rot + TAU * float(i) / float(sides)
		var v := Vector2(cos(a) * stretch.x, sin(a) * stretch.y).rotated(0.0)
		pts.append(c + v.rotated(0.0) * r)
	return pts


func shape(c: Vector2, pts_local: Array, rot: float, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts_local:
		out.append(c + (p as Vector2).rotated(rot) * s)
	return out


# ------------------------------------------------------------------ çizim

func _draw() -> void:
	if sim == null:
		return
	_draw_grid()
	for e in sim.enemies:
		_draw_enemy(e)
	_draw_bullets()
	if main.state != "menu" or main.bot != null:
		_draw_player()
	_draw_border()


func _draw_grid() -> void:
	var h := D.HALF
	var step := 40.0
	var near: Vector2 = sim.p_pos
	var x := -h + step
	while x < h - 1.0:
		var k := clampf(1.0 - absf(x - near.x) / 260.0, 0.0, 1.0)
		draw_line(Vector2(x, -h), Vector2(x, h), Color(GRID_COL, GRID_COL.a + k * 0.18 + wave_pulse * 0.15), 1.0)
		x += step
	var y := -h + step
	while y < h - 1.0:
		var k2 := clampf(1.0 - absf(y - near.y) / 260.0, 0.0, 1.0)
		draw_line(Vector2(-h, y), Vector2(h, y), Color(GRID_COL, GRID_COL.a + k2 * 0.18 + wave_pulse * 0.15), 1.0)
		y += step


func _draw_border() -> void:
	var h := D.HALF
	var base := Color(0.3, 0.55, 1.0).lerp(border_col, border_flash)
	base.a = 0.85
	var pts := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	glow_line(pts, base, 2.0 + border_flash * 2.0, true)
	# köşe işaretleri
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector2 = c * (h + 10.0)
		draw_line(p, p - Vector2(c.x * 26.0, 0.0), Color(base, 0.6), 2.0)
		draw_line(p, p - Vector2(0.0, c.y * 26.0), Color(base, 0.6), 2.0)


func _draw_player() -> void:
	var p: Vector2 = sim.p_pos
	var col := P_COL
	if sim.invuln > 0.0 and sim.dash_t <= 0.0 and sim.parry_t <= 0.0:
		col.a = 0.35 if fmod(time * 16.0, 2.0) < 1.0 else 1.0
	# atılma izi
	if sim.p_vel.length() > D.P_SPEED * 1.3:
		for i in range(1, trail.size()):
			var k := 1.0 - float(i) / float(trail.size())
			draw_circle(trail[i], D.P_RADIUS * (0.4 + 0.6 * k), Color(P_COL, 0.16 * k))
	var a: float = sim.aim.angle()
	glow_circle(p, D.P_RADIUS + 2.0, col, 2.0)
	var chev := shape(p, [Vector2(10, 0), Vector2(-5, -7), Vector2(-1, 0), Vector2(-5, 7)], a, 1.0)
	glow_line(chev, Color(1, 1, 1, col.a), 1.6, true)
	# nişan çizgisi
	draw_line(p + Vector2.from_angle(a) * 20.0, p + Vector2.from_angle(a) * 34.0, Color(P_COL, 0.35), 1.5)
	# savuşturma halkası
	if sim.parry_t > 0.0:
		var k2: float = sim.parry_t / sim.parry_window()
		glow_circle(p, D.PARRY_RADIUS * (1.15 - 0.15 * k2), Color(0.85, 1.0, 1.0, 0.5 + 0.5 * k2), 2.5)
	# bekleme göstergeleri: atılma (alt yay) ve savuşturma (üst yay)
	if sim.dash_cd > 0.0:
		var f: float = 1.0 - sim.dash_cd / sim.dash_cooldown()
		draw_arc(p, D.P_RADIUS + 7.0, PI * 0.25, PI * 0.25 + PI * 0.5 * f, 12, Color(P_COL, 0.45), 2.0)
	if sim.parry_cd > 0.0:
		var g: float = 1.0 - sim.parry_cd / D.PARRY_COOLDOWN
		draw_arc(p, D.P_RADIUS + 7.0, -PI * 0.75, -PI * 0.75 + PI * 0.5 * g, 12, Color(0.9, 1.0, 1.0, 0.45), 2.0)


func _draw_bullets() -> void:
	for b in sim.bullets:
		var col := BULLET_COL if b.owner == "enemy" else Color(0.5, 1.0, 1.0)
		var dir: Vector2 = b.vel.normalized()
		var tail: Vector2 = b.pos - b.vel * 0.06
		draw_line(tail, b.pos, Color(col, 0.35), b.r * 1.6)
		var d := shape(b.pos, [Vector2(1, 0), Vector2(0, 0.7), Vector2(-1, 0), Vector2(0, -0.7)], dir.angle(), b.r * 1.3)
		glow_line(d, col, 1.6, true)


func _draw_enemy(e) -> void:
	var def: Dictionary = D.ENEMIES[e.kind]
	var col: Color = def.color
	var r: float = e.r
	if e.spawn_t > 0.0:
		# doğuş uyarısı: daralan halka ve artı
		var k: float = 1.0 - e.spawn_t / D.SPAWN_TIME
		var rr := lerpf(r * 3.2, r, k)
		var a := 0.35 + 0.5 * k
		if fmod(time * 12.0, 2.0) < 1.0:
			a *= 0.6
		glow_circle(e.pos, rr, Color(col, a), 1.5)
		for i in 4:
			var v := Vector2.from_angle(TAU * float(i) / 4.0 + k * 1.5)
			draw_line(e.pos + v * (rr + 4.0), e.pos + v * (rr + 12.0), Color(col, a), 1.5)
		return
	if e.flash > 0.0:
		col = col.lerp(Color.WHITE, 0.8)
	var c: Vector2 = e.pos
	var face: float = e.vel.angle() if e.vel.length() > 5.0 else e.angle
	match e.kind:
		"avci":
			glow_line(shape(c, [Vector2(1.2, 0), Vector2(-0.8, -0.85), Vector2(-0.4, 0), Vector2(-0.8, 0.85)], face, r), col, 2.0, true)
		"kirinti":
			glow_line(shape(c, [Vector2(1.2, 0), Vector2(-0.8, -0.8), Vector2(-0.8, 0.8)], face, r), col, 1.6, true)
		"mizrak":
			if e.state == "aim":
				var k3: float = clampf(1.0 - e.t / 0.6, 0.0, 1.0)
				var dir := Vector2.from_angle(e.angle)
				var seg := 0.0
				while seg < 300.0:
					draw_line(c + dir * seg, c + dir * minf(seg + 14.0, 300.0), Color(col, 0.15 + 0.55 * k3), 2.0)
					seg += 24.0
			var sh := shape(c, [Vector2(1.6, 0), Vector2(0, -0.7), Vector2(-1.0, 0), Vector2(0, 0.7)], e.angle, r)
			glow_line(sh, col if e.state != "tired" else Color(col, 0.5), 2.2, true)
		"nisanci":
			glow_line(poly(c, r, 4, time * 1.5), col, 2.0, true)
			if e.state == "aim":
				var k4: float = clampf(1.0 - e.cd / 0.45, 0.0, 1.0)
				draw_circle(c + Vector2.from_angle(e.angle) * (r + 3.0), 2.0 + 4.0 * k4, Color(BULLET_COL, 0.5 + 0.5 * k4))
				draw_line(c, c + Vector2.from_angle(e.angle) * (40.0 + 80.0 * k4), Color(BULLET_COL, 0.15 + 0.3 * k4), 1.0)
		"bolunen":
			glow_line(poly(c, r, 6, time * 0.6), col, 2.0, true)
			glow_line(poly(c, r * 0.5, 6, -time * 0.9), Color(col, 0.7), 1.4, true)
		"kalkan":
			glow_circle(c, r * 0.75, col, 1.8)
			var arc_w := 2.6 if e.state != "wind" else 4.0
			var sc := col.lerp(Color.WHITE, 0.4 if e.state == "wind" else 0.0)
			if e.stun > 0.0:
				sc = Color(col, 0.25)
			draw_arc(c, r + 2.0, e.angle - deg_to_rad(65.0), e.angle + deg_to_rad(65.0), 16, Color(sc, 0.25), arc_w * 4.0)
			draw_arc(c, r + 2.0, e.angle - deg_to_rad(65.0), e.angle + deg_to_rad(65.0), 16, sc, arc_w)
		"cekirdek":
			glow_line(poly(c, r, 8, e.angle), col, 2.6, true)
			glow_line(poly(c, r * 0.62, 5, -e.angle * 1.6), Color(1.0, 0.5, 0.3), 2.0, true)
			var hpk: float = float(e.hp) / float(e.max_hp)
			draw_arc(c, r + 10.0, -PI * 0.5, -PI * 0.5 + TAU * hpk, 48, Color(col, 0.8), 3.0)
	# çok canlılarda iç işaret
	if e.max_hp > 1 and e.kind != "cekirdek":
		for i in mini(e.hp, 6):
			var v2 := Vector2.from_angle(time * 2.0 + TAU * float(i) / float(mini(e.max_hp, 6)))
			draw_circle(c + v2 * r * 0.35, 1.4, Color(col, 0.9))
	if e.stun > 0.0:
		for i in 3:
			var v3 := Vector2.from_angle(time * 6.0 + TAU * float(i) / 3.0)
			draw_circle(c + Vector2(0, -r - 8.0) + v3 * Vector2(10.0, 3.0), 1.8, Color(1, 1, 0.6, 0.9))
