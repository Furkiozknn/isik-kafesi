extends RefCounted
## Işık Kafesi oyun verisi: oyuncu, düşman, dalga ve güçlendirme sabitleri. Yalnız veri.

const HALF := 320.0                  # arena yarı boyu (kare, 640x640)
const STEP := 1.0 / 60.0             # simülasyon adımı

# ---- oyuncu
const P_RADIUS := 11.0
const P_SPEED := 265.0
const P_ACCEL := 2900.0
const P_FRICTION := 14.0
const P_HP := 5
const P_HURT_INVULN := 1.0
const DASH_SPEED := 860.0
const DASH_TIME := 0.13
const DASH_INVULN := 0.2
const DASH_COOLDOWN := 0.55
const SLASH_WINDUP := 0.03
const SLASH_ACTIVE := 0.07
const SLASH_RECOVER := 0.11
const SLASH_RANGE := 64.0
const SLASH_ARC := 110.0             # derece
const SLASH_KNOCK := 300.0
const COMBO_WINDOW := 0.45
const PARRY_WINDOW := 0.16
const PARRY_COOLDOWN := 0.7
const PARRY_RADIUS := 58.0
const STUN_TIME := 1.3

# ---- skor
const MULT_STEP := 0.1
const MULT_MAX := 8.0
const MULT_HOLD := 3.0               # bu kadar saniye öldürmezsen çarpan erimeye başlar
const MULT_DECAY := 0.6              # saniyede

# ---- düşmanlar
## r yarıçap, hp can, speed hız, cost dalga bütçesi, score puan, from bu dalgadan itibaren çıkar.
## Renkler görünüm tarafında: view/palet.gd
const ENEMIES := {
	"avci": {"name": "Avcı", "r": 11.0, "hp": 1, "speed": 125.0, "cost": 1, "score": 10, "from": 1},
	"mizrak": {"name": "Mızrak", "r": 13.0, "hp": 2, "speed": 95.0, "cost": 2, "score": 25, "from": 2},
	"nisanci": {"name": "Nişancı", "r": 12.0, "hp": 2, "speed": 105.0, "cost": 2, "score": 25, "from": 4},
	"bolunen": {"name": "Bölünen", "r": 17.0, "hp": 3, "speed": 70.0, "cost": 3, "score": 30, "from": 3},
	"kirinti": {"name": "Kırıntı", "r": 7.0, "hp": 1, "speed": 190.0, "cost": 0, "score": 5, "from": 99},
	"kalkan": {"name": "Kalkan", "r": 15.0, "hp": 3, "speed": 88.0, "cost": 3, "score": 40, "from": 6},
	"cekirdek": {"name": "Çekirdek", "r": 38.0, "hp": 40, "speed": 60.0, "cost": 0, "score": 500, "from": 99},
	"koc": {"name": "Koç", "r": 30.0, "hp": 40, "speed": 75.0, "cost": 0, "score": 500, "from": 99},
}
## Patronlar sırayla gelir: 5. dalga Çekirdek, 10. Koç, 15. Çekirdek...
const BOSSES := ["cekirdek", "koc"]
const SPAWN_TIME := 0.8              # doğuş uyarısı
const SPAWN_SAFE := 170.0            # oyuncuya bu kadar yakında doğmaz
const BULLET_SPEED := 235.0
const BULLET_R := 5.0
const BOSS_EVERY := 5

# ---- kafes: çarpma ve kafes desenleri (3. dalgadan sonra her dalganın deseni var)
const SLAM_SPEED := 130.0            # vurulan düşman duvara bundan hızlı girerse çarpma sayılır
const SLAM_WINDOW := 0.4             # vuruştan sonra çarpmanın sayıldığı süre
const SLAM_STUN := 0.7
const PILLAR_R := 24.0
const HOT_DEPTH := 12.0              # kızgın duvarın yakan kalınlığı
const HOT_WARN := 1.5
const HOT_TIME := 4.5
const HOT_DAMAGE := 3                # kızgın duvara çarpan düşmanın hasarı
const CAGES := {
	"direk": {"name": "IŞIK DİREKLERİ", "desc": "Direkler mermiyi ve hücumu keser, atılınca içinden geçersin"},
	"ayna": {"name": "AYNA DUVARLAR", "desc": "Mermiler duvardan bir kez seker"},
	"kizgin": {"name": "KIZGIN DUVAR", "desc": "Kırmızı kenara değme, düşmanı oraya vur"},
}
const CAGE_ORDER := ["direk", "ayna", "kizgin"]

# ---- güçlendirmeler: max = kaç kez alınabilir
const UPGRADES := {
	"keskin": {"name": "Keskin Kenar", "desc": "Kesik hasarı +1", "max": 2},
	"genis": {"name": "Geniş Yay", "desc": "Kesik yayı +20 derece, menzil +8", "max": 2},
	"cevik": {"name": "Çevik", "desc": "Atılma bekleme süresi -%25", "max": 2},
	"can": {"name": "Sağlam Çekirdek", "desc": "En yüksek can +1, canı doldurur", "max": 3},
	"yansit": {"name": "Ayna", "desc": "Savuşturma penceresi uzar, yansıyan mermi delip geçer", "max": 2},
	"dalga": {"name": "Işık Dalgası", "desc": "Üçüncü kesik ileri bir dalga fırlatır", "max": 2},
	"hiz": {"name": "Hafif Adım", "desc": "Hareket hızı +%12", "max": 2},
	"iz": {"name": "Yakıcı İz", "desc": "Atılma, içinden geçtiği düşmanlara vurur", "max": 1},
	"sifa": {"name": "Toplayıcı", "desc": "Her 3 dalgada 1 can", "max": 1},
	"yanki": {"name": "Yankı", "desc": "Savuşturma çevreye 1 hasar verir", "max": 1},
	"diken": {"name": "Diken", "desc": "Can yitirince yakındakileri 2 hasarla savurur", "max": 1},
}
## Bütün güçler dolunca (ya da havuz 3'ten azsa) çıkan tekrarlanabilir kartlar.
const REPEATABLE := {
	"onar": {"name": "Onarım", "desc": "1 can doldurur", "max": 999},
	"odul": {"name": "Işık Payı", "desc": "Anında 150 x dalga puan", "max": 999},
}
const EASY_HP := 3                    # Rahat modda ek can
const EASY_SCORE := 0.5               # Rahat modda puan çarpanı
const UPGRADE_ORDER := ["keskin", "genis", "cevik", "can", "yansit", "dalga", "hiz", "iz", "sifa"]
const EK_KARTLAR := ["yanki", "diken"]        # yalnız marketten alınınca havuza girer

# ---- market donanımı (yalnız tek kişilik koşu)
const EK_MENZIL := 4.0                # kademe başına kesik menzili
const EK_SOGUT := 0.07                # kademe başına atılma beklemesi kısalması
const PATLA_R := 190.0
const PATLA_HASAR := 2
const YAVAS_SURE := 4.0
const YAVAS_ORAN := 0.35
const SON_CAN := 2
const KART_R := 120.0                 # Yankı ve Diken menzili
