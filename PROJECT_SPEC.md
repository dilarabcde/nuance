# Nuance – Akıllı Gardırop ve Renk Uyum Asistanı

## 1. Projenin amacı ve kapsamı

Nuance, kullanıcıların mevcut kıyafetlerini dijital ortamda yönetmelerini, kombin oluşturmalarını, giyim geçmişlerini analiz etmelerini ve kamera ile renk tarayarak uyumlu kombinler oluşturmalarını sağlayan bir mobil uygulamadır.

Üç kişilik bir bilgisayar mühendisliği öğrenci grubuyuz. Proje teslim tarihimiz 24 Aralık 2026. Fazla yeni teknoloji öğrenmeden, kullanışlı, özgün ve çalışan bir uygulama geliştirmek istiyoruz.

## 2. Kullanılan teknolojiler

- Flutter: Mobil uygulama geliştirme.
- Dart: Programlama dili ve algoritmalar.
- SQLite: Yerel veritabanı.
- VS Code: Kod geliştirme ortamı.
- Android Studio: Android SDK, emülatör ve APK oluşturma.
- Git ve GitHub: Ekip çalışması.
- Codex: Kod geliştirme ve teknik destek.

Firebase, Python, ayrı bir backend, ücretli API, konum servisi veya makine öğrenmesi modeli kullanmayacağız. Uygulama mümkün olduğunca internetsiz çalışacak.

Mevcut Flutter kütüphanelerini kullan. Gereksiz yeni kütüphane ekleme.

## 3. Uygulamanın ekranları

Uygulamada toplam dört ana ekran bulunacak. Alt navigasyon menüsüyle bu ekranlar arasında geçiş yapılacak.

### Ekran 1 – Ana Sayfa ve Gardırobum

- Nuance logosu ve karşılama alanı.
- Gardıroptaki kıyafetlerin listelenmesi.
- Kamera veya galeriden kıyafet fotoğrafı ekleme.
- Kıyafet adı, kategorisi, rengi, mevsimi ve stilini belirleme.
- Kıyafet düzenleme ve silme.
- Kategori ve renk filtreleme.
- Günün kombin önerisi.
- Gardırop özeti.

Kıyafet ekleme, düzenleme ve detay gösterme işlemleri ayrı ekranlar yerine dialog veya bottom sheet kullanılarak yapılmalı.

Kıyafet kategorileri üst giyim, alt giyim, elbise, dış giyim, ayakkabı, çanta ve aksesuar olacak.

### Ekran 2 – Kombin Stüdyosu

- Gardıroptaki kıyafetlerden manuel kombin oluşturma.
- Renk, kategori, mevsim ve stil uyumuna göre otomatik kombin önerme.
- Oluşturulan kombinleri kaydetme.
- Kayıtlı ve favori kombinleri görüntüleme.
- Kombin düzenleme ve silme.
- Eksik parça önerisi.
- Alışveriş sitesine yönlendirme.

Eksik Parça Asistanı bu ekranın özgün özelliğidir.

Örneğin kullanıcı beyaz gömlek, bej pantolon ve kahverengi ayakkabı seçtiğinde sistem kombini tamamlayabilecek çanta, kemer veya aksesuar önerileri sunmalı.

Öncelikle kullanıcının kendi gardırobundaki uygun parçalar önerilmeli. Gardıropta uygun parça bulunmuyorsa sistem uygun renk ve kategoride bir alışveriş önerisi oluşturmalı.

Kullanıcı isterse url_launcher ile alışveriş sitesinin ilgili arama sayfasına yönlendirilmeli. Canlı ürün, fiyat veya stok bilgisi çekilmeyecek. Web scraping veya mağaza API entegrasyonu yapılmayacak.

Önerilen yeni parçanın kullanıcının mevcut gardırobundaki kaç farklı kombinle uyumlu olabileceği de hesaplanmalı. Böylece gereksiz alışverişi önleyen bir öneri sistemi oluşturulmalı.

### Ekran 3 – Akıllı Takvim ve Dolap Dedektifi

- Aylık kombin takvimi.
- Tarih seçerek günlük kombin kaydetme.
- Geçmiş günlerde giyilen kombinleri görüntüleme.
- Gelecek günler için kombin planlama.
- Takvim kayıtlarını düzenleme ve silme.
- Kombinin gerçekten giyilip giyilmediğini işaretleme.
- En çok kullanılan kıyafetleri belirleme.
- Hiç kullanılmamış kıyafetleri tespit etme.
- Uzun süredir kullanılmayan kıyafetleri belirleme.
- Kullanılmayan kıyafetlerle yeni kombin önerme.
- Yakın zamanda giyilmiş kombinler için tekrar uyarısı.

Dolap Dedektifi yalnızca gerçekten giyildi olarak işaretlenen takvim kayıtlarını analiz etmeli. Gelecek için planlanan kombinler kullanım istatistiklerine dahil edilmemeli.

Bu özelliği daha özgün hale getirmek için geçmişte giyilmiş bir kombini mümkün olduğunca az parça değiştirerek yenileme özelliği eklenmeli.

Örneğin kullanıcı geçen hafta beyaz gömlek, siyah pantolon ve beyaz ayakkabı giymişse sistem siyah pantolonu uzun süredir kullanılmayan bej pantolonla değiştirerek yeni bir kombin önerebilmeli.

### Ekran 4 – Renk Laboratuvarı

Bu projemizin en önemli teknik özelliklerinden biridir.

- Kamera ile kıyafet veya kumaş fotoğrafı çekme.
- Galeriden fotoğraf seçme.
- Fotoğrafın belirlenen bölgesindeki piksel değerlerini okuma.
- Ortalama RGB değerini hesaplama.
- RGB değerini HEX koduna dönüştürme.
- Algılanan rengi SQLite veritabanındaki referans renklerle karşılaştırma.
- En yakın referans rengi matematiksel olarak bulma.
- Algılanan ve eşleşen renkleri görsel olarak gösterme.
- Renk adı, RGB ve HEX kodlarını gösterme.
- Kullanıcıya algılanan rengi manuel düzeltme imkânı verme.
- Renk uyum tablosundan uyumlu renkleri getirme.
- Kullanıcının gardırobundaki uyumlu kıyafetleri önerme.
- Algılanan renge göre kombin oluşturma.

Renk analizi için image_picker ve image kütüphanelerini kullan.

İlk sürümde sürekli canlı kamera analizi yerine fotoğraf çekildikten sonra belirlenen küçük bir bölgedeki piksellerin ortalama RGB değerini hesapla.

En yakın referans rengi bulmak için başlangıçta Öklid uzaklığı algoritmasını kullan:

d = sqrt((R1-R2)^2 + (G1-G2)^2 + (B1-B2)^2)

Kameradan elde edilen RGB değeri ile veritabanındaki bütün referans renkleri karşılaştır. En küçük uzaklığa sahip referans rengi seç.

Örneğin kamera ile bordo bir kazak tarandığında sistem:

- Algılanan RGB ve HEX değerini gösterir.
- Veritabanındaki en yakın bordo tonunu bulur.
- Bordo ile uyumlu krem, bej, siyah ve gri gibi renkleri getirir.
- Gardıroptaki uyumlu kıyafetleri ve kombinleri önerir.

Ayrıca çoklu renk tarama özelliği bulunmalı. Kullanıcı iki veya üç farklı kıyafetin rengini sırayla tarayabilmeli. Sistem bu renklerin uyumlu renk kümelerinin kesişimini hesaplayarak hepsiyle uyumlu olabilecek renkleri ve gardıroptaki kıyafetleri önermeli.

Kameranın ışık, gölge ve beyaz dengesi nedeniyle farklı renk değerleri üretebileceğini dikkate al. Renk algılamasının kesin doğruluk sağladığını iddia etme.

## 4. Projenin üç özgün özelliği

1. Akıllı Takvim ve Dolap Dedektifi: Giyim geçmişi analizi, kullanılmayan kıyafetlerin tespiti ve geçmiş kombinleri minimum parça değişikliğiyle yenileme.
2. Akıllı Eksik Parça Asistanı: Mevcut kombini tamamlama, gardıroptan uygun parça önerme ve yeni parçanın gardıroba sağlayacağı kombin katkısını hesaplama.
3. Çoklu Renk Tarayıcı ve Renk Uyum Motoru: Kameradan RGB renk analizi, veritabanında en yakın renk eşleştirmesi ve birden fazla renkle ortak uyumlu kombin önerileri.

Bu üç özgün özellik projemizin temelidir. Benim onayım olmadan kaldırma veya değiştirme.

## 5. Veritabanı

Mevcut SQLite altyapımızı ve veri modellerimizi koru.

Tablolarımız:

- users
- clothes
- outfits
- outfit_items
- calendar_entries
- colors
- color_compatibility

Veritabanında başlangıç için 30 referans renk ve 160 yönlü renk uyum kaydı bulunuyor. Bunları koru.

Fotoğraflar telefonun yerel dosya sisteminde, fotoğraf yolları ise SQLite içerisinde saklanacak.

Veritabanı şemasıyla Dart veri modelleri arasındaki uyumsuzlukları kontrol et. Özellikle Outfit modelindeki userId eksikliğini, kıyafetlerin kullanıcıyla ilişkisini ve yabancı anahtar bağlantılarını incele.

Kullanıcıların birbirlerinin kıyafetlerine ve kombinlerine erişmemesi için veri sahipliğini doğru yönet.

Mevcut giriş ve kayıt dosyalarını incele. Giriş ve kayıt özelliklerinin nasıl uygulanacağını ve dört ekran sınırına nasıl dahil edileceğini bana danış. Kendi başına yeni ekranlar ekleme.

Parolaları açık metin olarak saklama.

Geçmiş kombinlerin kıyafet veya kombin düzenleme ve silme işlemleri nedeniyle bozulmamasına dikkat et.

Veritabanı şemasında değişiklik yapılması gerekiyorsa önce gerekçesini açıkla ve mevcut verilerin korunmasını sağla.

## 6. Ekibin bildirdiği başlangıç durumu

- Flutter ve Android geliştirme ortamı kuruldu.
- Gerekli Flutter paketleri yüklendi.
- GitHub repository oluşturuldu.
- Üç ekip üyesi projeye eklendi.
- Ortak klasör yapısı hazırlandı.
- SQLite tablo oluşturma kodları yazıldı.
- Veri modelleri oluşturuldu.
- Referans renkler ve renk uyum kuralları tanımlandı.
- Önceki 12 ekranlık yapı dört ana ekrana indirildi.
- HomeScreen başlangıç kodu yazıldı.
- Giriş ve kayıt için bazı dosyalar sonradan eklendi.
- Main.dart hâlâ Flutter'ın başlangıç sayaç uygulamasını açıyor.
- Ortak CRUD fonksiyonları, navigasyon, tema ve özellik algoritmaları henüz tamamlanmadı.
- Uygulama henüz Android cihazda bütünleşik olarak test edilmedi.

Bu bilgiler başlangıç durumumuzu anlatıyor. Güncel dosyaları inceleyerek mevcut durumu yeniden doğrula.

## 7. Tasarım standartları

Uygulamamız modern, sade ve zarif bir moda uygulaması görünümünde olmalı.

Uygulama adı: Nuance

Slogan: Her tonda bir uyum.

Başlangıç renk paleti:

- Krem: #F8F5EF
- Bej: #D8C3A5
- Zeytin yeşili: #747D48
- Kahverengi: #8C7158
- Siyah: #222222

Ortak Flutter teması kullanılmalı. Bütün ekranlar aynı tasarım diline sahip olmalı.

Uygulamanın arayüz dili Türkçe olacak. Kod içindeki sınıf, değişken, fonksiyon ve dosya isimleri İngilizce olacak.

## 8. Hocamızın proje gereksinimleri

- Üç kişilik ekip çalışması.
- Gerçek bir probleme yaratıcı çözüm.
- Belirli hedef kullanıcı kitlesi.
- Android veya iOS üzerinde çalışan mobil uygulama.
- En az üç işlevsel ekran.
- Kalıcı veri saklama.
- Ekleme, silme, güncelleme ve listeleme işlemleri.
- En az bir mobil cihaz özelliği kullanma.
- En az üç özgün özellik veya yaratıcı iş akışı.
- Kaynak kodu teslimi.
- Çalışan APK teslimi.
- Kısa proje raporu.
- Canlı sunum ve demo.
- Yapay zekâ kullanımının raporda açıklanması.
- Her ekip üyesinin kendi geliştirdiği kodu anlayabilmesi ve açıklayabilmesi.

Değerlendirmede yaratıcılık ve özgünlük 40 puan, diğer teknik ve sunum ölçütleri 60 puandır.

## 9. Kod incelemesi ve geliştirme yol haritası

1 Aralık 2026 yerel incelemesinde `feature/dilara` dalında sayaç demosu, gardırop ekranı iskeleti, yedi SQLite tablosu, yedi Dart modeli ve başlangıç renk verisi görüldü. Giriş, kayıt, kombin, takvim, renk tarama, rota ve tema dosyaları boş. Ortak CRUD işlemleri ve özellik algoritmaları henüz uygulanmamış. Mevcut widget testi sayaç demosunu kapsıyor. Bu incelemede Android üzerinde çalışma doğrulanmadı.

`outfits.userId` zorunlu, ancak `Outfit` modelinde ve harita dönüşümlerinde yok. `clothes.userId` için kullanıcı yabancı anahtarı yok. Kombin-kıyafet ilişkisi aynı kullanıcıya ait kayıtları zorunlu kılmıyor. Ayrıca mevcut zincirleme silmeler, kıyafet silindiğinde kombin içeriğini ve kombin silindiğinde takvim kaydını etkileyebiliyor. Bir kombin düzenlendiğinde takvim kaydı güncel kombine işaret etmeye devam ediyor. İlk hafta bu durumlar için veriyi koruyan çözüm ve gerekiyorsa sürüm geçişi tasarlanmalı.

Aşağıdaki tarihler 24 Aralık teslimine göre önerilen çalışma sırasıdır. Modül sorumlulukları 10. bölümde belirtilmiştir.

| Tarih | İşler | Doğrulama |
| --- | --- | --- |
| 1–7 Aralık | Giriş ve kayıt akışını proje sahibiyle kararlaştır. Kullanıcı sahipliği, geçmiş kayıt davranışı ve ortak veri erişimi sözleşmelerini belirle. Gerekli şema değişikliklerini gerekçelendir. Ortak tema, dört sekmeli navigasyon ve fotoğraflı gardırop CRUD akışını oluştur. | Cihazda kıyafet ekle, düzenle ve sil. Uygulamayı yeniden açıp kayıtların kalıcılığını ve kullanıcı bazında erişimi doğrula. Şema değişirse eski verilerle sürüm geçişini dene. |
| 8–14 Aralık | Birinci haftanın veri sözleşmeleriyle Kombin Stüdyosu, Eksik Parça Asistanı, takvim ve Dolap Dedektifi üzerinde paralel ilerle. Renk Laboratuvarı için fotoğraftan RGB/HEX, en yakın renk ve çoklu uyum kesişimi akışlarını geliştir. | Eksik parça önerisinin gardıroba öncelik verdiğini ve kombin katkısını doğru saydığını doğrula. İstatistiklerin yalnızca giyilen kayıtları içerdiğini, geçmiş kayıtların korunduğunu ve minimum değişiklik önerisinin çalıştığını kontrol et. Renk eşleştirmesini ve ortak uyumu bilinen girdilerle test et. |
| 15–21 Aralık | Dört ekranı bütünleştir. Filtreleri, alışveriş aramasını, renk düzeltmeyi, çoklu taramayı ve ekranlar arası öneri akışlarını tamamla. Android cihazda kamera, galeri, çevrimdışı kullanım ve veri kalıcılığı senaryolarını çalıştır. | `flutter analyze`, ilgili testler ve üç özgün özelliği kapsayan cihaz demosu. |
| 22–24 Aralık | APK oluştur, temiz kurulumda dene, raporu ve yapay zekâ kullanım açıklamasını hazırla, canlı demo provası yap. | Çalışan APK, kaynak kodu ve kısa proje raporu teslim için hazır. |

## 10. Kesin görev dağılımı

| Ekip üyesi | Branch | Sorumlu olduğu dosya ve klasörler |
| --- | --- | --- |
| Dilara | `feature/dilara` | `lib/features/wardrobe/`, `lib/features/calendar/` |
| Beyza | `feature/beyza` | `lib/features/outfit/`, `lib/features/auth/` |
| Nur | `feature/nur` | `lib/features/assistant/`, `lib/core/routes/`, `lib/core/theme/`, `lib/main.dart` |

Her ekip üyesi kendi modüllerinin geliştirilmesinden sorumludur. Ortak altyapı dosyalarındaki değişiklikleri uygulamadan önce ekiple koordine edin. Önceden belirlenen proje özelliklerini ve algoritmaları koruyun.

Ekip ve geliştirme kuralları için [AGENTS.md](AGENTS.md) dosyasını kullan.
