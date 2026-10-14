# Glutensiz Tarifler - Kurulum

## 1. Projeyi Android Studio'da Aç

1. Bu klasörü (`glutensiz_tarifler`) bilgisayarına indir/kopyala
2. Android Studio'yu aç → **Open** → bu klasörü seç
3. Android Studio Flutter projesini tanıyacak, sağ alt köşede "Pub get" işlemi otomatik başlayabilir. Başlamazsa terminalden:
   ```
   flutter pub get
   ```

## 2. GitHub Reposunu Hazırla

1. GitHub'da yeni bir **public** repo oluştur (örnek: `glutensiz-tarifler`)
2. Bu klasördeki `tarifler.json` dosyasını o repoya yükle
3. Dosyaya tıkla → sağ üstteki **Raw** butonuna bas → çıkan URL'yi kopyala
   (şuna benzer olacak: `https://raw.githubusercontent.com/KULLANICI_ADIN/glutensiz-tarifler/main/tarifler.json`)

## 3. Kodda URL'yi Güncelle

`lib/services/recipe_service.dart` dosyasını aç, şu satırı bul:

```dart
static const String jsonUrl =
    'https://raw.githubusercontent.com/KULLANICI_ADIN/glutensiz-tarifler/main/tarifler.json';
```

`KULLANICI_ADIN` ve repo adını kendi GitHub bilgilerinle değiştir.

## 4. Çalıştır

Android Studio'da telefonunu bağla (ya da emülatör aç) ve yeşil **Run** (▶) butonuna bas.
Ya da terminalden:
```
flutter run
```

## 5. Nasıl Güncelleme Yaparsın?

Yeni tarif eklemek/düzenlemek için:
1. GitHub'da `tarifler.json` dosyasını aç
2. Sağ üstteki kalem (✏️) ikonuna tıkla
3. Yeni tarif ekle (aynı formatta, `id` değerini benzersiz tut)
4. Altta **"Commit changes"** butonuna bas

Uygulama her açıldığında (veya sağ üstteki yenile ikonuna basıldığında) bu dosyayı otomatik çeker —
uygulamayı yeniden kurmana gerek kalmaz.

## Tarif Formatı

```json
{
  "id": 4,
  "baslik": "Tarif Adı",
  "kategori": "Ana Yemek",
  "etiketler": ["glutensiz", "kolay"],
  "sure": "30 dk",
  "porsiyon": 4,
  "malzemeler": ["malzeme 1", "malzeme 2"],
  "adimlar": ["adım 1", "adım 2"]
}
```

**Not:** `etiketler` listesine `"glutensiz"` eklersen, o tarif otomatik olarak
"Sadece Glutensiz" filtresinde görünür ve yeşil bir onay işareti alır.

## Sorun Giderme

- **"Tarifler yüklenemedi" hatası alıyorsan:** GitHub repo'nun **public** olduğundan
  ve URL'nin doğru kopyalandığından emin ol (raw.githubusercontent.com ile başlamalı).
- **JSON hata veriyorsa:** [jsonlint.com](https://jsonlint.com) üzerinden dosyanı
  yapıştırıp format hatası olup olmadığını kontrol edebilirsin.

## Web sitesi (Firebase Hosting)

Canlı adres: https://glutensiz-tarifler-tr.web.app

Güncellemek için:
```
flutter build web
firebase deploy --only hosting
```

## Çevrimdışı kullanım

Ana ekranın sağ üstündeki indirme (⬇) düğmesi tüm tarifleri cihaza kaydeder.
İnternet yokken uygulama bu kopyayı gösterir; internet varken kopya her açılışta
kendiliğinden güncellenir. Fotoğraflar için internet gerekir.
