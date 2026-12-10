# Nuance ekip ve geliştirme kuralları

Nuance üzerinde geliştirmeye başlamadan önce [PROJECT_SPEC.md](PROJECT_SPEC.md) dosyasını oku. Görevin kapsamını, dört ana ekran sınırını, üç özgün özelliği ve veri koruma gereksinimlerini bu dosyadan doğrula.

## Ekip ve GitHub çalışma düzeni

Repository:

https://github.com/dilarabcde/nuance

Branch'ler:

- main: Ortak çalışan proje.
- feature/dilara: Dilara'nın çalışma alanı.
- feature/beyza: Beyza'nın çalışma alanı.
- feature/nur: Nur'un çalışma alanı.

Herkes kendi bilgisayarında, kendi branch'inde ve kendisine ait modülde çalışacak.

Modüller:

- lib/features/wardrobe/: Ana sayfa ve gardırop.
- lib/features/outfit/: Kombin Stüdyosu ve Eksik Parça Asistanı.
- lib/features/calendar/: Takvim ve Dolap Dedektifi.
- lib/features/assistant/: Renk Laboratuvarı.
- lib/features/auth/: Giriş ve kayıt.
- lib/core/: Ortak altyapı, modeller, veritabanı ve servisler.

### Kesin görev dağılımı

| Ekip üyesi | Branch | Sorumlu olduğu dosya ve klasörler |
| --- | --- | --- |
| Dilara | `feature/dilara` | `lib/features/wardrobe/`, `lib/features/calendar/` |
| Beyza | `feature/beyza` | `lib/features/outfit/`, `lib/features/auth/` |
| Nur | `feature/nur` | `lib/features/assistant/`, `lib/core/routes/`, `lib/core/theme/`, `lib/main.dart` |

Her ekip üyesi kendi modüllerinin geliştirilmesinden sorumludur. Ortak altyapı dosyalarındaki değişiklikleri uygulamadan önce ekiple koordine edin. Önceden belirlenen proje özelliklerini ve algoritmaları koruyun.

Bir ekip üyesinin diğer ekip üyesinin kodlarını değiştirmeden geliştirme yapabilmesini sağla. Ortak fonksiyonlar ve veri modelleri açıkça tanımlansın.

Git işlemlerinde:

- İşlemden önce aktif branch'i kontrol et.
- Çalışma alanındaki mevcut değişiklikleri kontrol et.
- Başkasının kodlarını silme veya üzerine yazma.
- Onayım olmadan commit, push, merge, branch silme veya Pull Request birleştirme yapma.
- Force push veya git reset --hard gibi veri kaybına yol açabilecek komutlar kullanma.
- Merge conflict oluşursa dur ve bana açıkla.
- Güncellemeleri almak için git fetch origin ve git merge origin/main kullan.

## Kod ve veri standartları

- Uygulamayı Flutter, Dart ve yerel SQLite ile geliştir. Mevcut Flutter paketlerini kullan, gereksiz bağımlılık ekleme.
- Arayüz Türkçe olacak. Sınıf, değişken, fonksiyon ve dosya adlarını İngilizce yaz. Ekranlar için ortak Flutter temasını kullan.
- Modüller arası kullanılan fonksiyonları ve modelleri açıkça tanımla. Başka bir ekip üyesinin modülünü değiştirmek için proje sahibinin onayını al.
- Kullanıcıya ait kıyafet ve kombin işlemlerinde sahipliği doğrula. Parolayı açık metin saklama.
- Şema değişikliği gerekiyorsa önce gerekçesini açıkla. Mevcut verileri ve giyim geçmişini koru. Başlangıçtaki 30 referans rengi ve 160 yönlü uyum kaydını koru.
- Giriş ve kayıt yaklaşımını ve dört ana ekranla ilişkisini proje sahibine danış. Yeni ekran ekleme kararını kendi başına verme. Üç özgün özelliği kaldırmak veya değiştirmek için proje sahibinin onayını al.

## Proje sahibiyle çalışma

- Bana her zaman Türkçe cevap ver.
- Başlangıç seviyesinde olduğumu dikkate al.
- Adım adım ilerle.
- Bir işlemin neden yapıldığını açıkla.
- Gereksiz karmaşık mimariler oluşturma.
- Mevcut kodları incelemeden değiştirme.
- Çalışan kodları gereksiz yere yeniden yazma.
- Yeni özellik eklemeden önce bana danış.
- Kod yazdıktan sonra hangi dosyalarda ne değiştirdiğini açıkla.
- Yazdığın algoritmaların çalışma mantığını öğret.
- Kod değişikliklerinden sonra flutter analyze çalıştır.
- Uygun testleri gerçekleştir.
- Test edilmemiş özellikleri tamamlanmış olarak gösterme.
- Benim onayım olmadan diğer ekip üyelerinin modüllerini değiştirme.
- Dört ana ekran sınırını koru.
- Üç haftalık geliştirme süremizi dikkate al.
- Yapay zekâ tarafından üretilen kodları anlamamı sağlayacak açıklamalar yap.
