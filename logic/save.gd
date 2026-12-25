extends RefCounted
## En yüksek skor ve ayar kaydı (user:// altında tek JSON). Bozuk ya da eksik dosyada varsayılan döner.

const DEFAULT := {"best": 0, "best_wave": 0, "runs": 0, "sound": true, "best_rahat": 0, "easy": false, "gunluk_tarih": "", "gunluk_best": 0, "liste": [], "liste_rahat": [],
	"kivilcim": 0, "toplam": 0, "prizma": 0, "market": {"al": {}, "tak": {}, "kapali": {}}}
const Market = preload("res://logic/market.gd")
const LISTE_BOY := 5


static func load_data(path: String) -> Dictionary:
	var out := DEFAULT.duplicate(true)
	if not FileAccess.file_exists(path):
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var j := JSON.new()
	var err := j.parse(f.get_as_text())
	f.close()
	if err != OK or typeof(j.data) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = j.data
	out.best = _tam(d.get("best"))
	out.best_wave = _tam(d.get("best_wave"))
	out.runs = _tam(d.get("runs"))
	out.sound = bool(d.get("sound", true))
	out.best_rahat = _tam(d.get("best_rahat"))
	out.easy = bool(d.get("easy", false))
	out.gunluk_tarih = str(d.get("gunluk_tarih", ""))
	out.gunluk_best = _tam(d.get("gunluk_best"))
	out.liste = _liste_oku(d.get("liste"))
	out.liste_rahat = _liste_oku(d.get("liste_rahat"))
	for a in ["kivilcim", "toplam", "prizma"]:
		var v = d.get(a, 0)
		out[a] = maxi(int(v), 0) if v is float or v is int else 0
	out.market = Market.kayit(d.get("market"))
	if not d.has("market"):
		Market.eski_kayit(out)
	yarim_ekle(out, d.get("yarim"))
	return out


## Oyun kapanınca yarıda kalan koşu: kazancı cüzdana, skoru rekora bir kez geçer. Bozuk değer atlanır.
static func yarim_ekle(d: Dictionary, y) -> void:
	if not y is Dictionary:
		return
	if _sayi(y.get("k")) and _sayi(y.get("p")):
		Market.kazan(d, {"k": maxi(int(y.k), 0), "p": maxi(int(y.p), 0)})
	if _sayi(y.get("s")) and _sayi(y.get("w")) and int(y.s) > 0:
		kosu(d, {"s": int(y.s), "w": maxi(int(y.w), 0), "e": y.get("e") is bool and y.e, "t": str(y.get("t", "")).left(5), "g": str(y.get("g", "")).left(10)})


static func _tam(v) -> int:
	return maxi(int(v), 0) if _sayi(v) else 0


static func _sayi(v) -> bool:
	return v is float or v is int


## Biten ya da bırakılan koşunun bütün rekorları. Döner: [yeni rekor mu, en iyi beşteki sırası, yeni günlük rekor mu].
static func kosu(d: Dictionary, k: Dictionary) -> Array:
	var gunluk: bool = k.g != "" and record_daily(d, k.g, k.s)
	var yeni := record(d, k.s, k.w, k.e)
	return [yeni, listeye(d, k.s, k.w, k.t, k.e), gunluk]


static func save_data(path: String, d: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	return true


## Kayıttan en iyi koşular: [skor, dalga, "GG.AA"]; bozuk satır atlanır.
static func _liste_oku(v) -> Array:
	var out := []
	if v is Array:
		for s in v:
			if s is Array and s.size() == 3 and (s[0] is float or s[0] is int) and (s[1] is float or s[1] is int):
				out.append([maxi(int(s[0]), 0), maxi(int(s[1]), 0), str(s[2]).left(5)])
	out.sort_custom(func(a, b): return a[0] > b[0])
	return out.slice(0, LISTE_BOY)


## Koşuyu en iyi beşe ekler; sırasını (0'dan) ya da listeye girmediyse -1 döner.
static func listeye(d: Dictionary, score: int, wave: int, gun: String, easy: bool = false) -> int:
	if score <= 0:
		return -1
	var key := "liste_rahat" if easy else "liste"
	var l: Array = d.get(key, [])
	var i := 0
	while i < l.size() and int(l[i][0]) >= score:
		i += 1
	if i >= LISTE_BOY:
		return -1
	l.insert(i, [score, wave, gun])
	d[key] = l.slice(0, LISTE_BOY)
	return i


## Koşu bittiğinde rekoru günceller; yeni rekorsa true.
static func record(d: Dictionary, score: int, wave: int, easy: bool = false) -> bool:
	d.runs = int(d.get("runs", 0)) + 1
	var key := "best_rahat" if easy else "best"
	var is_new := score > int(d.get(key, 0))
	if is_new:
		d[key] = score
	d.best_wave = maxi(int(d.get("best_wave", 0)), wave)
	return is_new


## Günlük koşu: tarih değişince günlük rekor sıfırlanır; yeni günlük rekorsa true.
static func record_daily(d: Dictionary, date: String, score: int) -> bool:
	if str(d.get("gunluk_tarih", "")) != date:
		d.gunluk_tarih = date
		d.gunluk_best = 0
	if score > int(d.get("gunluk_best", 0)):
		d.gunluk_best = score
		return true
	return false


## Tarihten tohum: aynı gün herkes aynı başlangıcı alır (sıfır olmaz).
static func daily_seed(date: String) -> int:
	return int(date.replace("-", "")) * 7919 + 13
