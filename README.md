# Işık Kafesi

**Oyna / Play:** https://furkiozknn.github.io/isik-kafesi/ · [itch.io](https://furkiozknn.itch.io/isik-kafesi)

Kare bir arenada çizgi grafikli neon dövüş oyunu. Dalga dalga gelen düşmanlara vur, atıl, mermileri savuştur;
dalga aralarında güç seç. Godot 4.7 ile yapıldı; bütün görseller ve sesler kodla üretilir.

A neon vector arena brawler made with Godot 4.7: strike, dash and parry through waves of enemies and pick a
power-up between waves.

![Işık Kafesi](yayin-gorsel/ekran-2.png)

## Kontroller

| Eylem | Klavye ve fare | Oyun kolu |
|---|---|---|
| Hareket | WASD ya da ok tuşları | Sol çubuk |
| Nişan | Fare | Sağ çubuk |
| Vur | Sol tık, J | X |
| Atıl | Boşluk, Shift | A |
| Savuştur | Sağ tık, K | B |
| Duraklat | Esc, P | Start |

Üç vuruşluk kombonun son vuruşu kalkanı kırar.

## Özellikler

- Altı düşman türü ve bir patron, dalga dalga artan zorluk
- Dokuz güçlendirme, skor çarpanı, yerel rekor
- Rahat mod (daha fazla can, daha yavaş mermi, ayrı rekor)
- Kodla üretilen ses ve iki katmanlı ritimli müzik

## Çalıştırma

Godot 4.7 ile projeyi aç ya da:

```
godot --path .
```

Testler:

```
godot --headless --path . --script res://tests/run_tests.gd
```

## Bilinen eksikler

Prototip. Oyun kolu gerçek cihazla denenmedi; iki kişilik düello ve ikinci arena yok. Ayrıntı:
[DURUM.md](DURUM.md), [DEGERLENDIRME.md](DEGERLENDIRME.md).

## Sürüm

- `v0.1.0`: ilk oynanabilir prototip ve tarayıcı (web) sürümü.

## Lisans

MIT. Bkz. [LICENSE](LICENSE).
