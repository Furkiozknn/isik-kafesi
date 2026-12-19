extends Node
## Prosedürel ses: tüm efektler ve müzik açılışta kodla üretilir (hazır ses dosyası yok).
## Müzik 128 BPM, 4 ölçülük döngü: sakin katman (ped + arpej) hep çalar, dövüşte davul ve bas katmanı açılır.

const RATE := 22050
const BPM := 128.0

var main
var rng := RandomNumberGenerator.new()
var streams := {}
var players: Array = []
var _next := 0
var cool := {}
var enabled := true
var calm: AudioStreamPlayer
var drive: AudioStreamPlayer
var _drive_target := -60.0


func setup(p_main) -> void:
	main = p_main
	rng.randomize()
	for n in ["Efekt", "Muzik"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, n)
			AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Muzik"), -7.0)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Efekt"
		add_child(p)
		players.append(p)
	streams = build_all()
	var loops := build_music()
	calm = AudioStreamPlayer.new()
	calm.bus = "Muzik"
	calm.stream = to_wav(loops.calm, true)
	add_child(calm)
	drive = AudioStreamPlayer.new()
	drive.bus = "Muzik"
	drive.stream = to_wav(loops.drive, true)
	drive.volume_db = -60.0
	add_child(drive)
	set_enabled(bool(main.save.get("sound", true)) and (not main.dev or main.args.has("sound")))
	calm.play()
	drive.play()


func _exit_tree() -> void:
	calm.stop()
	drive.stop()
	calm.stream = null
	drive.stream = null


func set_enabled(on: bool) -> void:
	enabled = on
	AudioServer.set_bus_mute(0, not on)


func music_mode(m: String) -> void:
	_drive_target = 0.0 if m == "combat" else -60.0


func _process(dt: float) -> void:
	for k in cool.keys():
		cool[k] = float(cool[k]) - dt
	if drive != null:
		drive.volume_db = move_toward(drive.volume_db, _drive_target, dt * (40.0 if _drive_target > drive.volume_db else 25.0))
		# iki katman aynı uzunlukta; kayarsa eşitle
		if absf(drive.get_playback_position() - calm.get_playback_position()) > 0.05:
			drive.seek(calm.get_playback_position())


func play(sound: String, volume_db: float = 0.0, pitch: float = 0.0) -> void:
	if not enabled or not streams.has(sound):
		return
	if float(cool.get(sound, 0.0)) > 0.0:
		return
	cool[sound] = 0.04
	var p: AudioStreamPlayer = players[_next]
	_next = (_next + 1) % players.size()
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch if pitch > 0.0 else rng.randf_range(0.95, 1.06)
	p.play()


func on_event(e: Dictionary) -> void:
	match e.type:
		"slash":
			play("slash_power" if e.power else "slash", -3.0)
		"hit":
			play("hit", -2.0, 1.25 if e.dead else 1.0)
		"kill":
			play("boss_die" if e.kind in ["cekirdek", "koc"] else "kill", -1.0, rng.randf_range(0.9, 1.15))
		"parry":
			play("parry")
		"parry_try":
			play("whiff", -12.0)
		"hurt":
			play("hurt")
		"dash":
			play("dash", -6.0)
		"shoot":
			play("shoot", -10.0)
		"spawn":
			if e.warn:
				play("spawn", -14.0)
		"block":
			play("block", -3.0)
		"guard_break":
			play("guard_break")
		"charge":
			play("charge", -6.0)
		"wave_start":
			play("wave", -4.0)
		"boss":
			play("boss", -2.0)
		"wave_clear":
			play("clear", -3.0)
		"gameover":
			play("over", -2.0)
		"heal":
			play("upgrade", -6.0)


# ------------------------------------------------------------------ üretim (saf)

static func to_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


## f0'dan f1'e kayan ton; wave: 0 sinüs, 1 kare benzeri (yumuşatılmış), 2 testere
static func tone(f0: float, f1: float, dur: float, vol: float, decay: float, wave: int = 0, attack: float = 0.003) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var att := maxf(attack * RATE, 1.0)
	for i in n:
		var t := float(i) / float(n)
		ph += TAU * lerpf(f0, f1, t) / RATE
		var s := sin(ph)
		if wave == 1:
			s = clampf(s * 3.0, -1.0, 1.0) * 0.7
		elif wave == 2:
			s = (fmod(ph / TAU, 1.0) * 2.0 - 1.0) * 0.6
		var env := minf(float(i) / att, 1.0) * exp(-decay * float(i) / RATE) * minf((1.0 - t) * 14.0, 1.0)
		out[i] = s * env * vol
	return out


static func noise(dur: float, vol: float, c0: float, c1: float, decay: float, seed_value: int) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var hp := 0.0
	for i in n:
		var t := float(i) / float(n)
		var c := lerpf(c0, c1, t)
		lp += (r.randf_range(-1.0, 1.0) - lp) * c
		hp = lp - hp * 0.0
		out[i] = hp * vol * exp(-decay * float(i) / RATE) * minf(float(i) / 30.0, 1.0) * minf((1.0 - t) * 12.0, 1.0)
	return out


static func mix(dst: PackedFloat32Array, src: PackedFloat32Array, at_s: float = 0.0, gain: float = 1.0) -> PackedFloat32Array:
	var off := int(at_s * RATE)
	if dst.size() < off + src.size():
		dst.resize(off + src.size())
	for i in src.size():
		dst[off + i] += src[i] * gain
	return dst


static func build_all() -> Dictionary:
	var s := {}
	s["slash"] = mix(noise(0.13, 0.5, 0.25, 0.7, 18.0, 1), tone(900.0, 260.0, 0.1, 0.18, 25.0, 2))
	s["slash_power"] = mix(mix(noise(0.22, 0.6, 0.2, 0.8, 10.0, 2), tone(600.0, 140.0, 0.2, 0.3, 12.0, 2)), tone(1200.0, 400.0, 0.12, 0.12, 20.0))
	s["hit"] = mix(tone(170.0, 55.0, 0.16, 0.7, 22.0), noise(0.06, 0.45, 0.5, 0.2, 40.0, 3))
	s["kill"] = mix(mix(tone(520.0, 780.0, 0.18, 0.28, 14.0, 1), tone(780.0, 1170.0, 0.22, 0.18, 12.0)), noise(0.12, 0.35, 0.6, 0.15, 25.0, 4))
	s["boss_die"] = mix(mix(tone(90.0, 30.0, 1.2, 0.7, 2.5), noise(1.0, 0.5, 0.4, 0.05, 3.0, 5)), tone(400.0, 1600.0, 0.8, 0.15, 3.0))
	s["parry"] = mix(mix(tone(1500.0, 1500.0, 0.45, 0.35, 7.0), tone(2250.0, 2240.0, 0.4, 0.2, 9.0)), tone(3010.0, 3000.0, 0.3, 0.1, 12.0))
	s["whiff"] = noise(0.08, 0.3, 0.6, 0.3, 30.0, 6)
	s["hurt"] = mix(tone(240.0, 70.0, 0.35, 0.55, 6.0, 1), noise(0.25, 0.35, 0.3, 0.05, 10.0, 7))
	s["dash"] = noise(0.2, 0.45, 0.05, 0.6, 8.0, 8)
	s["shoot"] = tone(820.0, 480.0, 0.09, 0.25, 25.0, 1)
	s["spawn"] = tone(180.0, 640.0, 0.5, 0.18, 3.0)
	s["block"] = mix(tone(640.0, 600.0, 0.15, 0.35, 25.0, 1), noise(0.07, 0.4, 0.8, 0.5, 40.0, 9))
	s["guard_break"] = mix(mix(tone(320.0, 90.0, 0.4, 0.5, 6.0, 1), noise(0.35, 0.55, 0.7, 0.1, 8.0, 10)), tone(1300.0, 500.0, 0.2, 0.15, 15.0))
	s["charge"] = tone(220.0, 520.0, 0.3, 0.25, 5.0, 2)
	var arp := PackedFloat32Array()
	var notes := [523.25, 659.25, 783.99, 1046.5]
	for i in notes.size():
		arp = mix(arp, tone(notes[i], notes[i], 0.3, 0.22, 8.0), float(i) * 0.06)
	s["wave"] = arp
	s["upgrade"] = arp
	var cl := PackedFloat32Array()
	for i in 3:
		cl = mix(cl, tone(440.0 * pow(1.25, i), 440.0 * pow(1.25, i), 0.4, 0.2, 6.0), float(i) * 0.09)
	s["clear"] = cl
	s["boss"] = mix(tone(55.0, 55.0, 1.4, 0.6, 1.5, 2), tone(82.5, 80.0, 1.4, 0.3, 1.8, 1))
	var ov := PackedFloat32Array()
	for i in 4:
		ov = mix(ov, tone(440.0 / pow(1.19, i), 430.0 / pow(1.19, i), 0.45, 0.25, 5.0, 1), float(i) * 0.14)
	s["over"] = ov
	s["ui"] = tone(1100.0, 900.0, 0.05, 0.18, 40.0)
	var out := {}
	for k in s:
		out[k] = to_wav(s[k])
	return out


## İki eş uzunlukta döngü: calm (ped + arpej), drive (davul + bas).
static func build_music() -> Dictionary:
	var beat := 60.0 / BPM
	var bars := 4
	var total := beat * 4.0 * float(bars)
	var n := int(total * RATE)
	var calm := PackedFloat32Array()
	calm.resize(n)
	var drive := PackedFloat32Array()
	drive.resize(n)
	# A minör: ölçü başına kök (A, F, C, G)
	var roots := [110.0, 87.31, 130.81, 98.0]
	var minor := [0, 3, 7, 10, 12, 15]
	for b in bars:
		var root: float = roots[b]
		var t0 := float(b) * beat * 4.0
		# ped: kök + beşli, yumuşak
		var pad := tone(root * 2.0, root * 2.0, beat * 4.0, 0.07, 0.4, 0, 0.4)
		calm = mix(calm, pad, t0)
		calm = mix(calm, tone(root * 3.0, root * 3.0, beat * 4.0, 0.04, 0.4, 0, 0.4), t0)
		# arpej: on altılıklar yerine sekizlikler
		for i in 8:
			var semi: int = minor[(i * 2 + b) % minor.size()]
			var f := root * 4.0 * pow(2.0, float(semi) / 12.0)
			calm = mix(calm, tone(f, f, beat * 0.45, 0.05, 9.0), t0 + float(i) * beat * 0.5)
		# davul: tekme her vuruşta, trampet 2 ve 4'te, zil arada
		for q in 4:
			var tq := t0 + float(q) * beat
			drive = mix(drive, tone(150.0, 42.0, 0.22, 0.55, 14.0), tq)
			if q % 2 == 1:
				drive = mix(drive, noise(0.16, 0.32, 0.55, 0.3, 16.0, b * 10 + q), tq)
			drive = mix(drive, noise(0.04, 0.12, 0.95, 0.9, 60.0, b * 100 + q), tq + beat * 0.5)
		# bas: sekizlik nabız
		for i in 8:
			var bf := root * (1.0 if i % 4 != 3 else 1.5)
			drive = mix(drive, tone(bf, bf, beat * 0.42, 0.22, 7.0, 2), t0 + float(i) * beat * 0.5)
	calm.resize(n)
	drive.resize(n)
	return {"calm": calm, "drive": drive}
