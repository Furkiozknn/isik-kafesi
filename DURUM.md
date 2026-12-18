# Işık Kafesi — durum

Godot 4.7.2, 2D, Compatibility. Kare arenada çizgi grafikli dövüş. Görseller ve sesler tamamen kodla üretiliyor.

## Yapılanlar (aşama 1–4)
- Mantık (`logic/`): sim (hareket, atılma, 3'lü kombo, savuşturma, 6 düşman + patron, dalga/bütçe, skor çarpanı, 9 güçlendirme), bot, rekor kaydı. Görünümden bağımsız.
- Görünüm (`view/`): neon çizim (toplamalı parlama, iz, uyarı çizgileri), efektler (kıvılcım, halka, parçalanma, puan yazısı), arayüz (menü, duraklatma, güç seçimi, bitiş), prosedürel ses ve 2 katmanlı ritimli müzik.
- Kontroller: klavye+fare ve oyun kolu (InputMap kodda tanımlı). Vuruş duraksaması ve sarsıntı var. Ekran geçişlerinde solma var.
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
- Ayrıntılar `DEGERLENDIRME.md` dosyasında. Genel puan 5.5/10.
- Düzeltmeler: Rahat mod, tekrar kartları, hasar sonrası mermi sönmesi, çarpan tavanı 8, ilk patron yumuşatıldı.
- Acemi profil artık ilk patronu 3 koşunun 3'ünde geçiyor. Ölüm dalgası 5 → 6, rahat modda 7.7.
- Bilinen: sıradan ve keşifçi profillerin koşusu kısaldı (23 → 16, 28 → 15 dalga).
- Yayın görselleri: `yayin-gorsel/` (kapak, ekran-1..4, ikon, afiş).
- 2b harcama senaryosu (`tools/harcama.gd`): oyunda yenilik ilk dakikalarda tükeniyor. Buna karşı patron desenleri sıraya göre değişiyor (halka, sarmal, ikisi); bedava oyuncunun en uzun yeniliksiz süresi 2.6 → 1.9 dk.
- Aşama 5: iki kişilik sıralı düello 2026-12-18 yapıldı; ikinci arena yapılmadı.

## Rekabet incelemesi ve görsel yenileme (2026-12-18)
- Ayrıntılar `REKABET.md` dosyasında.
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

## Yedek
- `_yedek/vektor-arena_20261218-080229_asama1-4.zip`
- `_yedek/vektor-arena_20261218-081015_degerlendirme-oncesi.zip`
- `_yedek/vektor-arena_20261218-112324_degerlendirme-sonrasi.zip`
- `_yedek/vektor-arena_20261218-175339_gorsel-oncesi.zip`
- `_yedek/vektor-arena_20261218-184212_rekabet-sonrasi.zip` (son)
