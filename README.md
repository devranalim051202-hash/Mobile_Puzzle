# Mobile Puzzle

Flutter ve Dart ile geliştirilen, Firebase tabanlı ve yapay zekâ
destekli mobil yapboz oyunu.

## Proje Raporu

[Proje raporunu görüntüle](Mobile_Puzzle.pdf.pdf)

## Ekip

- Devran Alim — Takım Kaptanı / Backend Developer
- Berkay Ümit Öksüz — Frontend Developer

## Şu anki durum

Oyunun çekirdeği çalışıyor: menüler, üç zorluk seviyesi, yapboz oyunu,
ilerlemenin kaydı, ses ve ayarlar hazır. Kod Flutter 3.50 / Dart 3.14 ile
yazıldı, Android emülatöründe denendi.

### Yapılanlar

- **Giriş ekranı:** tam ekran görsel, ortada **Oyna**, sağ üstte ayarlar (çark) ikonu.
- **Zorluk seçimi:** Kolay, Orta ve Zor butonları alt alta.
- **Yapbozlar:** her zorlukta 5 yapboz, toplam 15 yapboz. Fotoğraflar manzara ve ünlü şehirlerden.

  | Zorluk | Parça sayısı | Yapbozlar |
  |---|---|---|
  | Kolay | 32 | Kapadokya, Santorini, Venedik, Paris, İsviçre Alpleri |
  | Orta | 50 – 200 | İstanbul (50), Roma (80), Londra (120), Fuji Dağı (160), Prag (200) |
  | Zor | 200 – 500 | New York (200), Pamukkale (300), Machu Picchu (400), Norveç Fiyordu (500), Dubai (500) |

- **Oyun ekranı:** parçalar alttaki şeritten sürüklenip tahtaya bırakılır;
  doğru yere gelen parça oturur. Yakınlaştırma, süre ve parça sayacı,
  rehber resim, tam resme bakma, yalnızca kenar parçalarını gösterme ve ipucu var.
  Yapboz bitince tebrik penceresi çıkar.
- **İlerleme kaydı:** yarım kalan yapboz kaldığı yerden devam eder, tamamlananlar listede işaretlenir.
- **Ses ve ayarlar:** müzik ve ses efektleri ayrı ayrı açılıp kapatılır, ses düzeyi ayarlanır.
- **Fotoğraf kaynakları:** her fotoğrafın sahibi ve lisansı uygulama içinde ve [CREDITS.md](CREDITS.md) dosyasında.
- **Tasarım:** tüm ekranlar giriş görseliyle uyumlu koyu ve sıcak temada.
- **Testler:** 13 birim/widget testi ve 5 uçtan uca entegrasyon testi geçiyor, `flutter analyze` temiz.

### Henüz yapılmayanlar / doğrulanmayanlar

- Raporda geçen **Firebase** (hesap, bulut kaydı vb.) ve **yapay zekâ** özellikleri henüz eklenmedi.
- Sesler (müzik, tıklama, yerleşme, kazanma) kod ile üretildi, kulakla dinlenip beğenilmedi.
- Gerçek telefonda denenmedi; 500 parçalık yapbozun akıcılığı ölçülmedi.
- Yalnızca Android hedeflendi; iOS ve web derlemeleri denenmedi.
- Oyun ekranının görünümü ve sesler üzerinde son cilalama yapılabilir.

## Çalıştırma

```bash
flutter pub get
flutter run                        # bağlı telefon ya da emülatör
flutter test                       # birim ve widget testleri
flutter test integration_test      # emülatör ya da bağlı cihazda uçtan uca testler
```

### Testler

- **Birim ve widget testleri:** `flutter test` komutuyla ek cihaz gerektirmeden çalıştırılır.
- **Entegrasyon (uçtan uca) testleri:** `integration_test/app_test.dart` dosyasındaki senaryolar (zorluk seçimi, yapboza başlama, ilerlemeyi kaydetme, devam etme ve ayarlar) çalışan bir Android emülatörü veya USB ile bağlı bir cihaz üzerinde şu komutla çalıştırılır:

```bash
flutter test integration_test
```

Birden fazla cihaz bağlıysa hedef cihaz kimliğini `-d <device_id>` ile belirtebilirsiniz (`flutter devices` ile listelenebilir).

## Proje yapısı

```
lib/
  main.dart            uygulama girişi
  theme.dart           koyu tema ve ortak arka plan
  models/              yapboz listesi, fotoğraf kaynakları
  puzzle/              parça şekilleri ve çizim
  screens/             giriş, zorluk, liste, oyun, ayarlar, kaynaklar
  services/            ilerleme, ses, resim yükleme
assets/
  images/              15 yapboz fotoğrafı (Wikimedia Commons)
  sounds/              müzik ve ses efektleri
  ui/                  giriş ekranı görseli
```
