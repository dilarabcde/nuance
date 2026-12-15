# Nuance gereksinim ve eksik analizi

15 Aralık 2026 · Teslim 24 Aralık 2026 · İncelenen dal `feature/dilara` · Temel sürüm `2f30d3a` ve yerel değişiklikler

**Cihaz doğrulaması bekleniyor.** Dört ana ekran ve üç özgün iş akışı kodda yer alıyor. İncelenen beş sorun için düzeltmeler yerel çalışma klasöründe. GitHub'daki daha yeni değişiklikler ve ekip üyelerinin bilgisayarları kapsam dışı. “Var” kodda karşılık bulunduğunu gösterir. Yerel testlerde 60 test geçti. SQLite denemeleri geçici bellekte yapıldı.

## Düzeltmeler ve kalan kontroller

| Konu | Güncel durum | Cihazda kontrol |
|---|---|---|
| Giyim geçmişi | [Kombin deposu](lib/features/outfit/outfit_repository.dart) giyilmiş kaydı olan kombinleri düzenlemeye kapatıyor. | Giyilmiş kombin korunmalı, yalnızca planlanmış olan düzenlenebilmeli. |
| Alışveriş rengi | [Asistan](lib/features/outfit/missing_piece_assistant.dart) ortak renk adını kategoriyle aratıyor. | Arama metni sayısal kimlik içermemeli. |
| Alışveriş katkısı | Her ortak renk için olası kombinler sayılıyor. En yüksek katkı gösteriliyor. | Aynı renkli iki farklı pantolonu ayrı seçenek olarak saymalı. |
| Sahiplik | Yeni kombin ve düzenlemelerde kıyafet kimlikleri aynı SQLite işlemi içinde oturum sahibiyle doğrulanıyor. | İki ayrı hesapla kayıtları kontrol edin. |
| Çoklu tarama | [Renk önerisi](lib/features/assistant/color_outfit_suggester.dart) her parçanın ortak renk kümesinde olmasını gerektiriyor. | Ortak renk yoksa sonuç boş kalmalı. |
| Teslim | Değişiklikler ve yeni dosyalar henüz Git kaydına girmemiş. | Onaylı birleştirmeden sonra temiz kopyada analiz, test, APK ve kurulum yapın. |

### Düzeltme öncesindeki geçmiş sorununun tekrarı

[Gerçek tablo tanımlarını](lib/core/database/database_helper.dart) boş bir bellek veritabanına yükledim ve yabancı anahtarları açtım. 1 Aralık için “Eski” adlı gömlekli kombini giyildi olarak kaydettim. Depo kodundaki ad güncelleme, bağlantıları silme ve yeni parçayı bağlama adımlarını SQL ile uyguladım. Aynı takvim satırı bu kez “Yeni” ve “Kazak” döndürdü. Ayrıca başka kullanıcıya ait parçayı bağlayınca SQLite yabancı anahtar denetimi hata vermedi. Bu ikinci deney şemanın sınırını gösterir. Arayüz üzerinden başka hesaba erişildiği anlamına gelmez.

## 1. Ana sayfa ve Gardırobum · Dilara

| Gereksinim | Durum ve dayanak |
|---|---|
| Logo, karşılama, slogan ve özet | [Ana sayfa](lib/features/wardrobe/home_screen.dart) Nuance yazısını, sloganı, kıyafet ve kategori sayılarını gösteriyor. İnceleme sonrasında başlığa N harfli askı simgesi eklendi. |
| Liste, detay, ekleme, düzenleme, silme | Var. Detay ve form pencerede açılıyor. Silme onaylı. Kombinde kullanılan parça silinemiyor. Giyilmiş parça düzenlenemiyor. |
| Kamera, galeri, yerel fotoğraf ve alanlar | [Form](lib/features/wardrobe/clothing_dialog.dart) adı, rengi, mevsimi, stili ve yedi kategoriyi içeriyor. Üst giyim, alt giyim, elbise, dış giyim, ayakkabı, çanta ve aksesuar mevcut. Yeniden açılışta fotoğraf ve izin reddi cihazda doğrulanmalı. |
| Kategori ve renk filtreleri | Var. Birlikte filtreleme, silme sonrası geçerli seçimi koruma ve dar ekran testi var. |
| Günün kombin önerisi | [Seçim algoritması](lib/features/wardrobe/services/daily_outfit.dart) kayıtlı kombinlerde mevsim oranını, eşitlikte son yedi günü kullanıyor. Aynı verilerle gün içinde sabit. Kayıt yoksa kullanıcıyı stüdyoya yönlendiriyor. |

## 2. Kombin Stüdyosu ve Eksik Parça Asistanı · Beyza

| Gereksinim | Durum ve dayanak |
|---|---|
| Manuel seçim, kaydetme, listeleme, favoriler | [Stüdyoda](lib/features/outfit/outfit_builder_screen.dart) var. Favoriler kayıtlı listede kalple ayırt ediliyor. |
| Otomatik öneri | [Öneri motoru](lib/features/outfit/outfit_suggestion_engine.dart) kategori, renk, mevsim ve stili kullanıyor. |
| Düzenleme ve silme | Var. Takvim bağlantısı silmeyi, giyilmiş kayıt düzenlemeyi engelliyor. |
| Gardırop önceliği ve katkı hesabı | [Asistan](lib/features/outfit/missing_piece_assistant.dart) kullanıcının uygun parçalarını önce öneriyor ve oluşturulabilecek kombinleri sayıyor. |
| Uygun parça yoksa kategori, renk, katkı ve isteğe bağlı alışveriş | Var. Renk, kategori ve katkı gösteriliyor. Trendyol araması kullanıcı onayıyla açılıyor. Canlı fiyat, stok veya mağaza API'si görülmedi. Dış bağlantı cihazda doğrulanmalı. |

## 3. Akıllı Takvim ve Dolap Dedektifi · Dilara

| Gereksinim | Durum ve dayanak |
|---|---|
| Aylık görünüm, gün seçimi, geçmiş ve gelecek planları | [Takvim](lib/features/calendar/calendar_screen.dart) var. Komşu ay günlerini de yüklüyor. Aynı kombin aynı gün iki kez eklenemiyor. |
| Tarih değiştirme, planı değiştirme, silme, giyildi işareti | Var. Giyilmiş kayıtta kombin değiştirme seçeneği kapalı. Gelecekteki kayıt giyildi yapılamıyor. |
| En çok, hiç ve uzun süredir giyilmeyenler | [Dedektif](lib/features/calendar/wardrobe_detective.dart) yalnızca geçerli ve giyilmiş kayıtları sayıyor. Gelecek planları dışarıda. Eşik 30 gün dahil. |
| Kullanılmayan parça önerisi ve en az değişiklik | [Yenileme](lib/features/calendar/outfit_refresh_dialog.dart) geçmiş bir kombinde aynı kategoriden, diğer renklerle uyumlu tek parça öneriyor. Önce hiç kullanılmamış, ardından en uzun süredir giyilmemiş aday seçiliyor. Geçmiş kombin yoksa bu akış başlatılamıyor. |
| Tekrar uyarısı | Var. Hedef günün önceki yedi gününde gerçekten giyilen aynı kombin için kullanıcıdan onay alınıyor. |

## 4. Renk Laboratuvarı · Nur

| Gereksinim | Durum ve dayanak |
|---|---|
| Kamera, galeri ve fotoğraf bölgesi | [Tarama ekranı](lib/features/assistant/color_scanner_screen.dart) fotoğraf üzerinden bölge örnekliyor. Gerçek ışık, gölge, izin ve iptal durumları cihazda denenmeli. |
| Ortalama RGB, HEX ve en yakın referans | [Analiz](lib/features/assistant/color_analysis.dart) Öklid uzaklığını kullanıyor. Piksel ortalaması ve en yakın renk testleri var. |
| Algılanan ve eşleşen renkleri gösterme, ad, RGB, HEX, elle düzeltme | Var. Işık etkisine dair uyarı da mevcut. |
| İki veya üç tarama, uyum kesişimi ve gardırop önerileri | Var. Kesişim testi mevcut. Ortak renklerden kıyafet filtreleniyor. |
| Kayıtlı ve yeni kombin önerileri | Var. Birden fazla taramada her parça ortak renklerden seçiliyor. |

## Ortak altyapı, tasarım ve veri koruması

- [Uygulama girişi](lib/main.dart) sayaç demosunu açmıyor. Giriş ve kayıt akışından sonra dört sekme var. [Tema](lib/core/theme/app_theme.dart) istenen beş rengi içeriyor. Türkçe arayüz ve İngilizce kod adları genel olarak uygulanmış. Bazı hata iletileri ham teknik hata metni ekliyor.
- Flutter, Dart, yerel SQLite ve dosya yolları kullanılıyor. Yedi tablo mevcut. Başlangıç dosyasındaki renk adları ve iki yöndeki benzersiz çiftler sayıldığında **30 renk ve 160 yönlü ilişki** çıkıyor. Kurulu cihazdaki satırlar ayrıca kontrol edilmeli.
- [Outfit modeli](lib/core/models/outfit.dart) hâlâ userId taşımıyor. Depo kullanıcı kimliğini ayrıca geçiriyor. clothes.userId için users bağlantısı yok. Şema sürümü 1. Şema değişikliği kararlaştırılırsa önce gerekçe, ekip koordinasyonu ve eski verilerle geçiş testi gerekiyor.
- [Giriş deposu](lib/features/auth/auth_repository.dart#L104) açık parola yerine e-posta ve paroladan SHA-256 özeti saklıyor. Parola saklama yaklaşımını ekip ayrıca değerlendirmeli. Mevcut hesaplar için geçiş planı olmadan yöntem değiştirilmemeli.
- [Ana navigasyon](lib/main.dart#L104) Kombin sekmesine her girişte ekranı yeni anahtarla kuruyor. Kaydedilmemiş seçimlerin sekme değişiminde kaybolup kaybolmadığı denenmeli.
- Yeni dosyalar `lib/features/calendar/services/worn_outfit.dart`, `lib/features/wardrobe/services/daily_outfit.dart` ve `test/daily_outfit_test.dart`. Teslim kopyasında bulunmaları gerekiyor.

## Ders koşulları ve teslim planı

| Koşul | Durum |
|---|---|
| Üç kişilik ekip, hedef kitle, gerçek problem | Görev paylaşımı belgeli. Hedef kullanıcıyı raporda mevcut dolabını daha verimli kullanmak ve gereksiz alışverişi azaltmak isteyen kişiler olarak açıklayın. |
| En az üç ekran, kalıcılık, ekleme, listeleme, güncelleme, silme, mobil özellik | Dört sekme, SQLite işlemleri ve kamera kodu var. Android'de kalıcılık ve gerçek cihaz özelliği doğrulanmalı. |
| Üç özgün özellik | Üçü de kodda. Uçtan uca cihaz doğrulaması bekleniyor. |
| Kaynak kod, çalışan APK | Kaynak mevcut. Release APK oluşturuldu ve apksigner ile Android Debug imzası doğrulandı. Cihazda çalışma henüz doğrulanmadı. [Android yapılandırması](android/app/build.gradle.kts#L36) release için de debug anahtarı kullanıyor. Mağaza yayını ders koşulu olarak belirtilmemiş. |
| Kısa rapor, yapay zekâ açıklaması, canlı sunum ve bireysel anlatım | [Rapor taslağı](PROJECT_REPORT.md) ve [demo akışı](DEMO.md) hazırlandı. Canlı prova bekliyor. Her üye kendi algoritmasını örnek girdi ve sonuçla anlatmalı. |

### 24 Aralık öncesi önerilen sıra

1. **15–17 Aralık** — Ekip geçmiş koruması, sahiplik, alışveriş hesabı ve çoklu renk düzeltmelerini birlikte gözden geçirsin.
2. **18–20 Aralık** — Ortak sürümde iki hesap oluşturun. İlk hesapta fotoğraf ekleyin, kombin kaydedin, takvimde giyildi yapın. Stüdyoda düzenleme ve silmeyi deneyin. Geçmiş ve sayaçlar korunmalı. İkinci hesap ilk hesabın verilerini görmemeli.
3. **21–22 Aralık** — Kamera, galeri, izin reddi, çevrimdışı kullanım, kapatıp açma, filtreler ve alışveriş bağlantısını sınayın. İki ve üç renk için ortak renk olan ve olmayan örnekleri karşılaştırın. Temiz kopyada analiz, test, APK ve temiz kurulum yapın. Kullanıcının mevcut verilerini silmeden ayrı test cihazı kullanın.
4. **23 Aralık** — Rapor, yapay zekâ kullanım açıklaması ve demo provasını tamamlayın. Her üye kendi özelliğinin sınırlarını da anlatsın. 24 Aralık teslim için kalsın.
