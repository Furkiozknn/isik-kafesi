# Işık Kafesi

*English:* free browser game, [play it here](https://furkiozknn.github.io/isik-kafesi/). The menu has a Türkçe/English button.

**Oyna / Play:** https://furkiozknn.github.io/isik-kafesi/ · [itch.io](https://furkiozknn.itch.io/isik-kafesi)

Kare bir arenada çizgi grafikli neon dövüş oyunu. Dalga dalga gelen düşmanlara vur, atıl, mermileri savuştur;
dalga aralarında güç seç. Godot 4.7 ile yapıldı; bütün görseller ve ses efektleri kodla üretilir.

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

Üç vuruşluk kombonun son vuruşu kalkanı kırar. Duvara ya da direğe çarptırdığın düşman ek hasar alır ve sersemler.

## Özellikler

- Altı düşman türü ve iki patron (Çekirdek ve Koç), dalga dalga artan zorluk
- Kafese çarpma: vurduğun düşmanı duvara yapıştır, ek hasar ver
- Dalgaya göre değişen kafes: mermiyi ve hücumu kesen ışık direkleri, mermiyi bir kez sektiren ayna duvarlar, sırayla
  yanan kızgın duvar; 10. dalgadan sonra ikisi birden gelebilir
- Dokuz güçlendirme, skor çarpanı, yerel rekor
- Rahat mod (daha fazla can, daha yavaş mermi, ayrı rekor)
- Günlük koşu: aynı gün herkes aynı başlangıçla oynar, günlük rekor ayrı tutulur
- Sıralı düello: iki kişi sırayla aynı başlangıçla oynar; kazanan ekranı ve rövanş
- Kodla üretilen ses efektleri ve dövüşte yükselen müzik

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

Prototip. Oyun kolu gerçek cihazla denenmedi; düello aynı anda değil sırayla oynanır. Ayrıntı:
[DURUM.md](DURUM.md).

## Sürüm

- `v0.9.0`: kısa ara sahneler: kafesin nasıl kurulduğu, ilk Çekirdek, ilk düşüş ve kafesten çıkış. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.
- `v0.8.1`: izleme kipinden dokunarak menüye dönülür.
- `v0.8.0`: atılma, darbe, kırılma, dalga ve patron için yeni fütüristik sesler. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.
- `v0.7.1`: tablette akıcılık: arena tek çizimde toplanıyor. Vur düğmesi basılı tutulunca art arda vurur. Yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.
- `v0.7.0`: oyun sonunda en iyi beş koşun (skor, dalga, tarih); Rahat ve Normal ayrı. İngilizcede güç adları da çevrildi.
- `v0.6.2`: tarayıcıda hiç çıkmayan ses düzeltildi; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- `v0.6.1`: itch.io tam ekran düğmesi sağ alttaki ses ve paylaş düğmelerini örtmüyor.
- `v0.6.0`: İngilizce arayüz (menüdeki düğme), genel ses seviyesi ve oyun sonunda skor paylaşma.
- `v0.5.0`: telefon ve tablette ekran tuşları (yön çubuğu, düğmeler, duraklatma).
- `v0.4.0`: kafese çarpma, dalgaya göre değişen üç kafes düzeni, yeni müzik.
- `v0.3.0`: ikinci patron Koç (10. dalga), ilk koşularda ipucu satırı, oyun sonunda "son darbe" dersi, küçük ekran düzeni.
- `v0.2.0`: yeni neon görünüm, günlük koşu ve iki kişilik sıralı düello.
- `v0.1.0`: ilk oynanabilir prototip ve tarayıcı (web) sürümü.

## Lisans

MIT. Bkz. [LICENSE](LICENSE). Müzik: "Sketchbook 2024-07-04", Abstraction (Tallbeard Studios), CC0;
bkz. [muzik/KAYNAK.txt](muzik/KAYNAK.txt).

Ses efektleri: Polar_34, [Futuristic Sound Effects](https://polar-34.itch.io/futuristic-sfx), CC0. Ayrıntı: `ses/KAYNAK.txt`.
