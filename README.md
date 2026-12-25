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

## Market

Menüdeki ve oyun sonundaki Market düğmesinden ya da B tuşundan açılır. Gerçek parayla satış yoktur.

- **Kıvılcım**: her öldürme 1, geçilen her dalga 2 kıvılcım verir; Rahat modda yarısı. Duraklatıp menüye dönünce toplanan kıvılcım kalır.
- **Prizma**: yenilen her patron 1, 5. dalgadan sonra kırılan rekor 1 prizma verir.
- **Parlaklık**: kazanılan toplam kıvılcımla yükselir; ürünler belli parlaklıkta açılır.
- Laboratuvar (Odak merceği, Soğutucu, Yedek hücre), cep ışıkları (Işık patlaması F, Yavaş an Q, Güç zarı R, Son kıvılcım; koşu başına birer tane, stok sınırlı), iki yeni güç kartı (Yankı, Diken), ışık ve kafes renkleri.
- Diken 10. dalgayı, Gümüş kafes 15. dalgayı görmüş olmayı ister.
- Donanım yalnız Oyna kipinde çalışır; günlük koşuda ve düelloda herkes eşittir. Düelloda ve izlemede kazanç yoktur.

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

- `v0.12.1`: dalga biterken bastığın tuş artık açılan güç kartını ya da "Yeniden" düğmesini kazayla seçmez. Dokuzdan çok can panele sığar. Güç adları İngilizcede her kademede doğru yazılır, dokunmatikte Savuştur düğmesinin altında kalmaz. Rahat zorluk açıkken Günlük koşuda doğru rekor görünür.
- `v0.12.0`: menüye dönünce de skor, dalga ve günlük rekor yazılır; tarayıcıda sayfa koşunun ortasında kapansa bile kazanılan kıvılcım ve skor kaybolmaz.
- `v0.11.1`: müzik dosyası küçüldü, oyun daha hızlı açılır; menüde dil, ses ve görüntü düğmeleri kutunun köşesini örtmez. Android uygulaması için geri tuşu ve yarıda kalan koşunun kazancı eklendi.
- `v0.11.0`: market ürünleri standart, nadir, altın ve efsane diye ayrıldı; her kademenin kendi rozeti ve çerçevesi var. Diken kartı 10., Gümüş kafes 15. dalgaya ulaşınca parasız açılır.
- `v0.10.0`: oyun içi market: kıvılcım ve prizmayla laboratuvar, cep ışıkları (patlama, yavaş an, güç zarı, son kıvılcım), iki yeni güç kartı, ışık ve kafes renkleri; parlaklık, stok ve dalga kilitleriyle. Günlük koşu ve düelloda donanım kapalı.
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
