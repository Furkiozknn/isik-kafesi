extends RefCounted
## Işık Kafesi paleti: bütün renkler burada. Sanat yönü: "gece laboratuvarında lazer kafes".
## Kural: oyuncu ve dost ışık soğuk (camgöbeği-beyaz), tehlike sıcak (magenta-turuncu-pembe),
## altın yalnız önemli şeye (çarpan, patron, rekor). Zemin koyu mor-lacivert, kafes elektrik moru.

# ---- zemin ve kafes
const ZEMIN := Color("#07061a")          # pencere zemini (kafes dışı)
const ARENA_MERKEZ := Color("#110d2c")   # kafes içi, ortası
const ARENA_KENAR := Color("#0a0820")    # kafes içi, kenarlar
const IZGARA := Color(0.30, 0.22, 0.68, 0.12)
const TARAMA := Color(0.55, 0.45, 1.0, 0.02)    # yavaş akan tarama çizgisi
const KAFES := Color("#7b5cff")          # kafes kenarı (elektrik moru)

# ---- dost (soğuk aile)
const OYUNCU := Color("#3ff3ff")
const AYNA := Color("#7fd8ff")           # ayna duvar
const OYUNCU_CEKIRDEK := Color("#eaffff")
const DOST_MERMI := Color("#9ffcff")
const SAVUSTURMA := Color("#dcffff")
const KESIK := Color("#8ff8ff")
const KESIK_GUCLU := Color("#ffe58a")    # üçüncü vuruş (altına yakın)

# ---- tehlike (sıcak aile)
const DUSMAN := {
	"avci": Color("#ff3d6e"),
	"kirinti": Color("#ff86ad"),
	"mizrak": Color("#ff9b2f"),
	"nisanci": Color("#e05cff"),
	"bolunen": Color("#b8ff3a"),
	"kalkan": Color("#ff6a4d"),
	"cekirdek": Color("#ffd84a"),
	"koc": Color("#ff8a5c"),
}
const KALKAN_YAYI := Color("#f1e6ff")
const DUSMAN_MERMI := Color("#ff4fd8")
const KIZGIN := Color("#ff7a3c")         # kızgın duvar şimşeği
const HASAR := Color("#ff3b4e")

# ---- vurgu ve arayüz
const ALTIN := Color("#ffd84a")          # tek vurgu rengi
const YAZI := Color("#eef0ff")
const YAZI_SOLUK := Color("#a49ce0")     # 8.0:1 zeminde
const PANEL := Color(0.055, 0.043, 0.15, 0.94)
const PANEL_KENAR := Color(0.48, 0.36, 1.0, 0.85)
const DUGME := Color("#120d33")
const DUGME_UST := Color("#1d1550")
const GOLGE := Color(0.0, 0.0, 0.03, 1.0)


static func dusman(kind: String) -> Color:
	return DUSMAN.get(kind, Color.WHITE)
