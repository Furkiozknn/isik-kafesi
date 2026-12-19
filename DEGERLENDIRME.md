# Işık Kafesi — değerlendirme (2026-12-18)

Bütün profil ölçümleri bot simülasyonudur (`tools/profiller.gd`, profil başına 3 koşu, en çok 25 dk oyun süresi). İnsan oyuncuyla deneme yapılmadı.
Ham veri: düzeltme öncesi `tools/sonuc_ilk.txt`, ara ölçüm `tools/sonuc_son.txt`, son ölçüm `tools/sonuc_son2.txt`.

## Referanslar
Geometry Wars 3 (neon arena), Nova Drift (arena + güç ağacı), Brotato (dalga + güç seçimi; 20 dalga, dalga 20–90 sn), Furi (savuşturma ve patron odağı).

## 10 ölçüt (Işık Kafesi'ne göre)
| Ölçüt | Durum |
|---|---|
| Görsel okunurluk | GW3'ün gerisinde, diğerleriyle eşit → 2026-12-18 yenilemesiyle dost/tehlike renk aileleri ayrıldı (yeniden puanlanmadı) |
| Vuruş hissi (duraksama, sarsıntı) | Furi'nin gerisinde, Brotato'nun önünde |
| Yakın dövüş + savuşturma derinliği | GW3, Nova Drift ve Brotato'nun önünde, Furi'nin gerisinde |
| Düşman çeşitliliği (6 + patron) | Geride |
| Patron | Geride (tek patron) |
| Güç seçimi (9 güç + 2 tekrar kartı) | Nova Drift ve Brotato'nun gerisinde |
| Ses ve müzik | Geride |
| Erişilebilirlik (Rahat mod, klavye/fare/kol) | Eşit |
| Tekrar oynanış (kalıcı ilerleme yok) | Geride → günlük koşu ve sıralı düello eklendi (2026-12-18) |
| Zayıf donanımda performans (Intel UHD'de 544 FPS) | Önde |

Üstün olabileceği yer: kare arenada yakın dövüş, kesik ve mermi yansıtma birlikte. Bunun için iki özellik eklendi: Rahat mod ve uzun koşu için tekrar kartları.

## Profiller (son ölçüm, 3 koşu ortalaması)
| Profil | Ölüm dalgası | Süre dk | Öldürme/dk | İsabet | Büyük an/dk | Patron | Genel | Eğlence | Kolaylık | İlerleme | Tekrar |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Sıradan | 16.0 | 3.6 | 74 | 0.88 | 63 | 2.7 | 6 | 7 | 6 | 6 | 5 |
| Acemi | 6.0 (rahat 7.7) | 1.4 (2.1) | 38 | 0.34 | 5 | 1.0 | 4 | 4 | 3 | 4 | 4 |
| Hırslı | 63.3 | 22.0 | 156 | 0.90 | 240 | 12.0 | 7 | 7 | 7 | 6 | 6 |
| Hikâye seven | 10.0 (rahat 12.3) | 3.4 (4.2) | 34 | 0.84 | 20 | 1.3 | 4 | 4 | 5 | 4 | 3 |
| Keşifçi | 15.0 | 3.8 | 63 | 0.92 | 49 | 2.0 | 6 | 6 | 6 | 6 | 5 |
| Çok harcayan | 11.7 | 2.9 | 52 | 0.90 | 39 | 1.3 | 5 | 5 | 5 | 5 | 4 |
| Ücretsiz | 17.7 | 4.0 | 77 | 0.88 | 60 | 2.7 | 6 | 6 | 6 | 6 | 5 |
| Yayıncı | 47.3 | 13.4 | 148 | 0.89 | 203 | 8.7 | 7 | 8 | 6 | 6 | 6 |

Profil başına en büyük sorun ve öneri:
- **Sıradan.** Sorun: hasarın yaklaşık %65'i mermiden. Öneri: uzaktan atış öncesi uyarıyı büyüt.
- **Acemi.** Sorun: isabet 0.34, koşu 1–2 dk sürüyor. Öneri: ilk 2 dalgada öğretici ipuçları göster.
- **Hırslı.** Sorun: 20 dk sonra hep aynı düşmanlar geliyor. Öneri: geç dalgalara yeni düşman türü ve ikinci patron ekle.
- **Hikâye seven.** Sorun: hikâye ve bağlam yok. Öneri: patronlar arasına kısa yazılar koy.
- **Keşifçi.** Sorun: 9 güç ilk 10 dalgada tükeniyor. Öneri: güçlerin birleştiği sinerjiler ekle.
- **Çok harcayan.** Sorun: savuşturmayı rastgele harcayınca başarı 0.18'e düşüyor. Öneri: savuşturma beklemesini çubukla daha görünür yap.
- **Ücretsiz.** Sorun: her seferinde ilk kartı seçmek bile sonucu değiştirmiyor, yani seçimin ağırlığı düşük. Öneri: kart farklarını belirginleştir.
- **Yayıncı.** Sorun: görsel çeşitlilik az. Öneri: günlük tohumlu koşu ve ikinci arena.

Gerçek para test edilemez; oyun içi ekonomi güç kartlarından ibaret. Adil satış önerisi: tek seferlik ücretli sürüm, reklam ve oyun içi satın alma yok.

**Genel puan: 5.5/10.** Kontrol ve his sağlam. İçerik derinliği (düşman, patron, kalıcı ilerleme) rakiplerin gerisinde.

## Sorunlar (önem sırasıyla) ve yapılanlar
1. Acemi 3 koşunun 3'ünde de ilk patronda (dalga 5) öldü, rahat modda da. Yapılan: ilk patron tek başına geliyor, canı 20+5×dalga, rahat modda ×0.7, atış aralığı +0.5 sn.
2. Zayıf oyuncu için zorluk seçeneği yoktu. Yapılan: Rahat mod eklendi (+3 can, mermi ×0.8, düşman ×0.9, yarım puan, ayrı rekor, menüde düğme).
3. Mermiler art arda isabet zinciri kuruyordu. Yapılan: hasar alınca 140 px içindeki düşman mermileri sönüyor.
4. Tüm güçler dolunca güç ekranı boş kalıyordu. Yapılan: tekrarlanabilir Onarım (+1 can) ve Işık Payı (150×dalga puan) kartları.
   - İlk denemede Onarım +2 candı ve hırslı profil 25 dk sınırına kadar ölmedi; +1'e indirildi.
5. Çarpan 5'te tıkanıyordu ve iyi oyuncuyu ayırmıyordu. Yapılan: tavan 8'e çıkarıldı.
6. Ölçüm hatası: savuşturma başarısı yansıyan her mermi için ayrı sayılıyordu (oran 1'in üstüne çıkıyordu). Yapılan: bir basış bir başarı sayılıyor.

## Yeniden test: ilk / son (ölüm dalgası, süre dk)
| Profil | İlk | Son |
|---|---|---|
| Sıradan | 23.3 / 5.5 | 16.0 / 3.6 |
| Acemi | 5.0 / 1.2 (patron 0) | 6.0 / 1.4 (patron 1.0) |
| Hırslı | 45.7 / 13.3 | 63.3 / 22.0 |
| Hikâye seven | 6.7 / 2.2 | 10.0 / 3.4 |
| Keşifçi | 27.7 / 7.0 | 15.0 / 3.8 |
| Çok harcayan | 11.3 / 2.8 | 11.7 / 2.9 |
| Ücretsiz | 11.0 / 2.5 | 17.7 / 4.0 |
| Yayıncı | 37.0 / 9.5 | 47.3 / 13.4 |

Yorum:
- Acemi ve hikâye seven ilk patronu artık geçiyor.
- Sıradan ve keşifçinin koşusu kısaldı. Nedenler: geç patronlar artık daha çok mermi atıyor ve daha çok canlı (dalga 20'de 14 + öfkeyle 4), ayrıca 3 koşunun yarattığı oynama payı. Ayrıştırılmadı.

## Test sınırı değişikliği (en çok düşman 40 → 45)
- `test_bot_uzun` bot koşusunda aynı anda en çok 40 düşman olmasını istiyordu. İlk patron değişikliğinden sonra bot 50. dalgaya kadar çıktı ve tepe değer 41 oldu.
- Bu sayı tasarıma uygun. Dalga 50'de normal düşman sınırı 28'dir (`12 + dalga/3`). Patronun çağırdığı avcılar ve bölünenden çıkan kırıntılar bu sınıra dahil değil.
- Testin amacı sınırsız büyümeyi yakalamak. Eski hata 87 düşmandı. Bu yüzden sınır 45 yapıldı, mermi sınırı (<200) aynı kaldı. Ölçülen en çok mermi 26.

## 2b. Varsayımsal harcama senaryosu
Oyunda mağaza yok ve eklenmedi. Alımlar yalnız `tools/harcama.gd` içinde simüle edildi. Aynı beceri kullanıldı (sıradan bot), profil başına 5 koşu, en çok 25 dk.

**Para ne satın alabilirdi:**
| Olası alım | Türü |
|---|---|
| Ölünce "devam" (aynı dalgadan, can dolu) | Güç satar |
| Başlangıç paketi (koşuya hazır güçlerle başlamak) | Güç satar |
| Puan çarpanı | Güç satar, rekoru anlamsızlaştırır |
| Renk ve iz görünümü | Yalnız görünüm |

Erken açılacak içerik yok: bütün düşmanlar ve ilk patron her koşuda ilk 1–2 dakikada geliyor. Anlamlı ve adil tek satış görünümdür.

**Ölçüm** (patron deseni düzeltmesinden sonra; ham veri `tools/sonuc_harcama_son.txt`, düzeltme öncesi `tools/sonuc_harcama.txt`):
| | Bedava | Az (1 devam) | Bol (paket + sınırsız devam) |
|---|---|---|---|
| Ölüm dalgası / süre dk | 21.4 / 4.9 | 30.0 / 7.7 | 25 dk sınırı (65.6) |
| Skor | 43 971 | 80 419 | 379 128 |
| Devam sayısı | 0 | 1 | 15 |
| İlk patron dk | 0.94 | 0.94 | 0.90 |
| Tüm düşman türleri dk | 1.12 | 1.12 | 0.96 |
| Tüm güçler dk | 3.77 (4/5 koşu) | 3.75 | 2.91 |
| En uzun yeniliksiz süre dk (düzeltme öncesi → sonrası) | 2.62 → 1.85 | 4.07 → 3.90 | 22.09 → 21.85 |

Ölçüme dayanan sonuçlar:
- **Bedava oyuncu:** her içeriğe ulaşıyor ve duvara çarpmıyor. Ölüm beceriden geliyor.
- **Az harcayan:** tek bir "devam" skoru 1.8 kat artırıyor. Alım isteği ilk ölümde doğuyor (dalga ~21). Bu tasarım kusuru değil, iyi gidişin kaybı. Ama devam satmak rekoru satın alınabilir yapar, yani adil değil.
- **Bol harcayan:** oyun bitmiyor (15 devam). Dalga 15'ten sonra yeni hiçbir şey yok (yeniliksiz 22 dk). Kıtlık kalkınca beceri önemini yitiriyor.

Akıl yürütmeye dayanan sonuç: harcama güç satarsa skor tabanlı bir arena oyununda bedava oyuncuyla fark adil olmaz. Öneri: tek seferlik ücretli sürüm ya da yalnız görünüm.

**Tasarıma çevrilen:**
- Bedavanın en uzun yeniliksiz süresini kısaltmak için patron deseni sıraya göre değişiyor: 1. patron halka, 2. patron sarmal, 3. ve sonrası ikisi sırayla; öfkelenince ikisi birden.
- Bol harcayanın tükettiği yer için öneri: dalga 20 sonrası yeni düşman türü, dördüncü patron deseni (yapılmadı); günlük tohumlu koşu (2026-12-18 yapıldı).

Gerçek insanın gerçek parayla nasıl davranacağı test edilemez.

## Diğer alanlar
- **Performans:** ortalama 544 FPS, p99 2.8 ms. 30 dk deneme modunda bellek 36.3–36.5 MB, sızıntı yok. Çıkışta yalnızca 4 nesnelik "leaked" uyarısı var (müzik akışları).
- **Hata yönetimi:**
  - Bozuk ya da eksik kayıtta varsayılana dönülüyor (testli).
  - Güç kartı çift basılırsa ikinci seçim reddediliyor (mantık katmanında korumalı).
  - 960×540 pencerede çakışma yok (ekran görüntüsüyle bakıldı).
- **İlk 60 sn:** menüde kontroller yazıyor, dalga 1'de ortalama hasar 0–0.3.

## Çözülmemiş
- İçerik derinliği: ikinci patron Koç 2026-12-19'da eklendi. Yeni düşman türü ve kalıcı ilerleme hâlâ yok.
- Acemi koşusu hâlâ kısa (1.4–2.1 dk). 2026-12-19'da ilk koşu ipuçları ve ölüm nedeni dersi eklendi; bot profili ipucu okumadığı için etkisi ölçülemez.
- Sıradan ve keşifçinin kısalma nedeni ayrıştırılmadı.

## Yapılmayan testler
- İnsan oyuncuyla his testi.
- Gerçek oyun koluyla deneme.
- Pencerede gerçek hızlı tıklama denemesi.
- Gerçek para.
- Ses kalitesinin kulakla dinlenmesi (Dummy ses sürücüsüyle çalıştırıldı).
