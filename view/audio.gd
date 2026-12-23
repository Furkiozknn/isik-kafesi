extends Node
## Ses: efektler açılışta kodla üretilir. Müzik hazır döngüdür (Abstraction, CC0; bkz. muzik/KAYNAK.txt),
## menüde kısık, dövüşte tam sesle çalar.

const RATE := 22050
const MUZIK := preload("res://muzik/kafes.ogg")

var main
var rng := RandomNumberGenerator.new()
var streams := {}
var players: Array = []
var _next := 0
var cool := {}
var enabled := true
var music: AudioStreamPlayer
var _music_target := -17.0       # her şey Master hattında: sonradan eklenen hatlar tarayıcıda ses vermiyor


func setup(p_main) -> void:
	main = p_main
	rng.randomize()
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	streams = build_all()
	# kayıtlar: Polar_34 (CC0), bkz. ses/KAYNAK.txt; kısa darbeler üretilen sesin üstüne biner
	streams["dash"] = preload("res://ses/atilma.ogg")
	streams["charge"] = preload("res://ses/dolum.ogg")
	streams["darbe"] = preload("res://ses/darbe.ogg")
	streams["kirilma"] = preload("res://ses/kirilma.ogg")
	streams["patron"] = preload("res://ses/patron.ogg")
	streams["dalga"] = preload("res://ses/dalga.ogg")
	music = AudioStreamPlayer.new()
	var dongu: AudioStreamOggVorbis = MUZIK
	dongu.loop = true
	music.stream = dongu
	music.volume_db = _music_target
	add_child(music)
	set_enabled(bool(main.save.get("sound", true)) and (not main.dev or main.args.has("sound")))
	music.play()


func _exit_tree() -> void:
	music.stop()
	music.stream = null


func set_enabled(on: bool) -> void:
	enabled = on
	AudioServer.set_bus_mute(0, not on)


func music_mode(m: String) -> void:
	_music_target = -7.0 if m == "combat" else -17.0


func _process(dt: float) -> void:
	for k in cool.keys():
		cool[k] = float(cool[k]) - dt
	if music != null:
		music.volume_db = move_toward(music.volume_db, _music_target, dt * 12.0)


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
			play("darbe", -5.0)
		"kill":
			play("boss_die" if e.kind in ["cekirdek", "koc"] else "kill", -1.0, rng.randf_range(0.9, 1.15))
		"parry":
			play("parry")
		"parry_try":
			play("whiff", -12.0)
		"hurt":
			play("hurt")
		"dash":
			play("dash", -9.0)
		"shoot":
			play("shoot", -10.0)
		"spawn":
			if e.warn:
				play("spawn", -14.0)
		"block":
			play("block", -3.0)
		"slam":
			play("slam_hot" if e.hot else "slam", -2.0)
		"hot_warn":
			play("hot", -8.0, 1.0)
		"guard_break":
			play("guard_break")
			play("kirilma", -3.0)
		"charge":
			play("charge", -6.0)
		"wave_start":
			play("wave", -4.0)
			play("dalga", -8.0)
		"boss":
			play("boss", -2.0)
			play("patron", -4.0, 0.7)
		"wave_clear":
			play("clear", -3.0)
		"gameover":
			play("over", -2.0)
		"heal":
			play("upgrade", -6.0)
		"patla":
			play("slam_hot", 0.0, 0.8)
			play("kirilma", -3.0, 0.8)
		"yavas":
			play("charge", -4.0, 0.6)
		"son":
			play("parry", 0.0, 0.7)
			play("upgrade", -3.0)
		"diken":
			play("guard_break", -6.0)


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
	s["slam"] = mix(tone(120.0, 45.0, 0.22, 0.7, 14.0), tone(980.0, 700.0, 0.16, 0.22, 20.0, 1))
	s["slam_hot"] = mix(mix(tone(120.0, 40.0, 0.35, 0.7, 9.0), noise(0.4, 0.5, 0.7, 0.2, 7.0, 11)), tone(1500.0, 300.0, 0.25, 0.2, 10.0, 2))
	s["hot"] = mix(tone(330.0, 330.0, 0.16, 0.3, 8.0, 1), tone(330.0, 330.0, 0.16, 0.3, 8.0, 1), 0.24)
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
