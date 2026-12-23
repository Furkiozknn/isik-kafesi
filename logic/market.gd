extends RefCounted
## Market kuralları: düğümsüz, yalnız kayıt sözlüğüyle çalışır. Gerçek para yoktur.
## Kıvılcım (k) ve prizma (p) koşudan kazanılır; seviye ("Parlaklık") kazanılan toplam kıvılcımdan hesaplanır.
## tur: "kademe" fiyat dizisi kadar yükselir · "stok" en çok `max` taşınır, kullanınca azalır · "tek" bir kez alınır.
## Donanım, cep ışıkları ve yeni kartlar yalnız tek kişilik koşuda çalışır (ek()); renkler her kipte görünür.
## kd (kademe rozeti): yoksa standart · "n" nadir · "a" altın · "e" efsane; efsane parayla alınmaz, `dalga` ile açılır.

const KADEME := {"s": "Standart", "n": "Nadir", "a": "Altın", "e": "Efsane"}
const ADIM := 40                     # n. seviye için toplam ADIM*n*(n-1)/2 kıvılcım gerekir
const GRUPLAR := [
	{"id": "lab", "ad": "Laboratuvar", "not": "Kalıcıdır, yalnız Oyna kipinde çalışır. Günlük koşuda ve düelloda herkes eşittir."},
	{"id": "cep", "ad": "Cep ışıkları", "not": "Koşu başına her birinden en çok bir tane, yalnız Oyna kipinde."},
	{"id": "kart", "ad": "Yeni güç kartları", "not": "Oyna kipinde dalga aralarında çıkan kartların arasına katılır."},
	{"id": "isik", "ad": "Işığının rengi", "not": ""},
	{"id": "kafes", "ad": "Kafesin rengi", "not": ""},
]
const URUNLER := [
	{"id": "menzil", "grup": "lab", "kd": "n", "tur": "kademe", "ad": "Odak merceği", "acik": "Her kademe kesiği %6 uzağa eriştirir.", "fiyat": [{"k": 60}, {"k": 120}, {"k": 200}], "sv": [1, 3, 6]},
	{"id": "sogut", "grup": "lab", "kd": "n", "tur": "kademe", "ad": "Soğutucu", "acik": "Her kademe atılma beklemesini %7 kısaltır.", "fiyat": [{"k": 60}, {"k": 130}, {"k": 220}], "sv": [2, 4, 7]},
	{"id": "hucre", "grup": "lab", "kd": "n", "tur": "kademe", "ad": "Yedek hücre", "acik": "Her kademe koşuya bir fazla canla başlatır.", "fiyat": [{"k": 150}, {"k": 240, "p": 1}], "sv": [3, 6]},
	{"id": "patla", "grup": "cep", "tur": "stok", "ad": "Işık patlaması", "acik": "F ya da Patla düğmesi: yakındaki mermileri siler, düşmanları 2 hasarla savurur.", "fiyat": [{"k": 40}], "sv": [2], "max": 3},
	{"id": "yavas", "grup": "cep", "tur": "stok", "ad": "Yavaş an", "acik": "Q ya da Yavaş düğmesi: düşmanlar ve mermileri 4 saniye ağırlaşır.", "fiyat": [{"k": 60}], "sv": [3], "max": 3},
	{"id": "zar", "grup": "cep", "tur": "stok", "ad": "Güç zarı", "acik": "Güç seçerken üç kartı bir kez yeniden çeker.", "fiyat": [{"k": 50}], "sv": [4], "max": 3},
	{"id": "son", "grup": "cep", "kd": "n", "tur": "stok", "ad": "Son kıvılcım", "acik": "Son canın gidince 2 canla yeniden yanarsın.", "fiyat": [{"p": 2}], "sv": [5], "max": 2},
	{"id": "yanki", "grup": "kart", "kd": "n", "tur": "tek", "ad": "Yankı", "acik": "Savuşturma, çevrendeki düşmanlara da 1 hasar verir.", "fiyat": [{"k": 120, "p": 1}], "sv": [3]},
	{"id": "diken", "grup": "kart", "kd": "e", "tur": "tek", "ad": "Diken", "acik": "Can yitirince yakındaki düşmanları 2 hasarla savurur.", "fiyat": [{}], "sv": [1], "dalga": 10},
	{"id": "zumrut", "grup": "isik", "tur": "tek", "yer": "isik", "renk": "#20f050", "ad": "Zümrüt ışık", "acik": "Eski bir göstergenin yeşili.", "fiyat": [{"k": 70}], "sv": [1]},
	{"id": "kobalt", "grup": "isik", "kd": "n", "tur": "tek", "yer": "isik", "renk": "#3f6dff", "ad": "Kobalt ışık", "acik": "Derin ve sakin bir mavi.", "fiyat": [{"k": 140}], "sv": [3]},
	{"id": "ay", "grup": "isik", "kd": "a", "tur": "tek", "yer": "isik", "renk": "#e3e9ff", "ad": "Ay ışığı", "acik": "Laboratuvarın tek penceresinden düştü.", "fiyat": [{"k": 120, "p": 2}], "sv": [5]},
	{"id": "buz", "grup": "kafes", "tur": "tek", "yer": "kafes", "renk": "#2f86ff", "ad": "Buz kafes", "acik": "Kenarlar ve direkler buz mavisi olur.", "fiyat": [{"k": 80}], "sv": [2]},
	{"id": "yosun", "grup": "kafes", "kd": "a", "tur": "tek", "yer": "kafes", "renk": "#20b858", "ad": "Yosun kafes", "acik": "Kenarlar ve direkler yosun yeşili olur.", "fiyat": [{"k": 160}], "sv": [4]},
	{"id": "gumus", "grup": "kafes", "kd": "e", "tur": "tek", "yer": "kafes", "renk": "#c3cbe8", "ad": "Gümüş kafes", "acik": "15. dalgayı görenlerin kafesi.", "fiyat": [{}], "sv": [1], "dalga": 15},
]


static func bul(id: String) -> Dictionary:
	for u: Dictionary in URUNLER:
		if u.id == id:
			return u
	return {}


## Kayıttaki market bölümünü tamamlar; bozuk ya da eski kayıt oyunu durdurmaz.
static func kayit(v) -> Dictionary:
	var out := {"al": {}, "tak": {}, "kapali": {}}
	if v is Dictionary:
		for u: Dictionary in URUNLER:
			var al = v.get("al")
			var n = al.get(u.id, 0) if al is Dictionary else 0
			if (n is float or n is int) and int(n) > 0:
				out.al[u.id] = mini(int(n), tavan(u))
			var kp = v.get("kapali")
			if kp is Dictionary and kp.has(u.id):
				out.kapali[u.id] = 1
		var tk = v.get("tak")
		if tk is Dictionary:
			for yer in tk:
				var t := bul(str(tk[yer]))
				if not t.is_empty() and str(t.get("yer", "")) == str(yer) and out.al.has(t.id):
					out.tak[str(yer)] = t.id
	return out


static func tavan(u: Dictionary) -> int:
	return int(u.get("max", u.fiyat.size()))


static func esik(n: int) -> int:
	return ADIM * n * (n - 1) / 2


static func seviye(d: Dictionary) -> int:
	var n := 1
	while int(d.get("toplam", 0)) >= esik(n + 1):
		n += 1
	return n


static func sahip(d: Dictionary, id: String) -> int:
	return int(d.market.al.get(id, 0))


## Ürünün o anki hali: n, max, dolu, fiyat, gerek (seviye), kilit, kosul (ulaşılacak dalga ya da 0), eksik, alinir.
static func durum(d: Dictionary, id: String) -> Dictionary:
	var u := bul(id)
	var n := sahip(d, id)
	var i := mini(n, u.fiyat.size() - 1)
	var fiyat: Dictionary = u.fiyat[i]
	var gerek := int(u.sv[mini(n, u.sv.size() - 1)])
	var dolu := n >= tavan(u)
	var kosul := int(u.get("dalga", 0))
	if dolu or int(d.get("best_wave", 0)) >= kosul:
		kosul = 0
	var eksik := {}
	var c := {"k": int(d.get("kivilcim", 0)), "p": int(d.get("prizma", 0))}
	for p in fiyat:
		if c[p] < int(fiyat[p]):
			eksik[p] = int(fiyat[p]) - c[p]
	var kilit := not dolu and seviye(d) < gerek
	return {"n": n, "max": tavan(u), "dolu": dolu, "fiyat": fiyat, "gerek": gerek, "kilit": kilit, "kosul": kosul, "eksik": eksik,
		"alinir": not dolu and not kilit and kosul == 0 and eksik.is_empty()}


static func al(d: Dictionary, id: String) -> bool:
	var u := bul(id)
	if u.is_empty():
		return false
	var s := durum(d, id)
	if not s.alinir:
		return false
	d.kivilcim = int(d.kivilcim) - int(s.fiyat.get("k", 0))
	d.prizma = int(d.prizma) - int(s.fiyat.get("p", 0))
	d.market.al[id] = s.n + 1
	if u.has("yer"):
		d.market.tak[u.yer] = id
	return true


## Rengi takar; takılıysa çıkarır.
static func tak(d: Dictionary, id: String) -> bool:
	var u := bul(id)
	if not u.has("yer") or sahip(d, id) == 0:
		return false
	if d.market.tak.get(u.yer, "") == id:
		d.market.tak.erase(u.yer)
	else:
		d.market.tak[u.yer] = id
	return true


## Stoktaki ürünü sıradaki koşuya alır ya da evde bırakır.
static func ac_kapa(d: Dictionary, id: String) -> void:
	if d.market.kapali.has(id):
		d.market.kapali.erase(id)
	else:
		d.market.kapali[id] = 1


static func kullan(d: Dictionary, id: String) -> void:
	d.market.al[id] = maxi(sahip(d, id) - 1, 0)


static func renk(d: Dictionary, yer: String, yoksa: Color) -> Color:
	var id := str(d.market.tak.get(yer, ""))
	return Color(str(bul(id).renk)) if id != "" and sahip(d, id) > 0 else yoksa


## Tek kişilik koşuya giden donanım (Sim.create'in üçüncü değeri).
static func ek(d: Dictionary) -> Dictionary:
	var cep := {}
	for id in ["patla", "yavas", "zar", "son"]:
		if sahip(d, id) > 0 and not d.market.kapali.has(id):
			cep[id] = 1
	var kartlar := []
	for id in ["yanki", "diken"]:
		if sahip(d, id) > 0:
			kartlar.append(id)
	return {"menzil": sahip(d, "menzil"), "sogut": sahip(d, "sogut"), "hucre": sahip(d, "hucre"), "cep": cep, "kartlar": kartlar}


## Koşunun kazancı: öldürme başına 1, geçilen dalga başına 2 kıvılcım (Rahat modda yarısı); patron başına 1 prizma,
## 5. dalgadan sonra kırılan rekora 1 prizma.
static func odul(sim, rekor: bool) -> Dictionary:
	var k: int = sim.kills + 2 * (sim.wave - 1)
	if sim.easy:
		k = int(ceil(k * 0.5))
	var p := int(sim.stats.olum.get("cekirdek", 0)) + int(sim.stats.olum.get("koc", 0))
	if rekor and sim.wave >= 5:
		p += 1
	return {"k": k, "p": p}


static func kazan(d: Dictionary, o: Dictionary) -> void:
	d.kivilcim = int(d.get("kivilcim", 0)) + int(o.k)
	d.toplam = int(d.get("toplam", 0)) + int(o.k)
	d.prizma = int(d.get("prizma", 0)) + int(o.p)


## Market'ten önceki kayıt: oynanan koşulara ve görülen dalgaya göre bir kez başlangıç birikimi.
static func eski_kayit(d: Dictionary) -> void:
	kazan(d, {"k": mini(int(d.get("runs", 0)) * 25, 400), "p": mini(int(d.get("best_wave", 0)) / 5, 5)})
