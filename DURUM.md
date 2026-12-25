# Işık Kafesi — durum

Godot 4.7.2, 2D, Compatibility. Kare arenada çizgi grafikli dövüş. Görseller ve ses efektleri kodla üretiliyor; müzik CC0 dosya (`muzik/`).

## Yapılanlar (aşama 1–4)
- Mantık (`logic/`): sim (hareket, atılma, 3'lü kombo, savuşturma, 6 düşman + patron, dalga/bütçe, skor çarpanı, 9 güçlendirme), bot, rekor kaydı. Görünümden bağımsız.
- Görünüm (`view/`): neon çizim (toplamalı parlama, iz, uyarı çizgileri), efektler (kıvılcım, halka, parçalanma, puan yazısı), arayüz (menü, duraklatma, güç seçimi, bitiş), prosedürel ses ve 2 katmanlı ritimli müzik.
- Kontroller: klavye+fare ve oyun kolu (InputMap kodda tanımlı). Vuruş duraksaması ve sarsıntı var. Ekran geçişlerinde solma var.
- Ara sahneler (0.9.0): `view/ara_sahne.gd` (bant, yazı, geçme; bütün Godot oyunlarında aynı dosya) ve `view/sahneler.gd`. Giriş ilk "Oyna"da, ilk Çekirdek ve ilk yenilgi birer kez, 5. dalgadan sonraki her rekorda kısa kapanış. Yalnız tek kişilik koşuda; benzetim sahne sürerken ilerlemez. Girişin üçüncü karesini `Bot` oynar.
- Kendi kendine oynayan deneme modu: 30 dk oyun süresi, 4 yeniden başlama. Takılma yok, bellek 36.3–36.5 MB.

## Ölçümler
- Testler: `--headless --script res://tests/run_tests.gd` → 116 geçti, 0 kaldı.
- FPS (1280×720, deneme modu, vsync kapalı, 40 sn): ortalama 544, p99 2.8 ms, en kötü kare 144 ms (ilk kare).
- Zorluk (`tools/olcum.gd`): iyi bot ölüm dalgası 29–49, orta bot 17–20, zayıf bot 4–14.
- 960×540 pencere: çakışma yok (ekran görüntüsüyle bakıldı).

## Bilinen
- Çıkışta "4 ObjectDB leaked" uyarısı çıkıyor (müzik akışları). Zararsız.
- Oyun kolu gerçek cihazla denenmedi.

## Değerlendirme (2026-12-18, tamam)
- Genel puan 5.5/10.
- Düzeltmeler: Rahat mod, tekrar kartları, hasar sonrası mermi sönmesi, çarpan tavanı 8, ilk patron yumuşatıldı.
- Acemi profil artık ilk patronu 3 koşunun 3'ünde geçiyor. Ölüm dalgası 5 → 6, rahat modda 7.7.
- Bilinen: sıradan ve keşifçi profillerin koşusu kısaldı (23 → 16, 28 → 15 dalga).
- Yayın görselleri: `yayin-gorsel/` (kapak, ekran-1..4, ikon, afiş).
- 2b harcama senaryosu (`tools/harcama.gd`): oyunda yenilik ilk dakikalarda tükeniyor. Buna karşı patron desenleri sıraya göre değişiyor (halka, sarmal, ikisi); bedava oyuncunun en uzun yeniliksiz süresi 2.6 → 1.9 dk.
- Aşama 5: iki kişilik sıralı düello 2026-12-18 yapıldı; ikinci arena yapılmadı.

## Rekabet incelemesi ve görsel yenileme (2026-12-18)
- **Sanat yönü:** gece laboratuvarında lazer kafes; dost soğuk, tehlike sıcak renkte.
- **Palet:** tek yerde, `view/palet.gd`. `data.gd` artık renk taşımıyor.
- **Yeni modlar:**
  - Günlük koşu: tarih tohumu, her zaman Normal, ayrı günlük rekor.
  - Düello: 2 kişi sırayla, aynı tohum ve aynı zorluk, kazanan ekranı ve rövanş.
- **Testler:** 121 geçti, 0 kaldı.
- **FPS:** eski ve yeni görünüm aynı pencerede 246–312 FPS, fark en çok %5. Makine başka oturumlarla paylaşıldığından mutlak değerler oynuyor.
- **Geliştirici kancaları:**
  - `--tohum=N`;
  - betik komutları `play gunluk`, `duel`, `next`;
  - `tools/sahneler.sh <önek>` (önce/sonra sahneleri) ve `tools/yayin_cek.sh` (yayın ham ekranları).
- **Önerilen sürüm:** v0.2.0. README notu (tek satır): "v0.2.0: yeni neon görünüm, günlük koşu ve iki kişilik sıralı düello."
- **Yayındakiler (v0.1.0) eski görünümde.** Yeni web dışa aktarımı ve yayın üst oturumda.
- **Test edilmeyen:** yayındaki sürümün gerçek girdiyle oynanması (Chrome uzantısı bağlı değildi) ve yeni modların insan eliyle denenmesi.

## Rekabet eksikleri ve küçük ekran (2026-12-19)
- **İkinci patron, Koç.** Rekabet incelemesinde en sık şikâyet "hep aynı patron"du; Koç bu yüzden eklendi.
  - Patronlar sırayla gelir: 5. dalgada Çekirdek, 10. dalgada Koç, 15. dalgada yine Çekirdek. Çekirdek'in desen sırası (halka, sarmal, ikisi) korundu.
  - Koç uzun bir nişan çizgisi gösterir; son 0,3 sn yön kilitlenir. Sonra duvara kadar hücum eder.
  - Duvara çarpınca geriye 7 mermilik yelpaze saçar (öfkeliyken 9) ve 1,7 sn yorulur; vurma fırsatı budur.
  - Her 9 sn bir avcı çağırır, öfkeliyken mızrak çağırır. Savuşturma hücumu keser.
  - Bot Koç'un hücum çizgisinden kaçıyor.
  - 8 profil, 3 koşu, ölüm dalgası (önce → sonra): sıradan 16,0 → 15,3; acemi 6,0 → 6,0; hırslı 63 → 68; yayıncı 47,3 → 47,7. Koç'un payı hırslıda 8, yayıncıda 13 hasar. Dengeyi bozmadı.
- **Acemi için öğretim** (DEGERLENDIRME'de "öğretici ipucu yok" eksiği):
  - İlk 3 koşuda alt satırda sırayla 4 ipucu çıkar: vur ve kombo, atılma, savuşturma, çarpan.
  - Oyun sonu panelinde son darbenin kaynağına göre tek satırlık ders var ("Son darbe: Nişancı mermisi. Savuştur..."). Her düşman türünün ve mermilerin dersi var; bunu `tools/glif.gd` denetliyor.
- **Küçük ekran:**
  - 1280×720'nin altındaki pencerelerde küçük yazılar büyür: ekranda en az ~11 piksel, en çok 1,6 kat.
  - Yan paneldeki çubuklar ve can elmasları büyüyen yazının altına kayar.
  - 640×360'ta menü açıkken yan paneller gizlenir (menü onların üstüne taşıyordu). Menü aralıkları daralır.
  - `tools/kucuk.sh` 960×540 ve 640×360'ta menü, ipucu, oyun, güç seçimi, duraklatma, oyun sonu ve düello ekranlarını çeker.
- **Yazı tipi:** web'deki tek yazı tipi Open Sans SemiBold. Arayüz metinlerindeki bütün karakterler onda var (`tools/glif.gd`: eksik 0). Ok ya da simge karakteri yoktu. Güç düzeyi noktaları "+", boş satır "—" yerine "-", derece ve çarpı işaretleri yazıya çevrildi.
- **Testler:** 127 geçti, 0 kaldı (yeni: `test_koc`). Bütün betikler derleniyor.
- **Önerilen sürüm:** v0.3.0. README notu: "v0.3.0: ikinci patron Koç, ilk koşu ipuçları, ölüm nedeni dersi, küçük ekran düzeni."
- **Test edilmeyen:** web dışa aktarımı (görüntüler masaüstü penceresinden) ve insan eliyle oynama.

## Kafes güncellemesi, v0.4.0 (2026-12-22)
- **Kafese çarpma:** oyuncunun savurduğu düşman duvara ya da direğe çarparsa +1 hasar alır ve sersemler; kızgın duvarda 3.
- **Kafes düzenleri** (`data.gd` CAGES, `sim.gd` `cage_for`): 3. dalgada ışık direkleri, 4. dalgada ayna duvarlar, 6. dalgada
  kızgın duvar, sonra sırayla; 10. dalgadan sonra ikisi birden. 1-2. dalgalar ve 20'den önceki patronlar sade.
- **Müzik:** kodla üretilen müzik kalktı, `muzik/kafes.ogg` geldi (döngü kodda açılıyor). Menüde kısık.
- Dalga başlığı oyuncunun üstünden arenanın üst kısmına taşındı; menü yardımı kısaldı.
- **Testler:** 142 geçti, 0 kaldı (yeni: `test_carpma`, `test_kafes`). `tools/glif.gd`: eksik 0.
- **Denge** (4 koşu, ölüm dalgası eski → yeni): sıradan 16,5 → 18,5; acemi 5,75 → 5,75; ücretsiz 14,5 → 14,75.
  Hırslı, hikâye, keşifçi ve çok harcayan profiller yeni sürümde ölçülmedi.
- **Web** (960×540, gerçek tuş): hata 0, müzik çalıyor ve döngüye giriyor. FPS yüklü makinede yeni 35-42, eski 36-46.
- **Test edilmeyen:** insan eliyle uzun oynama, kulakla dinleme.

## Yedek
- `_yedek/vektor-arena_20261218-080229_asama1-4.zip`
- `_yedek/vektor-arena_20261218-081015_degerlendirme-oncesi.zip`
- `_yedek/vektor-arena_20261218-112324_degerlendirme-sonrasi.zip`
- `_yedek/vektor-arena_20261218-175339_gorsel-oncesi.zip`
- `_yedek/vektor-arena_20261218-184212_rekabet-sonrasi.zip` (son)

## Dokunmatik (v0.5.0, 22.12.2026)
- `dokunmatik.gd` dokunuşu klavye tuşuna çevirir; düğmeler `ana.gd`/`main.gd` içindeki `_dokun_duzen` ile seçilir. Üretilen tuşlar `ekran_tusu` meta işareti taşır (cihaz no değiştirilirse InputMap eşleşmez).
- 844x390 ve dik ekran benzetiminde denendi; gerçek telefonda denenmedi.

## Dil, ses, paylaşma (v0.6.0, 22.12.2026)
- dokunmatik.gd ile aynı klasördeki `ortak.gd`, `dil.gd`, `ceviri.gd`. Kodda Türkçe metin anahtardır; yeni metin ekleyince `ceviri` tablosuna İngilizcesi de eklenir (`#` sayı, `{}` herhangi metin, sıra aynı kalmalı).
- Çevrilmemiş metinler: `godot --path . -- --dil=en` kapanırken `EKSIK` satırı yazar.

## v0.6.2 (22.12.2026)
- Tarayıcıda hiç çıkmayan ses düzeltildi; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- Ses: web'de ek ses hatları ses vermiyordu; bütün sesler Master'da.
- Dokunmatikte ayrı metin: çeviri tablosunda `DOKUNMA`. Paylaşma düğmesi tıklanarak denendi.

## v0.7.0 (22.12.2026)
- Oyun sonunda en iyi beş koşun (skor, dalga, tarih); Rahat ve Normal ayrı. İngilizcede güç adları da çevrildi.
- Liste: `Save.listeye`, kayıt `liste` ve `liste_rahat`.

## v0.7.1 (22.12.2026)
- Tablette akıcılık: arena tek çizimde toplanıyor. Vur düğmesi basılı tutulunca art arda vurur. Yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.

## v0.8.0 (23.12.2026)
- Atılma, darbe, kırılma, dalga ve patron için yeni fütüristik sesler. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.

## v0.8.1 (23.12.2026)
- İzleme kipinden dokunarak menüye dönülür.

## v0.9.0 (23.12.2026)
- Kısa ara sahneler: kafesin nasıl kurulduğu, ilk Çekirdek, ilk düşüş ve kafesten çıkış. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.

## Market
- Kademe: üründe `kd` (yoksa standart, `n` nadir, `a` altın, `e` efsane). Efsanenin fiyatı `[{}]`, koşulu `dalga`.
- Kurallar `logic/market.gd` (düğümsüz), ekran `view/market_ekrani.gd` (HUD katmanında, `state == "market"`). Ürün eklemek için `URUNLER` satırı ve `_ikon_ciz` simgesi yeter.
- Kayıt: `kivilcim`, `toplam` (seviye buradan), `prizma`, `market` {al, tak, kapali}. Eski kayıt koşu sayısı ve en iyi dalgaya göre bir kez birikim alır.
- Donanım `Sim.create` üçüncü değeri `ek` ile gider; boşken koşu eskisiyle birebir aynıdır (testli). Stoktan düşme `patla`, `yavas`, `son` olaylarında ana betikte olur.
- Yankı ve Diken `D.EK_KARTLAR`; alınmadan havuza girmez. Renkler toplamalı çizimde açılır, bu yüzden tabloda koyu tutuldu.
- Denge (`tools/olcum.gd --donanim=1`, 8 koşu, ortalama ölüm dalgası): zayıf bot 9 → 14, orta bot 17 → 34. Bot cep ışığı kullanmaz.
- Testler: 242 geçti, 0 kaldı. Web'de 844x390 dokunuşla satın alma, kaydırma ve cep ışıkları denendi.
- Gerçek tablette denenmedi, sesler kulakla dinlenmedi, oyun kolu düğmeleri (çubuk basma) denenmedi.

## v0.10.0 (23.12.2026)
- Oyun içi market: kıvılcım ve prizmayla laboratuvar, cep ışıkları (patlama, yavaş an, güç zarı, son kıvılcım), iki yeni güç kartı, ışık ve kafes renkleri; parlaklık, stok ve dalga kilitleriyle. Günlük koşu ve düelloda donanım kapalı.

## v0.11.0 (23.12.2026)
- Market ürünleri standart, nadir, altın ve efsane diye ayrıldı; her kademenin kendi rozeti ve çerçevesi var. Diken kartı 10., Gümüş kafes 15. dalgaya ulaşınca parasız açılır.

## v0.11.1 (23.12.2026)
- Müzik dosyası küçüldü, oyun daha hızlı açılır; menüde dil, ses ve görüntü düğmeleri kutunun köşesini örtmez. Android uygulaması için geri tuşu ve yarıda kalan koşunun kazancı eklendi.

## v0.12.0 (23.12.2026)
- Menüye dönünce de skor, dalga ve günlük rekor yazılır; tarayıcıda sayfa koşunun ortasında kapansa bile kazanılan kıvılcım ve skor kaybolmaz.

## v0.12.1 (25.12.2026)
- Dalga biterken bastığın tuş artık açılan güç kartını ya da "Yeniden" düğmesini kazayla seçmez. Dokuzdan çok can panele sığar. Güç adları İngilizcede her kademede doğru yazılır, dokunmatikte Savuştur düğmesinin altında kalmaz. Rahat zorluk açıkken Günlük koşuda doğru rekor görünür.

## Sonraki güncelleme (liste, 24.12.2026)

23.12.2026 karakter testi ve telefon boyu denemesinden kalanlar. Hiçbiri oyunu bozmuyor; işe başlarken önce hâlâ geçerli mi bak.

- Güç kartları günlük dille yazılsın; alımdan sonra "sonraki turda çalışır" yazısı.
- İlk koşu en ucuz ürüne az farkla yetmiyor: ilk koşuya küçük bir ek ya da ucuz bir ürün.
- Ölüm ara sahnesi 1 saniyeye insin, R doğrudan yeniden başlatsın.
- Işık patlamasına ekranı kaplayan halka; altın ışığa iz; bir iki ürün sayı değil davranış olsun.
- 15. ya da 20. dalgaya "kafesten çıktın" sonu, sonrası sonsuz.
- Telefonda yazılar küçük (13-21 birim, yaklaşık 7-10 dp).

## Android paketi (24.12.2026)
- Paket adı `io.github.furkiozknn.isikkafesi`, v0.12.0, sürüm kodu 1. Paket betiği `D:\Claude Code\android\godot-yap.py`; izin yok, satış kodu yok, dosyalar paketin içinde.
- Tablet (Galaxy Tab A7, Android 12) denemesi 13/13: temiz kurulum, uçak kipinde ilk açılış, geri tuşu, market, arka plan, ekran kapanması, zorla kapatma, güncelleme, döndürme, kenar kaydırması, İngilizce. Koşudan kazanılan kıvılcım kapanınca kaybolmadı (1/1). 20 dakikada ortanca 60 kare, en çok 26 derece, bellek 217 MB.
- Boyut: APK 72,5 MB, AAB 51,4 MB; çoğu Godot motoru.
- Elde denenemeyen: gelen arama, dar ve çentikli gerçek telefon, kulaklık çıkınca ses.
