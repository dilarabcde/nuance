# Nuance
## Her tonda bir uyum.

**Mobil uygulama proje raporu · 15 Aralık 2026**

Bir gardıropta aynı birkaç parçayı sık kullanırken diğerlerini unutmak kolay. Nuance, günlük kombin seçen ve yeni bir parça almadan önce elindekileri değerlendirmek isteyen kişilere yardımcı oluyor. Kullanıcı kıyafetlerini fotoğraflıyor, kombinlerini planlıyor ve gerçekte hangi parçaları ne sıklıkta kullandığını görebiliyor.

### Kullanım akışı ve ekip

Giriş ve kaydın ardından kullanıcı dört ana sekme arasında geçiş yapar. Dilara, Gardırop ve Akıllı Takvim'i geliştirdi. Beyza, giriş ve kayıt ile Kombin Stüdyosu'ndan sorumlu. Nur, Renk Laboratuvarı'nı, ortak temayı ve sekmeler arası geçişleri geliştirdi.

Gardıropta her kıyafetin fotoğrafı, adı, kategorisi, rengi, mevsimi ve stili bulunur. Günlük öneri, kayıtlı kombinlerde o mevsime uygun parçaların oranını karşılaştırır. Oranlar eşitse son yedi gün içinde giyilmeyen kombinlere öncelik verir. Eşit adaylar arasında tarihe göre seçim yapılır.

### Üç özgün iş akışı

**Dolap Dedektifi.** Bir kombini planlamak ve giymek farklı işlemlerdir. Kullanım sayısı, bugüne kadar giyildi olarak işaretlenen geçerli takvim kayıtlarından hesaplanır. Sistem en çok kullanılan, hiç kullanılmayan ve en az 30 gündür giyilmeyen parçaları gösterir. Giyilmiş bir kombinin adı ve parçaları sonradan değiştirilemez. Yenileme önerisinde diğer parçalar korunur. Örneğin gömlek ve ayakkabıyla uyumlu, uzun süredir kullanılmayan bir pantolonu mevcut pantolonun yerine önerebilir.

**Eksik Parça Asistanı.** Kullanıcının seçmediği kategorilerde, seçili renklerle uyumlu kıyafetler aranır. Bir adayın gardıroptaki farklı parçalarla oluşturabileceği kombinler sayılır. Gardıropta uygun parça bulunmadığında, eksik kategori için seçilen renklerin tümüyle uyumlu renkler bulunur. Her renk için yalnızca kullanıcının gardırobuyla oluşturulabilecek kombinler sayılır. En yüksek sayıya ulaşan renk ve kategori, kullanıcı isterse alışveriş sitesinde aranır. Ortak renk yoksa arama önerilmez. Uygulama mağaza stoklarını veya fiyatları takip etmez.

**Renk Laboratuvarı.** Fotoğraftaki küçük bir bölgenin kırmızı, yeşil ve mavi kanal ortalamaları alınır. Ölçülen RGB değerinin her referans renge uzaklığı, üç kanal farkının kareleri toplamının kareköküyle hesaplanır. En yakın renk gösterilir. Işık ölçümü değiştirebildiği için kullanıcı eşleşmeyi düzeltebilir. İki veya üç renk tarandığında her birinin uyumlu renk listesinde ortak olan renkler bulunur. Çoklu taramada önerilen kombinlerin bütün parçaları ortak renkler arasından seçilir. Örneğin bir listede krem ve gri, diğerinde krem ve bej varsa kesişim kremdir.

### Teknik yapı ve doğrulama

Flutter ve Dart ile geliştirilen uygulama, verileri cihazdaki yedi SQLite tablosunda tutar. Fotoğraflar yerel dosyalarda, yolları veritabanında saklanır. Başlangıç verisinde 30 referans renk ve 160 yönlü uyum ilişkisi bulunur. Kamera ve galeri için image_picker, piksel analizi için image kullanılır. Alışveriş sonuçlarına erişim internet gerektirir.

15 Aralık'ta yapılan yerel kontrolde Flutter analizi sorun bildirmedi ve 60 otomatik test geçti. Bu sonuçlar Android üzerinde kamera kullanımı, kalıcılık ve uçtan uca kurulum için kanıt oluşturmaz. Giyilmiş kombinlerin korunması, alışveriş katkısı ve çoklu tarama sonuçları otomatik testlerle kontrol edildi. Gerçek cihazda uçtan uca doğrulama bekliyor.

### Yapay zekâ kullanımı

Geliştirme sırasında OpenAI Codex'ten gereksinimleri kodla karşılaştırma, Dart ve SQLite kodu yazma, arayüzü düzenleme, otomatik test hazırlama ve bu raporu taslak hâline getirme konularında yardım alındı. Örneğin günlük kombin seçimi ve kullanım geçmişi sorguları üzerinde çalışıldı. Önerilerin kontrolünde Flutter analizi, otomatik testler ve geçici SQLite örnekleri kullanıldı. Uygulama çalışma sırasında bir yapay zekâ servisine bağlanmaz. Renk ve kombin önerileri yerel hesaplamalara dayanır.
